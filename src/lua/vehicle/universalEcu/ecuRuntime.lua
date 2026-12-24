-- Universal ECU Tuning System - Real Powertrain Runtime Applier
-- Modifies REAL BeamNG.drive v0.40+ combustionEngine, turbocharger, supercharger,
-- rev limiter, throttle body/pedal map, fuel burn efficiency table, and shift points.
-- Zero fake multipliers or cosmetic-only UI numbers.

local M = {}

local floor = math.floor
local max = math.max
local min = math.min
local abs = math.abs
local pow = math.pow

local RPM_TO_AV = 0.104719755
local AV_TO_RPM = 9.549296596425384
local PS_TO_WATT = 735.499

local function clampVal(x, lo, hi)
  if x < lo then return lo end
  if x > hi then return hi end
  return x
end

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

-- Exact BeamNG v0.40 rev limiter functions (matching combustionEngine.lua lines 660-702)
local function revLimiterSoftMethod(device, engineAV, throttle, dt)
  local limiterAV = min(device.revLimiterAV, device.tempRevLimiterAV)
  local correctedThrottle = -throttle * min(max(engineAV - limiterAV, 0), device.revLimiterMaxAVOvershoot) * device.invRevLimiterRange + throttle
  if device.isTempRevLimiterActive and correctedThrottle < throttle and device.setExhaustGainMufflingOffsetRevLimiter then
    device:setExhaustGainMufflingOffsetRevLimiter(-0.1, 2)
  end
  return correctedThrottle
end

local function revLimiterTimeMethod(device, engineAV, throttle, dt)
  local limiterAV = min(device.revLimiterAV, device.tempRevLimiterAV)
  if device.revLimiterActive then
    device.revLimiterActiveTimer = device.revLimiterActiveTimer - dt
    local revLimiterAVThreshold = min(limiterAV - device.revLimiterMaxAVDrop, limiterAV)
    device.revLimiterActive = device.revLimiterActiveTimer > 0 and engineAV > revLimiterAVThreshold
    device.revLimiterWasActiveTimer = 0
    return 0
  end
  if engineAV > limiterAV and not device.revLimiterActive then
    device.revLimiterActiveTimer = device.revLimiterCutTime
    device.revLimiterActive = true
    device.revLimiterWasActiveTimer = 0
    return 0
  end
  return throttle
end

local function revLimiterRPMDropMethod(device, engineAV, throttle, dt)
  local limiterAV = min(device.revLimiterAV, device.tempRevLimiterAV)
  if device.revLimiterActive or engineAV > limiterAV then
    local revLimiterAVThreshold = min(limiterAV - device.revLimiterAVDrop, limiterAV)
    device.revLimiterActive = engineAV > revLimiterAVThreshold
    device.revLimiterWasActiveTimer = 0
    return 0
  end
  return throttle
end

-- Smooth 3-band RPM torque multiplier (Low / Mid / High) with smoothstep blending
local function smoothstep(edge0, edge1, x)
  local t = clampVal((x - edge0) / max(edge1 - edge0, 1e-6), 0, 1)
  return t * t * (3 - 2 * t)
end

local function evalBandMultiplier(rpm, idleRPM, maxRPM, lowMult, midMult, highMult, globalMult)
  local span = max(maxRPM - idleRPM, 500)
  local norm = clampVal((rpm - idleRPM) / span, 0, 1)
  -- Blend low (0..0.35) -> mid (0.35..0.72) -> high (0.72..1.0)
  local m
  if norm <= 0.50 then
    local w = smoothstep(0.10, 0.50, norm)
    m = lowMult + (midMult - lowMult) * w
  else
    local w = smoothstep(0.50, 0.90, norm)
    m = midMult + (highMult - midMult) * w
  end
  return m * globalMult
end

