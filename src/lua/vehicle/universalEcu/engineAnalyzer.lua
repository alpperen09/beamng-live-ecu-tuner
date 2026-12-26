-- Universal ECU Tuning System - Engine Analyzer
-- Inspects real BeamNG.drive v0.40+ combustionEngine, turbocharger, supercharger,
-- thermals, and gearbox devices to capture an immutable factory baseline and
-- classify engine architecture, boost capacity, and mechanical limits.

local M = {}

local floor = math.floor
local max = math.max
local min = math.min
local sqrt = math.sqrt
local abs = math.abs

local RPM_TO_AV = 0.104719755
local AV_TO_RPM = 9.549296596425384
local PSI_TO_PA = 6894.757293178
local PA_TO_PSI = 1 / PSI_TO_PA
local TORQUE_TO_HP = 0.0001404345295653085 -- Matches combustionEngine.lua (metric HP / PS)

local function safeDeepCopy(orig)
  if deepcopy then
    return deepcopy(orig)
  end
  if type(orig) ~= "table" then
    return orig
  end
  local copy = {}
  for k, v in pairs(orig) do
    copy[safeDeepCopy(k)] = safeDeepCopy(v)
  end
  return copy
end

local function clampVal(x, lo, hi)
  if x < lo then return lo end
  if x > hi then return hi end
  return x
end

local function extractVehicleModel(vehicleDir)
  if type(vehicleDir) ~= "string" or vehicleDir == "" then
    return "unknown_vehicle"
  end
  local cleaned = vehicleDir:gsub("\\", "/"):gsub("^/+", ""):gsub("/+$", "")
  local model = cleaned:match("vehicles/([^/]+)$") or cleaned:match("([^/]+)$") or cleaned
  return model ~= "" and model or "unknown_vehicle"
end

local function extractEngineSlotPart(vConfig, engineName)
  if type(vConfig) ~= "table" or type(vConfig.parts) ~= "table" then
    return nil
  end
  local parts = vConfig.parts
  local bestEngine = nil
  local bestInduction = nil
  for slot, part in pairs(parts) do
    if type(slot) == "string" and type(part) == "string" and part ~= "" then
      local sl = slot:lower()
      if sl:find("engine$") or sl:find("_engine$") or sl == "engine" then
        bestEngine = part
      elseif not bestEngine and sl:find("engine") and not sl:find("mount") and not sl:find("ecu") and not sl:find("internal") then
        bestEngine = part
      end
      if sl:find("intake") or sl:find("turbo") or sl:find("supercharger") then
        bestInduction = part
      end
    end
  end
  if bestEngine and bestInduction then
    return bestEngine .. "|" .. bestInduction
  end
  return bestEngine or engineName
end

local function findJbeamSectionForEngine(engineDevice, vData)
  if type(vData) ~= "table" then
    return nil
  end
  if engineDevice.name and type(vData[engineDevice.name]) == "table" then
    return vData[engineDevice.name]
  end
  if type(vData.mainEngine) == "table" then
    return vData.mainEngine
  end
  return nil
end