-- Build real modified device.torqueCurve (0-based integer RPM keys) with proper redline extension!
-- Remember combustionEngine.lua:2009-2030: stock curve drops to 0 right past stock maxRPM,
-- so when raising revLimiterRPM we MUST extrapolate smoothly with natural high-RPM VE falloff
-- and place the redline drop-off AFTER the new revLimiterRPM!
local function buildTunedTorqueCurve(baseline, cfg)
  local baseCurve = baseline.baseTorqueCurve
  local idleRPM = baseline.idleRPM
  local stockMaxRPM = baseline.maxRPM
  local targetMaxRPM = max(floor(cfg.revLimiterRPM or stockMaxRPM), idleRPM + 500)
  local dropRange = clampVal(baseline.redlineTorqueDropOffRange or 500, 100, targetMaxRPM)

  local isStock = (cfg.stageId == "stock")
  if isStock then
    return safeDeepCopy(baseCurve), max(baseline.baseMaxCurveKey, stockMaxRPM + dropRange * 2)
  end

  local lowMult = (cfg.torqueLowPct or 100) * 0.01
  local midMult = (cfg.torqueMidPct or 100) * 0.01
  local highMult = (cfg.torqueHighPct or 100) * 0.01
  local globalMult = (cfg.globalTorquePct or 100) * 0.01

  local newCurve = {}
  local stallCutoff = floor(idleRPM * 0.3)

  -- Sample clean slope near top of usable stock band (85%..98% stockMaxRPM) for realistic high-RPM extension
  local refRpmA = max(floor(stockMaxRPM * 0.85), idleRPM + 200)
  local refRpmB = max(floor(stockMaxRPM * 0.97), refRpmA + 100)
  local tqA = baseCurve[refRpmA] or 0
  local tqB = baseCurve[refRpmB] or tqA
  -- Natural VE rolloff slope (never rises uncontrollably past stock redline)
  local rawSlope = (tqB - tqA) / max(refRpmB - refRpmA, 1)
  local extSlope = min(rawSlope, -tqB * 0.00018) -- gentle natural breathing rolloff
  local minFloorRatio = baseline.isDiesel and 0.55 or 0.68

  local stockSafeEnd = floor(stockMaxRPM * 0.98)
  local lastTunedTorque = 0

  for rpm = 0, targetMaxRPM do
    if rpm <= stallCutoff then
      newCurve[rpm] = 0
    else
      local baseTq
      if rpm <= stockSafeEnd then
        baseTq = baseCurve[rpm] or 0
      else
        -- Smooth volumetric breathing continuation up to new redline
        local extraRPM = rpm - stockSafeEnd
        local anchor = baseCurve[stockSafeEnd] or tqB
        local extrapolated = anchor + extSlope * extraRPM
        baseTq = max(extrapolated, anchor * minFloorRatio)
      end

      -- Keep idle stability clean: ramp tuning gain smoothly from idleRPM*0.9 to idleRPM*1.35
      local idleBlend = smoothstep(idleRPM * 0.9, idleRPM * 1.35, rpm)
      local mult = 1.0 + (evalBandMultiplier(rpm, idleRPM, targetMaxRPM, lowMult, midMult, highMult, globalMult) - 1.0) * idleBlend
      local tunedTq = max(baseTq * mult, 0)
      newCurve[rpm] = tunedTq
      lastTunedTorque = tunedTq
    end
  end

  -- Graceful natural redline drop-off past targetMaxRPM (identical to combustionEngine.lua:2020-2022)
  local dropHalf = floor(targetMaxRPM + dropRange * 0.5)
  local dropFull = floor(targetMaxRPM + dropRange)
  local dropZero = floor(targetMaxRPM + dropRange * 2)

  for rpm = targetMaxRPM + 1, dropZero do
    local val
    if rpm <= dropHalf then
      local t = (rpm - targetMaxRPM) / max(dropHalf - targetMaxRPM, 1)
      val = lastTunedTorque * (1.0 - 0.30 * t)
    elseif rpm <= dropFull then
      local t = (rpm - dropHalf) / max(dropFull - dropHalf, 1)
      val = lastTunedTorque * (0.70 - 0.50 * t)
    else
      local t = (rpm - dropFull) / max(dropZero - dropFull, 1)
      val = lastTunedTorque * (0.20 * (1.0 - t))
    end
    newCurve[rpm] = max(val, 0)
  end

  return newCurve, dropZero
end

-- Build real tuned turbocharger jbeam table and initialize BeamNG's turbocharger subsystem
local function applyTurbochargerTune(device, baseline, cfg)
  if not baseline.hasTurbo or not baseline.turbo or not device.turbocharger or not device.turbocharger.init then
    return
  end

  local tBase = baseline.turbo
  if cfg.stageId == "stock" then
    local restored = safeDeepCopy(tBase.baseJbeam)
    device.turbocharger.init(device, restored)
    if device.turbocharger.setWastegateOffset then
      device.turbocharger.setWastegateOffset(0)
    end
    return
  end

  local tuned = safeDeepCopy(tBase.baseJbeam)
  local targetPSI = max(cfg.turboTargetPSI or tBase.stockTargetPSI, 1.5)
  local stockPSI = max(tBase.stockTargetPSI, 1.0)
  local boostRatio = targetPSI / stockPSI
  local spoolGain = clampVal((cfg.turboSpoolGainPct or 100) * 0.01, 0.75, 1.75)

  -- 1) Per-gear wastegateStart & wastegateLimit tables (native BeamNG turbocharger.lua feature!)
  local maxGear = clampVal(baseline.maxGearIndex or 6, 1, 18)
  local wgStartTable = {}
  local wgLimitTable = {}
  local wgWindow = clampVal(max(tBase.stockWastegateLimitPSI - tBase.stockWastegateStartPSI, 0.8), 0.5, 2.5)
  local highestTarget = 0

  for g = 1, maxGear do
    local gearPct = 100
    if cfg.gearBoostEnabled and type(cfg.gearBoostPct) == "table" then
      gearPct = clampVal(tonumber(cfg.gearBoostPct[g]) or 100, 35, 115)
    end
    local gearTarget = max(targetPSI * (gearPct * 0.01), 1.5)
    wgStartTable[g] = max(gearTarget - wgWindow * 0.5, 1.0)
    wgLimitTable[g] = gearTarget + wgWindow * 0.5
    if gearTarget > highestTarget then
      highestTarget = gearTarget
    end
  end
  -- Ensure turbocharger.lua's maxWastegateStart/Limit & getTorqueCoefs reflect true peak boost
  -- even when the user lowers overdrive gear boost below an intermediate gear.
  wgStartTable[maxGear + 1] = max(highestTarget - wgWindow * 0.5, 1.0)
  wgLimitTable[maxGear + 1] = highestTarget + wgWindow * 0.5
  tuned.wastegateStart = wgStartTable
  tuned.wastegateLimit = wgLimitTable

  -- 2) Scale compressor map ceiling ONLY when target boost exceeds stock pressurePSI map ceiling
  --    (simulating upgraded wastegate actuator / compressor wheel porting on Stage 2/3/Custom)
  local neededMapPSI = highestTarget * 1.16
  if neededMapPSI > tBase.maxMapPSI and type(tuned.pressurePSI) == "table" then
    local mapScale = clampVal(neededMapPSI / max(tBase.maxMapPSI, 1), 1.0, 2.1)
    for i = 1, #tuned.pressurePSI do
      local pt = tuned.pressurePSI[i]
      if type(pt) == "table" and type(pt[2]) == "number" and pt[2] > 0 then
        pt[2] = pt[2] * mapScale
      end
    end
  end

  -- 3) Ensure turbine exhaust power can physically reach the new boost target + spool response
  --    (turbocharger.lua: curTurboAV equilibrium = sqrt((0.9*engRatio*exhaustCurve*maxExhaustPower - friction)/backPressure))
  local exhaustBoostCompensation = boostRatio > 1.0 and (1.0 + (boostRatio - 1.0) * 0.45) or 1.0
  local spoolPowerScale = clampVal(exhaustBoostCompensation * (0.75 + 0.25 * spoolGain), 0.75, 2.25)
  tuned.maxExhaustPower = (tBase.maxExhaustPower or 100) * spoolPowerScale

  -- Slightly reduce effective turbine lag / boost smoothing lag with higher spool gain
  local inertiaScale = clampVal(1.0 / (0.65 + 0.35 * spoolGain), 0.58, 1.35)
  tuned.inertia = max((tBase.inertia or 0.25) * inertiaScale, 0.03)
  tuned.pressureRatePSI = max((tBase.pressureRatePSI or 30) * clampVal(spoolGain, 0.8, 1.8), 15)

  -- Extend engineDef curve if rev limiter was raised past the original engineDef RPM range
  if type(tuned.engineDef) == "table" and #tuned.engineDef >= 2 then
    local lastPt = tuned.engineDef[#tuned.engineDef]
    local targetMaxRPM = cfg.revLimiterRPM or baseline.maxRPM
    if lastPt and type(lastPt[1]) == "number" and lastPt[1] < targetMaxRPM + 500 then
      local prevPt = tuned.engineDef[#tuned.engineDef - 1]
      local lastEff = (lastPt[2] and lastPt[2] > 0.15) and lastPt[2] or (prevPt and prevPt[2] or 0.55)
      local lastExh = lastPt[3] or 1.0
      tuned.engineDef[#tuned.engineDef + 1] = {targetMaxRPM + 500, max(lastEff * 0.88, 0.35), lastExh}
    end
  end

  -- Re-init turbocharger cleanly (updates all curves, wastegateStart/Limit, electrics.turboBoostMax, getTorqueCoefs)
  device.turbocharger.init(device, tuned)
  if device.turbocharger.setWastegateOffset then
    device.turbocharger.setWastegateOffset(0)
  end
end

-- Build real tuned supercharger jbeam table and initialize BeamNG's supercharger subsystem
local function applySuperchargerTune(device, baseline, cfg)
  if not baseline.hasSupercharger or not baseline.supercharger or not device.supercharger or not device.supercharger.init then
    return
  end

  local scBase = baseline.supercharger
  if cfg.stageId == "stock" then
    local restored = safeDeepCopy(scBase.baseJbeam)
    device.supercharger.init(device, restored)
    if device.supercharger.setBypassPressure then
      device.supercharger.setBypassPressure(9999)
    end
    return
  end

  local tuned = safeDeepCopy(scBase.baseJbeam)
  local pulleyMult = clampVal((cfg.scPulleyRatioPct or 100) * 0.01, 0.75, 1.75)
  tuned.gearRatio = scBase.gearRatio * pulleyMult

  -- Expand blower maxRPM headroom so raised engine redline + pulley overdrive stays on the curve
  local targetMaxRPM = cfg.revLimiterRPM or baseline.maxRPM
  local requiredBlowerRPM = math.ceil(targetMaxRPM * tuned.gearRatio * 1.08)
  tuned.maxRPM = max(scBase.maxBlowerRPM * max(pulleyMult, 1.0), requiredBlowerRPM)

  -- Realistic slight parasitic crank loss increase when overdriving a blower hard
  if pulleyMult > 1.0 then
    tuned.crankLossPer1kRPM = scBase.crankLossPer1kRPM * (1.0 + (pulleyMult - 1.0) * 0.25)
  end

  -- Sharper boost controller throttle-to-boost curve on higher throttle response
  if type(tuned.boostController) == "table" and (cfg.throttleResponsePct or 100) > 105 then
    local respBoost = clampVal(((cfg.throttleResponsePct or 100) - 100) * 0.0025, 0, 0.25)
    for i = 1, #tuned.boostController do
      local pt = tuned.boostController[i]
      if type(pt) == "table" and type(pt[1]) == "number" and type(pt[2]) == "number" and pt[1] > 0 and pt[1] < 100 then
        pt[2] = min(pt[2] + respBoost, 1.0)
      end
    end
  end

  device.supercharger.init(device, tuned)
  if device.supercharger.setBypassPressure then
    device.supercharger.setBypassPressure(cfg.scBypassPSI or 9999)
  end
end

-- Configure real combustionEngine rev limiter (RPM, type, physical headroom)
local function applyRevLimiter(device, baseline, cfg)
  local targetRPM = floor(cfg.revLimiterRPM or baseline.maxRPM)
  local targetAV = targetRPM * RPM_TO_AV

  device.maxRPM = targetRPM
  device.maxAV = targetAV
  device.revLimiterRPM = targetRPM
  device.revLimiterAV = targetAV

  if cfg.stageId == "stock" then
    device.hasRevLimiter = baseline.hasRevLimiter
    device.revLimiterType = baseline.revLimiterType
    device.revLimiterCutTime = baseline.revLimiterCutTime
    device.revLimiterAVDrop = baseline.revLimiterAVDrop
    device.revLimiterMaxAVDrop = baseline.revLimiterMaxAVDrop
    device.revLimiterMaxAVOvershoot = baseline.revLimiterMaxAVOvershoot
    device.maxPhysicalAV = baseline.maxPhysicalRPM * RPM_TO_AV
    if baseline.originalApplyRevLimiter then
      device.applyRevLimiter = baseline.originalApplyRevLimiter
    end
  else
    device.hasRevLimiter = true
    local rType = cfg.revLimiterType or baseline.revLimiterType or "rpmDrop"
    device.revLimiterType = rType

    -- Keep realistic physical overrev ceiling (slightly raised only when rev limiter is raised,
    -- still allowing real catastrophic overrev damage on bad downshifts!)
    local minPhysicalRPM = targetRPM + (baseline.isDiesel and 250 or 450)
    device.maxPhysicalAV = max(baseline.maxPhysicalRPM, minPhysicalRPM) * RPM_TO_AV

    if rType == "soft" then
      device.revLimiterMaxAVOvershoot = (baseline.isDiesel and 80 or 60) * RPM_TO_AV
      device.revLimiterMaxAV = targetAV + device.revLimiterMaxAVOvershoot
      device.invRevLimiterRange = 1 / max(device.revLimiterMaxAVOvershoot, 0.1)
      device.applyRevLimiter = revLimiterSoftMethod
    elseif rType == "timeBased" then
      -- Snappy race ignition-cut bounce
      device.revLimiterCutTime = cfg.stageId == "stage3" and 0.075 or 0.10
      device.revLimiterMaxAVDrop = 320 * RPM_TO_AV
      device.revLimiterActiveTimer = 0
      device.applyRevLimiter = revLimiterTimeMethod
    else
      device.revLimiterAVDrop = max(targetRPM * 0.025, 140) * RPM_TO_AV
      device.applyRevLimiter = revLimiterRPMDropMethod
    end
  end

  if device.resetTempRevLimiter then
    device:resetTempRevLimiter()
  end

  -- Sync powertrain.engineData so sounds/UI match new redline
  if powertrain and type(powertrain.engineData) == "table" then
    for _, ed in ipairs(powertrain.engineData) do
      if type(ed) == "table" then
        ed.maxRPM = targetRPM
        ed.maxSoundRPM = targetRPM
      end
    end
  end
end

-- Update vehicleController automatic/DCT shift points proportionally so auto gearboxes rev out cleanly
local savedShiftPoints = nil

local function syncTransmissionShiftPoints(baseline, targetMaxRPM)
  if not controller or not controller.mainController then
    return
  end
  local ok = pcall(function()
    if type(debug) ~= "table" or type(debug.getupvalue) ~= "function" then
      return
    end
    local fn = controller.mainController.updateGFX
    if type(fn) ~= "function" then
      return
    end
    local shiftPointsRef = nil
    local controlLogicRef = nil
    local idx = 1
    while true do
      local name, val = debug.getupvalue(fn, idx)
      if not name then break end
      if name == "controlLogicModule" and type(val) == "table" then
        controlLogicRef = val
      end
      idx = idx + 1
    end
    -- Also check sendShiftPointDebugData or init for shiftPoints table
    local fn2 = controller.mainController.vehicleActivated or controller.mainController.reset
    if type(fn2) == "function" then
      local i2 = 1
      while true do
        local name, val = debug.getupvalue(fn2, i2)
        if not name then break end
        if name == "shiftPoints" and type(val) == "table" then
          shiftPointsRef = val
        end
        if name == "sendShiftPointDebugData" and type(val) == "function" then
          local i3 = 1
          while true do
            local n3, v3 = debug.getupvalue(val, i3)
            if not n3 then break end
            if n3 == "shiftPoints" and type(v3) == "table" then
              shiftPointsRef = v3
              break
            end
            i3 = i3 + 1
          end
        end
        i2 = i2 + 1
      end
    end

    if controlLogicRef and controlLogicRef.maxRPM then
      controlLogicRef.maxRPM = targetMaxRPM
    end

    if shiftPointsRef then
      if not savedShiftPoints then
        savedShiftPoints = safeDeepCopy(shiftPointsRef)
      end
      local rpmScale = targetMaxRPM / max(baseline.maxRPM, 1000)
      local maxShiftAV = min(targetMaxRPM * 0.975, targetMaxRPM - 120) * RPM_TO_AV
      for g, sp in pairs(shiftPointsRef) do
        local orig = savedShiftPoints[g]
        if orig and type(sp) == "table" and g > 0 then
          sp.highShiftUpAV = min(orig.highShiftUpAV * rpmScale, maxShiftAV)
          sp.highShiftDownAV = min(orig.highShiftDownAV * clampVal(rpmScale, 0.9, 1.12), maxShiftAV * 0.85)
        end
      end
    end
  end)
  return ok
end

function M.resetCachedShiftPoints()
  savedShiftPoints = nil
end

-- Apply realistic fuel consumption map (device.invBurnEfficiencyTable, indexed 0..100 load)
local function applyFuelMap(device, baseline, cfg)
  if type(device.invBurnEfficiencyTable) ~= "table" then
    return
  end
  if cfg.stageId == "stock" then
    for loadIdx, baseInvEff in pairs(baseline.baseInvBurnEfficiencyTable) do
      device.invBurnEfficiencyTable[loadIdx] = baseInvEff
    end
    return
  end

  local enrichFrac = (cfg.fuelEnrichmentPct or 0) * 0.01
  local stageId = cfg.stageId

  for loadIdx, baseInvEff in pairs(baseline.baseInvBurnEfficiencyTable) do
    if type(loadIdx) == "number" and type(baseInvEff) == "number" then
      local mult = 1.0
      if stageId == "stage1" then
        -- Stage 1: lean-cruise optimization in 15..55% load (-4% fuel burn), slight enrichment above 70% (+6..10%)
        if loadIdx >= 15 and loadIdx <= 55 then
          mult = 0.96
        elseif loadIdx > 65 then
          local w = (loadIdx - 65) / 35
          mult = 1.0 + w * max(enrichFrac, 0.06)
        end
      else
        -- Stage 2 / Stage 3 / Custom: progressive high-load fueling enrichment (or user lean bias)
        local lowLoadFactor = enrichFrac > 0 and (enrichFrac * 0.25) or (enrichFrac * 0.70)
        local w = smoothstep(35, 95, loadIdx)
        mult = 1.0 + lowLoadFactor + w * (enrichFrac - lowLoadFactor)
      end
      device.invBurnEfficiencyTable[loadIdx] = baseInvEff * clampVal(mult, 0.80, 1.65)
    end
  end
end

-- Apply throttle actuator slew rate & exhaust burble / afterfire tuning
local function applyThrottleAndAfterfire(device, baseline, cfg)
  local respMult = clampVal((cfg.throttleResponsePct or 100) * 0.01, 0.65, 2.25)

  -- Tune real throttle body smoother rates (filters.lua: [false] = inRate, [true] = outRate)
  if type(device.throttleSmoother) == "table" then
    if cfg.stageId == "stock" then
      device.throttleSmoother[false] = baseline.throttleInRate
      device.throttleSmoother[true] = baseline.throttleOutRate
    else
      local inRate = clampVal(baseline.throttleInRate * pow(respMult, 1.45), 14, 160)
      local outRate = clampVal(baseline.throttleOutRate * clampVal(0.85 + 0.35 * respMult, 0.75, 2.0), 10, 80)
      device.throttleSmoother[false] = inRate
      device.throttleSmoother[true] = outRate
    end
  end

  -- Realistic exhaust afterfire / overrun burble (petrol only; diesels stay at 0!)
  if cfg.stageId == "stock" or baseline.isDiesel then
    device.instantAfterFireCoef = baseline.instantAfterFireCoef
    device.sustainedAfterFireCoef = baseline.sustainedAfterFireCoef
  else
    local lvl = cfg.afterfireLevel or 0
    if lvl <= 0 then
      device.instantAfterFireCoef = baseline.instantAfterFireCoef
      device.sustainedAfterFireCoef = baseline.sustainedAfterFireCoef
    elseif lvl == 1 then
      device.instantAfterFireCoef = max(baseline.instantAfterFireCoef * 1.25, 0.35)
      device.sustainedAfterFireCoef = max(baseline.sustainedAfterFireCoef * 1.15, 0.20)
    elseif lvl == 2 then
      device.instantAfterFireCoef = max(baseline.instantAfterFireCoef * 1.65, 0.70)
      device.sustainedAfterFireCoef = max(baseline.sustainedAfterFireCoef * 1.50, 0.45)
    else
      device.instantAfterFireCoef = max(baseline.instantAfterFireCoef * 2.20, 1.15)
      device.sustainedAfterFireCoef = max(baseline.sustainedAfterFireCoef * 2.00, 0.85)
    end
  end
end

-- Master Apply Function: applies a full ECU configuration to real BeamNG powertrain devices
function M.applyConfiguration(device, baseline, cfg)
  if not device or not baseline or not cfg then
    return false
  end

  -- 1) Update rev limiter & maxRPM FIRST (turbocharger.init & supercharger.init read device.maxRPM!)
  applyRevLimiter(device, baseline, cfg)

  -- 2) Rebuild real engine torque curve with redline extension
  local newTorqueCurve, maxKey = buildTunedTorqueCurve(baseline, cfg)
  device.torqueCurve = newTorqueCurve
  device.maxAvailableRPM = max(baseline.maxAvailableRPM, maxKey)
  device.idleTorque = device.torqueCurve[floor(device.idleRPM or baseline.idleRPM)] or 0

  -- 3) Apply realistic mechanical torque rating stabilization margin (NEVER unlimited!)
  if baseline.hasTorqueRating then
    if cfg.stageId == "stock" then
      device.maxTorqueRating = baseline.maxTorqueRating
    else
      local marginScale = clampVal(cfg.mechanicalMarginScale or 1.05, 0.95, 1.15)
      device.maxTorqueRating = baseline.maxTorqueRating * marginScale
    end
  end

  -- 4) Re-initialize real turbocharger & supercharger with tuned boost/spool/per-gear wastegate
  applyTurbochargerTune(device, baseline, cfg)
  applySuperchargerTune(device, baseline, cfg)

  -- 5) Apply real fuel consumption map (invBurnEfficiencyTable)
  applyFuelMap(device, baseline, cfg)

  -- 6) Apply throttle actuator dynamics & exhaust burble
  applyThrottleAndAfterfire(device, baseline, cfg)

  -- 7) Recompute BeamNG's torqueData & throttle map power reference, and notify built-in TorqueCurve UI!
  if device.getTorqueData then
    device.torqueData = device:getTorqueData()
    device.maxPower = device.torqueData.maxPower
    device.maxTorque = device.torqueData.maxTorque
    device.maxPowerThrottleMap = (device.torqueData.maxPower or 100) * PS_TO_WATT
  end
  if device.sendTorqueData then
    device:sendTorqueData(device.torqueData)
  end

  -- 8) Sync automatic/DCT shift points cleanly
  syncTransmissionShiftPoints(baseline, device.maxRPM)

  return true