local function analyzeTurboJbeam(turboJbeam, engineDevice)
  if type(turboJbeam) ~= "table" then
    return nil
  end

  local maxMapPSI = 0
  local maxTurboRPM = 1
  if type(turboJbeam.pressurePSI) == "table" then
    for i = 1, #turboJbeam.pressurePSI do
      local pt = turboJbeam.pressurePSI[i]
      if type(pt) == "table" and type(pt[1]) == "number" and type(pt[2]) == "number" then
        maxTurboRPM = max(maxTurboRPM, pt[1])
        maxMapPSI = max(maxMapPSI, pt[2])
      end
    end
  end

  -- Parse stock wastegate start / limit (can be scalar or per-gear table)
  local wgStartByGear = {}
  local maxWgStart = 0
  if type(turboJbeam.wastegateStart) == "table" then
    for k, val in pairs(turboJbeam.wastegateStart) do
      if type(k) == "number" and type(val) == "number" then
        wgStartByGear[k] = val
        maxWgStart = max(maxWgStart, val)
      end
    end
  elseif type(turboJbeam.wastegateStart) == "number" then
    wgStartByGear[1] = turboJbeam.wastegateStart
    maxWgStart = turboJbeam.wastegateStart
  end

  local wgLimitByGear = {}
  local maxWgLimit = 0
  if type(turboJbeam.wastegateLimit) == "table" then
    for k, val in pairs(turboJbeam.wastegateLimit) do
      if type(k) == "number" and type(val) == "number" then
        wgLimitByGear[k] = val
        maxWgLimit = max(maxWgLimit, val)
      end
    end
  elseif type(turboJbeam.wastegateLimit) == "number" then
    wgLimitByGear[1] = turboJbeam.wastegateLimit
    maxWgLimit = turboJbeam.wastegateLimit
  else
    for k, val in pairs(wgStartByGear) do
      wgLimitByGear[k] = val + 0.5
      maxWgLimit = max(maxWgLimit, wgLimitByGear[k])
    end
  end

  if maxWgLimit < maxWgStart then
    maxWgLimit = maxWgStart + 0.5
  end

  -- Estimate aerodynamic max deliverable PSI from turbine power balance (same physics as turbocharger.lua:517)
  local maxExhaustPower = turboJbeam.maxExhaustPower or 1
  local backPressureCoef = max(turboJbeam.backPressureCoef or 0.0005, 1e-12)
  local frictionCoef = turboJbeam.frictionCoef or 0.01
  local maxEff = 0
  local peakExhaustFactor = 0
  if type(turboJbeam.engineDef) == "table" then
    for i = 1, #turboJbeam.engineDef do
      local pt = turboJbeam.engineDef[i]
      if type(pt) == "table" then
        if type(pt[2]) == "number" then maxEff = max(maxEff, pt[2]) end
        if type(pt[3]) == "number" then peakExhaustFactor = max(peakExhaustFactor, min(pt[3], 1)) end
      end
    end
  end
  if maxEff <= 0 then maxEff = 0.7 end
  if peakExhaustFactor <= 0 then peakExhaustFactor = 0.9 end

  local freeTurbineAV = sqrt(max(0.9 * peakExhaustFactor * maxExhaustPower - frictionCoef, 0) / backPressureCoef)
  local freeTurbineRPM = min(freeTurbineAV * AV_TO_RPM, maxTurboRPM)

  -- Interpolate pressure at freeTurbineRPM
  local aeroMaxPSI = maxMapPSI
  if type(turboJbeam.pressurePSI) == "table" and #turboJbeam.pressurePSI >= 2 then
    local pts = turboJbeam.pressurePSI
    aeroMaxPSI = pts[#pts][2] or maxMapPSI
    for i = 1, #pts - 1 do
      local p1, p2 = pts[i], pts[i + 1]
      if freeTurbineRPM >= p1[1] and freeTurbineRPM <= p2[1] then
        local span = max(p2[1] - p1[1], 1)
        local t = (freeTurbineRPM - p1[1]) / span
        aeroMaxPSI = p1[2] + (p2[2] - p1[2]) * t
        break
      end
    end
  end

  local stockTargetPSI = (maxWgStart + maxWgLimit) * 0.5
  if stockTargetPSI <= 0 and electrics and electrics.values and electrics.values.turboBoostMax then
    stockTargetPSI = electrics.values.turboBoostMax
  end
  local effectiveStockBoostPSI = min(stockTargetPSI, max(aeroMaxPSI, stockTargetPSI))
  local physicalMapHeadroomPSI = max(maxMapPSI - effectiveStockBoostPSI, 0)

  return {
    baseJbeam = safeDeepCopy(turboJbeam),
    wgStartByGear = wgStartByGear,
    wgLimitByGear = wgLimitByGear,
    stockWastegateStartPSI = maxWgStart,
    stockWastegateLimitPSI = maxWgLimit,
    stockTargetPSI = effectiveStockBoostPSI,
    maxMapPSI = maxMapPSI,
    aeroMaxPSI = max(aeroMaxPSI, effectiveStockBoostPSI),
    headroomPSI = physicalMapHeadroomPSI,
    maxTurboRPM = maxTurboRPM,
    peakEfficiency = maxEff,
    inertia = turboJbeam.inertia or 0.25,
    pressureRatePSI = turboJbeam.pressureRatePSI or 30,
    maxExhaustPower = maxExhaustPower,
    backPressureCoef = backPressureCoef,
    frictionCoef = frictionCoef,
    damageThresholdTemp = turboJbeam.damageThresholdTemperature or 1000,
    bovEnabled = (turboJbeam.bovEnabled == nil or turboJbeam.bovEnabled),
    antilagMaxPower = turboJbeam.maxAntilagPower or 0
  }
end

local function analyzeSuperchargerJbeam(scJbeam, engineDevice)
  if type(scJbeam) ~= "table" then
    return nil
  end
  local scType = string.lower(scJbeam.type or "roots")
  local gearRatio = scJbeam.gearRatio or 1.0
  local pressurePSIPer1k = scJbeam.pressurePSIPer1kRPM or 1.0
  local maxBlowerRPM = max(scJbeam.maxRPM or math.ceil((engineDevice.maxRPM or 6500) * gearRatio), 1000)
  local crankLossPer1k = scJbeam.crankLossPer1kRPM or 5

  -- Estimate peak boost at engine maxRPM using supercharger.lua efficiency curves
  local b1, b3 = -0.55, 1.0
  if scType == "screws" then
    b1, b3 = 0.3, 0.7
  elseif scType == "roots" and scJbeam.twistedLobes then
    b1, b3 = -0.35, 1.0
  elseif scType == "centrifugal" then
    b1, b3 = 0.6, 0.45
  end

  local peakPSI = 0
  local engMaxRPM = engineDevice.maxRPM or 6500
  local maxEngBlowerRPM = min(engMaxRPM * gearRatio, maxBlowerRPM)
  for r = 0, floor(maxEngBlowerRPM), 200 do
    local rel = r / maxBlowerRPM
    local coef = b1 * rel * rel + b3
    local p = max(coef * (pressurePSIPer1k * 0.001) * r, 0)
    if p > peakPSI then
      peakPSI = p
    end
  end
  if electrics and electrics.values and electrics.values.superchargerBoostMax and electrics.values.superchargerBoostMax > 0 then
    peakPSI = max(peakPSI, electrics.values.superchargerBoostMax)
  end

  return {
    baseJbeam = safeDeepCopy(scJbeam),
    scType = scType,
    gearRatio = gearRatio,
    maxBlowerRPM = maxBlowerRPM,
    pressurePSIPer1kRPM = pressurePSIPer1k,
    crankLossPer1kRPM = crankLossPer1k,
    stockMaxBoostPSI = peakPSI,
    pressureRatePSI = scJbeam.pressureRatePSI or 50,
    clutchEngageRPM = scJbeam.clutchEngageRPM or 1000,
    clutchDisengageRPM = scJbeam.clutchDisengageRPM or (engMaxRPM * 2)
  }
end

local function sampleCurveForUI(torqueCurve, powerCurve, maxRPM, step)
  step = step or 250
  local points = {}
  local limitRPM = max(floor(maxRPM or 6000), 1000)
  for rpm = 0, limitRPM, step do
    local idx = rpm + 1
    local tq = torqueCurve[idx] or torqueCurve[rpm] or 0
    local hp = powerCurve[idx] or (tq * rpm * TORQUE_TO_HP)
    points[#points + 1] = {
      rpm = rpm,
      torque = floor(tq * 10 + 0.5) * 0.1,
      power = floor(hp * 10 + 0.5) * 0.1
    }
  end
  -- Ensure exact maxRPM endpoint is represented
  if limitRPM % step ~= 0 then
    local idx = limitRPM + 1
    local tq = torqueCurve[idx] or torqueCurve[limitRPM] or 0
    local hp = powerCurve[idx] or (tq * limitRPM * TORQUE_TO_HP)
    points[#points + 1] = {
      rpm = limitRPM,
      torque = floor(tq * 10 + 0.5) * 0.1,
      power = floor(hp * 10 + 0.5) * 0.1
    }
  end
  return points
end

-- Extract net torque/power summary and sampled curve from combustionEngine:getTorqueData()
function M.extractDynoSummary(engineDevice)
  if not engineDevice or not engineDevice.getTorqueData then
    return nil
  end
  local td = engineDevice:getTorqueData()
  if not td or not td.curves or #td.curves == 0 then
    return nil
  end
  local finalIdx = td.finalCurveName or 1
  local finalCurve = td.curves[finalIdx] or td.curves[1]
  local maxTorque = 0
  local maxTorqueRPM = 0
  local maxPower = 0
  local maxPowerRPM = 0
  local maxRPM = floor(engineDevice.maxRPM or td.maxRPM or 6000)

  for rpm = 0, maxRPM - 1 do
    local tq = finalCurve.torque[rpm + 1] or 0
    local hp = finalCurve.power[rpm + 1] or 0
    if tq > maxTorque then
      maxTorque = tq
      maxTorqueRPM = rpm
    end
    if hp > maxPower then
      maxPower = hp
      maxPowerRPM = rpm
    end
  end

  local step = maxRPM > 9000 and 300 or (maxRPM < 3500 and 100 or 200)
  return {
    maxPowerHP = floor(maxPower * 10 + 0.5) * 0.1,
    maxPowerKW = floor(maxPower * 0.735499 * 10 + 0.5) * 0.1,
    maxPowerRPM = maxPowerRPM,
    maxTorqueNm = floor(maxTorque * 10 + 0.5) * 0.1,
    maxTorqueRPM = maxTorqueRPM,
    maxRPM = maxRPM,
    curveName = finalCurve.name or "Engine",
    points = sampleCurveForUI(finalCurve.torque, finalCurve.power, maxRPM, step)
  }
end

-- Find all tunable combustion engines in the current vehicle
function M.findCombustionEngines()
  local found = {}
  if not powertrain or not powertrain.getDevicesByCategory then
    return found
  end
  local engines = powertrain.getDevicesByCategory("engine") or {}
  for _, dev in ipairs(engines) do
    if dev and dev.type == "combustionEngine" and dev.torqueCurve then
      found[#found + 1] = dev
    end
  end
  table.sort(found, function(a, b)
    if a.name == "mainEngine" then return true end
    if b.name == "mainEngine" then return false end
    return tostring(a.name) < tostring(b.name)
  end)
  return found
end

-- Build a complete, immutable baseline snapshot of a combustionEngine
function M.analyzeEngine(engineDevice, vRef)
  if not engineDevice then
    return nil
  end
  vRef = vRef or v or {}
  local vData = vRef.data or {}
  local vConfig = vRef.config or {}

  local engineJbeam = findJbeamSectionForEngine(engineDevice, vData) or {}
  local fuelType = string.lower(engineDevice.requiredEnergyType or engineJbeam.requiredEnergyType or "gasoline")
  local isDiesel = (fuelType == "diesel")

  local hasTurbo = engineDevice.turbocharger and engineDevice.turbocharger.isExisting == true
  local hasSupercharger = engineDevice.supercharger and engineDevice.supercharger.isExisting == true
  local hasNitrous = engineDevice.nitrousOxideInjection and engineDevice.nitrousOxideInjection.isExisting == true

  local turboJbeamKey = engineJbeam.turbocharger or "turbocharger"
  local scJbeamKey = engineJbeam.supercharger or "supercharger"

  local turboInfo = nil
  if hasTurbo then
    local rawTurbo = vData[turboJbeamKey] or vData.turbocharger
    turboInfo = analyzeTurboJbeam(rawTurbo, engineDevice)
    if not turboInfo then
      hasTurbo = false
    end
  end

  local scInfo = nil
  if hasSupercharger then
    local rawSc = vData[scJbeamKey] or vData.supercharger
    scInfo = analyzeSuperchargerJbeam(rawSc, engineDevice)
    if not scInfo then
      hasSupercharger = false
    end
  end

  local inductionType = "na_petrol"
  if hasTurbo and hasSupercharger then
    inductionType = "twincharged"
  elseif isDiesel and hasTurbo then
    inductionType = "diesel_turbo"
  elseif isDiesel then
    inductionType = "diesel_na"
  elseif hasTurbo then
    inductionType = "turbo_petrol"
  elseif hasSupercharger then
    inductionType = "supercharged"
  end

  -- Snapshot full base torque curve (0..maxAvailableRPM)
  local baseTorqueCurve = {}
  local maxCurveKey = 0
  for k, val in pairs(engineDevice.torqueCurve) do
    if type(k) == "number" and type(val) == "number" then
      baseTorqueCurve[k] = val
      if k > maxCurveKey then maxCurveKey = k end
    end
  end

  -- Snapshot base burn efficiency table (0..100 load)
  local baseInvBurnEfficiencyTable = {}
  if type(engineDevice.invBurnEfficiencyTable) == "table" then
    for k, val in pairs(engineDevice.invBurnEfficiencyTable) do
      baseInvBurnEfficiencyTable[k] = val
    end
  end

  -- Snapshot gearbox & clutchlike devices (frictionClutch, dctGearbox, torqueConverter, centrifugalClutch)
  local gearbox = powertrain and powertrain.getDevice and powertrain.getDevice("gearbox") or nil
  local maxGearIndex = 6
  local gearboxType = "unknown"
  local gearRatios = {}
  if gearbox then
    gearboxType = gearbox.type or "unknown"
    maxGearIndex = max(gearbox.maxGearIndex or 1, 1)
    if type(gearbox.gearRatios) == "table" then
      for g, ratio in pairs(gearbox.gearRatios) do
        gearRatios[g] = ratio
      end
    end
  end

  local clutches = {}
  local primaryClutchType = "none"
  if powertrain and powertrain.getDevicesByCategory then
    local clutchCandidates = powertrain.getDevicesByCategory("clutchlike") or {}
    for _, cDev in ipairs(clutchCandidates) do
      if cDev and (cDev.parent == engineDevice or cDev.parent == nil or engineDevice.name == "mainEngine") then
        local t = tostring(cDev.type or "unknown")
        if t == "frictionClutch" or t == "centrifugalClutch" or t == "dctGearbox" or t == "torqueConverter" then
          clutches[#clutches + 1] = {
            name = cDev.name,
            type = t,
            device = cDev,
            lockTorque = cDev.lockTorque,
            clutchThermalsEnabledCoef = cDev.clutchThermalsEnabledCoef,
            lockupClutchTorque = cDev.lockupClutchTorque,
            converterTorque = cDev.converterTorque
          }
          if primaryClutchType == "none" then
            primaryClutchType = t
          end
        end
      end
    end
  end

  local dyno = M.extractDynoSummary(engineDevice) or {
    maxPowerHP = engineDevice.maxPower or 100,
    maxPowerKW = (engineDevice.maxPower or 100) * 0.735499,
    maxPowerRPM = floor((engineDevice.maxRPM or 6000) * 0.85),
    maxTorqueNm = engineDevice.maxTorque or 150,
    maxTorqueRPM = floor((engineDevice.maxRPM or 6000) * 0.55),
    maxRPM = engineDevice.maxRPM or 6000,
    curveName = "Engine",
    points = {}
  }

  -- Compute mechanical durability metrics
  local maxTorqueRating = engineDevice.maxTorqueRating or -1
  local hasTorqueRating = maxTorqueRating > 0
  local stockTorqueMargin = hasTorqueRating and (maxTorqueRating / max(dyno.maxTorqueNm, 1)) or 1.45
  local maxRPM = floor(engineDevice.maxRPM or 6000)
  local maxPhysicalRPM = floor((engineDevice.maxPhysicalAV or (maxRPM * 1.08 * RPM_TO_AV)) * AV_TO_RPM)
  local idleRPM = floor(engineDevice.idleRPM or 800)

  -- Estimate displacement/character heuristics from base torque & RPM band
  local rpmSpan = max(maxRPM - idleRPM, 1000)
  local peakPowerRpmRatio = clampVal((dyno.maxPowerRPM - idleRPM) / rpmSpan, 0.35, 1.0)
  local torqueToPowerRatio = dyno.maxTorqueNm / max(dyno.maxPowerHP, 1) -- High for diesels / big-block low-revving engines

  local vehicleModel = extractVehicleModel(vRef.vehicleDirectory or (vData.vehicleDirectory))
  local enginePartTag = extractEngineSlotPart(vConfig, engineDevice.name) or engineDevice.name or "mainEngine"
  local profileKey = string.format("%s::%s::%s", vehicleModel, enginePartTag, inductionType)

  local throttleInRate = 30
  local throttleOutRate = 15
  if type(engineDevice.throttleSmoother) == "table" then
    throttleInRate = engineDevice.throttleSmoother[false] or 30
    throttleOutRate = engineDevice.throttleSmoother[true] or 15
  end

  -- Determine stock peak boost
  local stockBoostPSI = 0
  if hasTurbo and turboInfo then
    stockBoostPSI = stockBoostPSI + turboInfo.stockTargetPSI
  end
  if hasSupercharger and scInfo then
    stockBoostPSI = stockBoostPSI + scInfo.stockMaxBoostPSI
  end

  local baseline = {
    engineName = engineDevice.name or "mainEngine",
    uiName = engineDevice.uiName or engineDevice.name or "Engine",
    vehicleModel = vehicleModel,
    configFilename = vConfig.partConfigFilename or "",
    enginePartTag = enginePartTag,
    profileKey = profileKey,

    -- Classification
    fuelType = fuelType,
    isDiesel = isDiesel,
    hasTurbo = hasTurbo,
    hasSupercharger = hasSupercharger,
    hasNitrous = hasNitrous,
    inductionType = inductionType,
    turboJbeamKey = turboJbeamKey,
    scJbeamKey = scJbeamKey,

    -- Immutable stock specs
    idleRPM = idleRPM,
    maxIdleThrottle = engineDevice.maxIdleThrottle or 0.15,
    starterThrottleKillTime = engineDevice.starterThrottleKillTime or 0.5,
    maxRPM = maxRPM,
    revLimiterRPM = floor(engineDevice.revLimiterRPM or maxRPM),
    hasRevLimiter = engineDevice.hasRevLimiter == true,
    revLimiterType = engineDevice.revLimiterType or "rpmDrop",
    revLimiterCutTime = engineDevice.revLimiterCutTime or 0.15,
    revLimiterAVDrop = engineDevice.revLimiterAVDrop or (maxRPM * 0.03 * RPM_TO_AV),
    revLimiterMaxAVDrop = engineDevice.revLimiterMaxAVDrop or (500 * RPM_TO_AV),
    revLimiterMaxAVOvershoot = engineDevice.revLimiterMaxAVOvershoot or (50 * RPM_TO_AV),
    originalApplyRevLimiter = engineDevice.applyRevLimiter,

    maxPhysicalRPM = maxPhysicalRPM,
    maxAvailableRPM = max(floor(engineDevice.maxAvailableRPM or maxCurveKey), maxRPM),
    redlineTorqueDropOffRange = engineDevice.redlineTorqueDropOffRange or 500,

    -- Mechanical limits
    maxTorqueRating = maxTorqueRating,
    hasTorqueRating = hasTorqueRating,
    maxOverTorqueDamage = engineDevice.maxOverTorqueDamage or 1000,
    maxOverRevDamage = engineDevice.maxOverRevDamage or 1500,
    stockTorqueMargin = stockTorqueMargin,

    -- Friction & inertia & afterfire
    friction = engineDevice.friction or 12,
    initialFriction = engineDevice.initialFriction or engineDevice.friction or 12,
    dynamicFriction = engineDevice.dynamicFriction or 0.02,
    engineBrakeTorque = engineDevice.engineBrakeTorque or 30,
    inertia = engineDevice.inertia or 0.15,
    instantAfterFireCoef = engineDevice.instantAfterFireCoef or 0,
    sustainedAfterFireCoef = engineDevice.sustainedAfterFireCoef or 0,
    particulates = engineDevice.particulates or 0.03,
    throttleInRate = throttleInRate,
    throttleOutRate = throttleOutRate,

    -- Thermals
    thermalsEnabled = engineDevice.thermalsEnabled == true,
    engineBlockMaterial = string.lower(engineDevice.engineBlockMaterial or "aluminum"),
    oilVolume = engineDevice.oilVolume or 4.5,
    cylinderWallTempDamageThreshold = engineDevice.cylinderWallTemperatureDamageThreshold or 145,

    -- Curves & dyno
    baseTorqueCurve = baseTorqueCurve,
    baseMaxCurveKey = maxCurveKey,
    baseInvBurnEfficiencyTable = baseInvBurnEfficiencyTable,
    stockDyno = dyno,
    stockBoostPSI = floor(stockBoostPSI * 10 + 0.5) * 0.1,
    peakPowerRpmRatio = peakPowerRpmRatio,
    torqueToPowerRatio = torqueToPowerRatio,

    -- Forced induction baselines
    turbo = turboInfo,
    supercharger = scInfo,

    -- Gearbox & Clutches
    gearboxType = gearboxType,
    maxGearIndex = maxGearIndex,
    gearRatios = gearRatios,
    clutches = clutches,
    hasClutch = (#clutches > 0),
    clutchType = primaryClutchType
  }

  return baseline
end

return M