end

-- Runtime per-frame update (runs inside vehicle extension updateGFX, right after controller.updateGFX)
function M.updateRuntimeGFX(device, baseline, cfg, protectionState, wearState, dt)
  if not device or not baseline or not cfg then
    return
  end

  -- 1) Keep tachometers synced with tuned redline
  if electrics and electrics.values then
    electrics.values.maxrpm = device.maxRPM
  end

  -- 2) Real Electronic Drive-By-Wire Throttle Pedal Map (only when tuned and not mid-shift)
  if cfg.stageId ~= "stock" and electrics and electrics.values then
    local respPct = cfg.throttleResponsePct or 100
    if abs(respPct - 100) >= 2 and not electrics.values.isShifting then
      local tName = device.electricsThrottleName or "throttle"
      local rawT = electrics.values[tName]
      if type(rawT) == "number" and rawT > 0.004 and rawT < 0.996 then
        -- Monotonic gamma curve: >100% opens throttle earlier/crisper; <100% softens low-pedal sensitivity
        local gamma = clampVal(respPct * 0.01, 0.65, 2.25)
        electrics.values[tName] = clampVal(pow(rawT, 1.0 / gamma), 0, 1)
      end
    end
  end

  -- 3) Real Per-Gear Supercharger Bypass Control + Thermal Protection Boost Derating
  local boostDerateFrac = (protectionState and protectionState.boostDerateFrac) or 0 -- 0 = none, up to 1 = wastegate spring
  local torqueLimitCoef = (protectionState and protectionState.torqueLimitCoef) or 1.0
  local wearPowerCoef = (wearState and wearState.powerCoef) or 1.0

  -- Apply turbocharger dynamic wastegate offset for thermal protection derating
  if baseline.hasTurbo and baseline.turbo and device.turbocharger and device.turbocharger.setWastegateOffset then
    local targetPSI = cfg.stageId == "stock" and baseline.turbo.stockTargetPSI or (cfg.turboTargetPSI or baseline.turbo.stockTargetPSI)
    local gear = (electrics and electrics.values and electrics.values.gearIndex) or 1
    local gearPct = 100
    if cfg.stageId ~= "stock" and cfg.gearBoostEnabled and type(cfg.gearBoostPct) == "table" then
      gearPct = clampVal(tonumber(cfg.gearBoostPct[gear]) or 100, 35, 115)
    end
    local gearTargetPSI = targetPSI * (gearPct * 0.01)
    -- Thermal derate pulls boost smoothly down toward safe low-boost floor (45% of stock boost)
    local safeFloorPSI = max(baseline.turbo.stockTargetPSI * 0.45, 2.0)
    local boostPullPSI = -max(gearTargetPSI - safeFloorPSI, 0) * boostDerateFrac
    device.turbocharger.setWastegateOffset(boostPullPSI)
  end

  -- Apply supercharger electronic bypass valve for BOTH per-gear boost AND thermal protection!
  if baseline.hasSupercharger and baseline.supercharger and device.supercharger and device.supercharger.setBypassPressure then
    if cfg.stageId == "stock" and boostDerateFrac <= 0.001 then
      device.supercharger.setBypassPressure(9999)
    else
      local pulleyMult = cfg.stageId == "stock" and 1.0 or clampVal((cfg.scPulleyRatioPct or 100) * 0.01, 0.75, 1.75)
      local peakScPSI = baseline.supercharger.stockMaxBoostPSI * pulleyMult
      local maxAllowedPSI = cfg.stageId == "stock" and peakScPSI or min(cfg.scBypassPSI or (peakScPSI * 1.15), peakScPSI * 1.15)
      local capPSI = maxAllowedPSI
      local gear = (electrics and electrics.values and electrics.values.gearIndex) or 1
      if cfg.stageId ~= "stock" and cfg.gearBoostEnabled and type(cfg.gearBoostPct) == "table" then
        local gearPct = clampVal(tonumber(cfg.gearBoostPct[gear]) or 100, 35, 115)
        if gearPct < 100 then
          -- Scale directly from true tuned peak supercharger pressure (not oversized headroom) so low gears genuinely clamp boost!
          capPSI = min(maxAllowedPSI, peakScPSI * (gearPct * 0.01))
        end
      end
      if boostDerateFrac > 0.001 then
        capPSI = min(capPSI, peakScPSI) * (1.0 - 0.65 * boostDerateFrac)
      end
      device.supercharger.setBypassPressure(max(capPSI, 1.0))
    end
  end

  -- 4) Real Torque Limiter (Thermal Protection Limp Mode + Wear Compression Loss)
  -- Uses native combustionEngine.lua:753 `device.maxTorqueLimit`!
  local combinedCoef = torqueLimitCoef * wearPowerCoef
  if combinedCoef < 0.999 then
    local peakPossibleTorque = max(device.maxTorque or baseline.stockDyno.maxTorqueNm or 200, 50)
    -- When thermal limp is active, cap directly to safe fraction of stock torque
    if torqueLimitCoef < 0.999 then
      local refTorque = max(baseline.stockDyno.maxTorqueNm or peakPossibleTorque, 50)
      device.maxTorqueLimit = max(refTorque * torqueLimitCoef * wearPowerCoef, 30)
    else
      device.maxTorqueLimit = max(peakPossibleTorque * wearPowerCoef, 30)
    end
  else
    device.maxTorqueLimit = math.huge
  end

  -- 5) Soft Temp Rev Limiter during severe thermal limp mode
  if protectionState and protectionState.limpRevLimitRPM and device.setTempRevLimiter then
    device:setTempRevLimiter(protectionState.limpRevLimitRPM * RPM_TO_AV, 200 * RPM_TO_AV)
  elseif device.isTempRevLimiterActive and device.resetTempRevLimiter then
    device:resetTempRevLimiter()
  end
end

return M
