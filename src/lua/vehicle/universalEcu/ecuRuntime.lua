-- Universal ECU Tuning System v1.0 - Real Powertrain Runtime Applier
-- Modifies REAL BeamNG.drive v0.40+ combustionEngine, turbocharger, supercharger,
-- advanced rev limiter, exhaust valve flow/audio, race fuel stoichiometry/octane,
-- cold-start friction/enrichment/guard, throttle pedal map, and shift points.

local M = {}

local advancedRevLimiter = require("universalEcu/advancedRevLimiter")
local exhaustValve = require("universalEcu/exhaustValve")
local raceFuel = require("universalEcu/raceFuel")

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

local function smoothstep(edge0, edge1, x)
  local t = clampVal((x - edge0) / max(edge1 - edge0, 1e-6), 0, 1)
  return t * t * (3 - 2 * t)
end

local function evalBandMultiplier(rpm, idleRPM, maxRPM, lowMult, midMult, highMult, globalMult)
  local span = max(maxRPM - idleRPM, 500)
  local norm = clampVal((rpm - idleRPM) / span, 0, 1)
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

-- Build real modified device.torqueCurve (0-based integer RPM keys) with redline extension,
-- Race Fuel torque/timing scaling, Exhaust Valve backpressure/flow factor, and Limiter Delete over-rev tail!
local function buildTunedTorqueCurve(baseline, cfg, fuelProfile, valveCfg, revCfg)
  local baseCurve = baseline.baseTorqueCurve
  local idleRPM = baseline.idleRPM
  local stockMaxRPM = baseline.maxRPM
  local targetMaxRPM = max(floor(cfg.revLimiterRPM or stockMaxRPM), idleRPM + 500)
  local dropRange = clampVal(baseline.redlineTorqueDropOffRange or 500, 100, targetMaxRPM)
  local isLimiterDelete = (revCfg and revCfg.style == "limiter_delete") == true

  local fuelTorqueMult = raceFuel.getTorqueMultiplier(fuelProfile, baseline)
  local valveFlowMult = exhaustValve.getFlowMultiplier(valveCfg)
  local extraMult = fuelTorqueMult * valveFlowMult

  local isPureStock = (cfg.stageId == "stock") and (abs(extraMult - 1.0) < 0.0005) and (targetMaxRPM == stockMaxRPM) and (not isLimiterDelete)
  if isPureStock then
    return safeDeepCopy(baseCurve), max(baseline.baseMaxCurveKey, stockMaxRPM + dropRange * 2)
  end

  local lowMult = (cfg.torqueLowPct or 100) * 0.01
  local midMult = (cfg.torqueMidPct or 100) * 0.01
  local highMult = (cfg.torqueHighPct or 100) * 0.01
  local globalMult = (cfg.globalTorquePct or 100) * 0.01

  local newCurve = {}
  local stallCutoff = floor(idleRPM * 0.3)

  local refRpmA = max(floor(stockMaxRPM * 0.85), idleRPM + 200)
  local refRpmB = max(floor(stockMaxRPM * 0.97), refRpmA + 100)
  local tqA = baseCurve[refRpmA] or 0
  local tqB = baseCurve[refRpmB] or tqA
  local rawSlope = (tqB - tqA) / max(refRpmB - refRpmA, 1)
  local extSlope = min(rawSlope, -tqB * 0.00018)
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
        local extraRPM = rpm - stockSafeEnd
        local anchor = baseCurve[stockSafeEnd] or tqB
        local extrapolated = anchor + extSlope * extraRPM
        baseTq = max(extrapolated, anchor * minFloorRatio)
      end

      -- Keep idle stability clean while applying stage + fuel + exhaust valve flow smoothly above idle
      local idleBlend = smoothstep(idleRPM * 0.9, idleRPM * 1.35, rpm)
      -- Exhaust backpressure mainly affects mid-to-high RPM breathing
      local highRpmWeight = smoothstep(idleRPM * 1.2, targetMaxRPM * 0.75, rpm)
      local localValveMult = 1.0 + (valveFlowMult - 1.0) * highRpmWeight
      local bandMult = evalBandMultiplier(rpm, idleRPM, targetMaxRPM, lowMult, midMult, highMult, globalMult)
      local combined = bandMult * fuelTorqueMult * localValveMult
      local mult = 1.0 + (combined - 1.0) * idleBlend
      local tunedTq = max(baseTq * mult, 0)
      newCurve[rpm] = tunedTq
      lastTunedTorque = tunedTq
    end
  end

  local dropHalf, dropFull, dropZero
  if isLimiterDelete then
    -- Limiter Delete: allow engine to rev freely well past redline with gradual natural VE roll-off
    local freeTail = max(floor(targetMaxRPM * 0.70), 4500)
    dropHalf = floor(targetMaxRPM + freeTail * 0.45)
    dropFull = floor(targetMaxRPM + freeTail * 0.80)
    dropZero = floor(targetMaxRPM + freeTail)
    for rpm = targetMaxRPM + 1, dropZero do
      local val
      if rpm <= dropHalf then
        local t = (rpm - targetMaxRPM) / max(dropHalf - targetMaxRPM, 1)
        val = lastTunedTorque * (1.0 - 0.18 * t)
      elseif rpm <= dropFull then
        local t = (rpm - dropHalf) / max(dropFull - dropHalf, 1)
        val = lastTunedTorque * (0.82 - 0.37 * t)
      else
        local t = (rpm - dropFull) / max(dropZero - dropFull, 1)
        val = lastTunedTorque * (0.45 * (1.0 - t))
      end
      newCurve[rpm] = max(val, 0)
    end
  else
    dropHalf = floor(targetMaxRPM + dropRange * 0.5)
    dropFull = floor(targetMaxRPM + dropRange)
    dropZero = floor(targetMaxRPM + dropRange * 2)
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
  end

  return newCurve, dropZero
end

-- Build real tuned turbocharger jbeam table with Race Fuel boost headroom & Exhaust Valve spool flow
local function applyTurbochargerTune(device, baseline, cfg, fuelProfile, valveCfg)
  if not baseline.hasTurbo or not baseline.turbo or not device.turbocharger or not device.turbocharger.init then
    return
  end

  local tBase = baseline.turbo
  local fuelBoostBonus = (fuelProfile and fuelProfile.boostBonusPSI) or 0
  local valveFlowMult = exhaustValve.getFlowMultiplier(valveCfg)
  local effectiveFuelBonus = (cfg.stageId == "stock") and (fuelBoostBonus * 0.45) or fuelBoostBonus

  if cfg.stageId == "stock" and abs(effectiveFuelBonus) < 0.05 and abs(valveFlowMult - 1.0) < 0.002 then
    local restored = safeDeepCopy(tBase.baseJbeam)
    device.turbocharger.init(device, restored)
    if device.turbocharger.setWastegateOffset then
      device.turbocharger.setWastegateOffset(0)
    end
    return
  end

  local tuned = safeDeepCopy(tBase.baseJbeam)
  local baseTarget = (cfg.stageId == "stock") and tBase.stockTargetPSI or (cfg.turboTargetPSI or tBase.stockTargetPSI)
  local targetPSI = max(baseTarget + effectiveFuelBonus, 1.5)
  local stockPSI = max(tBase.stockTargetPSI, 1.0)
  local boostRatio = targetPSI / stockPSI
  local spoolGain = clampVal(((cfg.stageId == "stock") and 100 or (cfg.turboSpoolGainPct or 100)) * 0.01, 0.75, 1.75)

  local maxGear = clampVal(baseline.maxGearIndex or 6, 1, 18)
  local wgStartTable = {}
  local wgLimitTable = {}
  local wgWindow = clampVal(max(tBase.stockWastegateLimitPSI - tBase.stockWastegateStartPSI, 0.8), 0.5, 2.5)
  local highestTarget = 0

  for g = 1, maxGear do
    local gearPct = 100
    if cfg.stageId ~= "stock" and cfg.gearBoostEnabled and type(cfg.gearBoostPct) == "table" then
      gearPct = clampVal(tonumber(cfg.gearBoostPct[g]) or 100, 35, 115)
    end
    local gearTarget = max(targetPSI * (gearPct * 0.01), 1.5)
    wgStartTable[g] = max(gearTarget - wgWindow * 0.5, 1.0)
    wgLimitTable[g] = gearTarget + wgWindow * 0.5
    if gearTarget > highestTarget then
      highestTarget = gearTarget
    end
  end
  wgStartTable[maxGear + 1] = max(highestTarget - wgWindow * 0.5, 1.0)
  wgLimitTable[maxGear + 1] = highestTarget + wgWindow * 0.5
  tuned.wastegateStart = wgStartTable
  tuned.wastegateLimit = wgLimitTable

  local neededMapPSI = highestTarget * 1.16
  if neededMapPSI > tBase.maxMapPSI and type(tuned.pressurePSI) == "table" then
    local mapScale = clampVal(neededMapPSI / max(tBase.maxMapPSI, 1), 1.0, 2.25)
    for i = 1, #tuned.pressurePSI do
      local pt = tuned.pressurePSI[i]
      if type(pt) == "table" and type(pt[2]) == "number" and pt[2] > 0 then
        pt[2] = pt[2] * mapScale
      end
    end
  end

  local exhaustBoostCompensation = boostRatio > 1.0 and (1.0 + (boostRatio - 1.0) * 0.45) or 1.0
  local valveSpoolFactor = 1.0 + (valveFlowMult - 1.0) * 1.8 -- open straight-pipe frees turbine spool slightly
  local spoolPowerScale = clampVal(exhaustBoostCompensation * (0.75 + 0.25 * spoolGain) * valveSpoolFactor, 0.72, 2.35)
  tuned.maxExhaustPower = (tBase.maxExhaustPower or 100) * spoolPowerScale

  local inertiaScale = clampVal(1.0 / (0.65 + 0.35 * spoolGain), 0.58, 1.35)
  tuned.inertia = max((tBase.inertia or 0.25) * inertiaScale, 0.03)
  tuned.pressureRatePSI = max((tBase.pressureRatePSI or 30) * clampVal(spoolGain, 0.8, 1.8), 15)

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

  device.turbocharger.init(device, tuned)
  if device.turbocharger.setWastegateOffset then
    device.turbocharger.setWastegateOffset(0)
  end
end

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

  local targetMaxRPM = cfg.revLimiterRPM or baseline.maxRPM
  local requiredBlowerRPM = math.ceil(targetMaxRPM * tuned.gearRatio * 1.08)
  tuned.maxRPM = max(scBase.maxBlowerRPM * max(pulleyMult, 1.0), requiredBlowerRPM)

  if pulleyMult > 1.0 then
    tuned.crankLossPer1kRPM = scBase.crankLossPer1kRPM * (1.0 + (pulleyMult - 1.0) * 0.25)
  end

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

-- Configure real combustionEngine rev limiter + install Advanced Rev Limiter sound/cut profile
local function applyRevLimiter(device, baseline, cfg, revCfg, revState)
  local targetRPM = floor(cfg.revLimiterRPM or baseline.maxRPM)
  local targetAV = targetRPM * RPM_TO_AV

  device.maxRPM = targetRPM
  device.maxAV = targetAV
  device.revLimiterRPM = targetRPM
  device.revLimiterAV = targetAV
  device.hasRevLimiter = true

  if cfg.stageId == "stock" then
    device.maxPhysicalAV = baseline.maxPhysicalRPM * RPM_TO_AV
  else
    local minPhysicalRPM = targetRPM + (baseline.isDiesel and 250 or 450)
    device.maxPhysicalAV = max(baseline.maxPhysicalRPM, minPhysicalRPM) * RPM_TO_AV
  end

  if revCfg and revState then
    advancedRevLimiter.install(device, baseline, revCfg, revState)
  elseif cfg.stageId == "stock" and baseline.originalApplyRevLimiter then
    device.hasRevLimiter = baseline.hasRevLimiter
    device.revLimiterType = baseline.revLimiterType
    device.applyRevLimiter = baseline.originalApplyRevLimiter
  end

  if device.resetTempRevLimiter then
    device:resetTempRevLimiter()
  end

  if powertrain and type(powertrain.engineData) == "table" then
    for _, ed in ipairs(powertrain.engineData) do
      if type(ed) == "table" then
        ed.maxRPM = targetRPM
        ed.maxSoundRPM = targetRPM
      end
    end
  end
end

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
    if type(fn) ~= "function" then return end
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

-- Apply realistic fuel consumption map (invBurnEfficiencyTable) including Race Fuel volumetric density!
local function applyFuelMap(device, baseline, cfg, fuelProfile)
  if type(device.invBurnEfficiencyTable) ~= "table" then
    return
  end
  local fuelBurnMult = (fuelProfile and fuelProfile.burnRateMult) or 1.0
  local enrichFrac = (cfg.stageId == "stock") and 0 or ((cfg.fuelEnrichmentPct or 0) * 0.01)
  local stageId = cfg.stageId

  for loadIdx, baseInvEff in pairs(baseline.baseInvBurnEfficiencyTable) do
    if type(loadIdx) == "number" and type(baseInvEff) == "number" then
      local mult = 1.0
      if stageId == "stage1" then
        if loadIdx >= 15 and loadIdx <= 55 then
          mult = 0.96
        elseif loadIdx > 65 then
          local w = (loadIdx - 65) / 35
          mult = 1.0 + w * max(enrichFrac, 0.06)
        end
      elseif stageId ~= "stock" then
        local lowLoadFactor = enrichFrac > 0 and (enrichFrac * 0.25) or (enrichFrac * 0.70)
        local w = smoothstep(35, 95, loadIdx)
        mult = 1.0 + lowLoadFactor + w * (enrichFrac - lowLoadFactor)
      end
      device.invBurnEfficiencyTable[loadIdx] = baseInvEff * clampVal(mult * fuelBurnMult, 0.78, 2.35)
    end
  end
end

local function computeBaseAfterfireCoefs(baseline, cfg, fuelProfile)
  if baseline.isDiesel then
    return 0, 0
  end
  local flameBoost = (fuelProfile and fuelProfile.flameBoost) or 1.0
  if cfg.stageId == "stock" then
    return baseline.instantAfterFireCoef * flameBoost, baseline.sustainedAfterFireCoef * flameBoost
  end
  local lvl = cfg.afterfireLevel or 0
  if lvl <= 0 then
    return baseline.instantAfterFireCoef * flameBoost, baseline.sustainedAfterFireCoef * flameBoost
  elseif lvl == 1 then
    return max(baseline.instantAfterFireCoef * 1.25, 0.35) * flameBoost, max(baseline.sustainedAfterFireCoef * 1.15, 0.20) * flameBoost
  elseif lvl == 2 then
    return max(baseline.instantAfterFireCoef * 1.65, 0.70) * flameBoost, max(baseline.sustainedAfterFireCoef * 1.50, 0.45) * flameBoost
  else
    return max(baseline.instantAfterFireCoef * 2.20, 1.15) * flameBoost, max(baseline.sustainedAfterFireCoef * 2.00, 0.85) * flameBoost
  end
end

local function applyThrottleAndAfterfire(device, baseline, cfg, fuelProfile)
  local respMult = clampVal((cfg.throttleResponsePct or 100) * 0.01, 0.65, 2.25)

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

  local instAf, sustAf = computeBaseAfterfireCoefs(baseline, cfg, fuelProfile)
  device.instantAfterFireCoef = instAf
  device.sustainedAfterFireCoef = sustAf
end

-- Resolve live clutch device reference (survives vehicle resets cleanly)
local function resolveClutchDevice(entry)
  if powertrain and powertrain.getDevice and entry.name then
    local live = powertrain.getDevice(entry.name)
    if live then return live end
  end
  return entry.device
end

-- Real Indestructible Clutch physics: raises finite lockTorque / converterTorque & recalculates maxClutchAngle
-- via calculateInertia(), and disables clutch thermal burn/slip while keeping full pedal modulation intact!
local function applyClutchProtection(device, baseline, enabled)
  if not baseline or type(baseline.clutches) ~= "table" or #baseline.clutches == 0 then
    return
  end
  local peakTq = max(device.maxTorque or (baseline.stockDyno and baseline.stockDyno.maxTorqueNm) or 500, 500)
  local ultraTorque = clampVal(max(peakTq * 8.0, 30000), 30000, 100000)
  local envTempC = (obj and obj.getEnvTemperature) and (obj:getEnvTemperature() - 273.15) or 20

  for _, entry in ipairs(baseline.clutches) do
    local cDev = resolveClutchDevice(entry)
    if cDev then
      local t = entry.type
      if t == "frictionClutch" or t == "centrifugalClutch" then
        if enabled then
          cDev.lockTorque = max(entry.lockTorque or 0, ultraTorque)
          cDev.clutchThermalsEnabledCoef = 0
          cDev.clutchPermanentlyDamaged = false
          cDev.thermalEfficiency = 1
          cDev.damageLockTorqueCoef = 1
          cDev.wearLockTorqueCoef = 1
          cDev.damageClutchFreePlayCoef = 1
          cDev.wearClutchFreePlayCoef = 1
          cDev.frictionLossPerUpdate = 0
          cDev.clutchTemperature = envTempC
          if damageTracker and damageTracker.setDamage and cDev.name then
            damageTracker.setDamage("powertrain", cDev.name, false)
          end
        else
          if entry.lockTorque ~= nil then
            cDev.lockTorque = entry.lockTorque
          end
          cDev.clutchThermalsEnabledCoef = (entry.clutchThermalsEnabledCoef ~= nil) and entry.clutchThermalsEnabledCoef or 1
        end
        if cDev.calculateInertia then
          cDev:calculateInertia()
        end
      elseif t == "dctGearbox" then
        if enabled then
          cDev.lockTorque = max(entry.lockTorque or 0, ultraTorque)
          cDev.damageLockTorqueCoef = 1
          cDev.wearLockTorqueCoef = 1
        else
          if entry.lockTorque ~= nil then
            cDev.lockTorque = entry.lockTorque
          end
        end
        if cDev.calculateInertia then
          cDev:calculateInertia()
        end
      elseif t == "torqueConverter" then
        if enabled then
          cDev.lockupClutchTorque = max(entry.lockupClutchTorque or 0, ultraTorque)
          cDev.converterTorque = max(entry.converterTorque or 0, ultraTorque)
          cDev.damageLockupClutchTorqueCoef = 1
          cDev.wearLockupClutchTorqueCoef = 1
        else
          if entry.lockupClutchTorque ~= nil then
            cDev.lockupClutchTorque = entry.lockupClutchTorque
          end
          if entry.converterTorque ~= nil then
            cDev.converterTorque = entry.converterTorque
          end
        end
        if cDev.calculateInertia then
          cDev:calculateInertia()
        end
      end
    end
  end
end

-- Master Apply Function: applies full Stage/Custom + Race Fuel + Exhaust Valve + Advanced Rev Limiter + Durability Shields
function M.applyConfiguration(device, baseline, cfg, extras)
  if not device or not baseline or not cfg then
    return false
  end
  extras = extras or {}
  local fuelProfile = extras.fuelProfile or raceFuel.getFuelProfile(nil, baseline)
  local valveCfg = extras.valveCfg or exhaustValve.defaultConfig()
  local revCfg = extras.revCfg
  local revState = extras.revState
  local durabilityCfg = extras.durabilityCfg or {}
  local indestructibleEngine = durabilityCfg.indestructibleEngine == true
  local indestructibleClutch = durabilityCfg.indestructibleClutch == true

  -- 1) Update rev limiter & maxRPM FIRST (turbocharger.init & supercharger.init read device.maxRPM!)
  applyRevLimiter(device, baseline, cfg, revCfg, revState)

  -- 2) Rebuild real engine torque curve with redline extension + Race Fuel + Exhaust Valve flow + Limiter Delete tail
  local newTorqueCurve, maxKey = buildTunedTorqueCurve(baseline, cfg, fuelProfile, valveCfg, revCfg)
  device.torqueCurve = newTorqueCurve
  device.maxAvailableRPM = max(baseline.maxAvailableRPM, maxKey)
  device.idleTorque = device.torqueCurve[floor(device.idleRPM or baseline.idleRPM)] or 0

  -- 3) Apply mechanical torque rating & over-rev protection (or Indestructible Engine shield)
  if indestructibleEngine then
    device.maxTorqueRating = -1
    device.overTorqueDamage = 0
    device.overRevDamage = 0
    device.maxPhysicalAV = max((baseline.maxPhysicalRPM or 8000) * 3.0, (device.maxRPM or 8000) * 2.5, 25000) * RPM_TO_AV
    if damageTracker and damageTracker.setDamage then
      damageTracker.setDamage("engine", "overTorqueDanger", false)
      damageTracker.setDamage("engine", "overRevDanger", false)
    end
  elseif baseline.hasTorqueRating then
    local baseMargin = (cfg.stageId == "stock") and 1.00 or clampVal(cfg.mechanicalMarginScale or 1.05, 0.95, 1.15)
    local fuelBonus = (fuelProfile and fuelProfile.mechMarginBonus) or 0
    device.maxTorqueRating = baseline.maxTorqueRating * clampVal(baseMargin + fuelBonus, 0.90, 1.25)
  else
    device.maxTorqueRating = baseline.maxTorqueRating or -1
  end

  -- 4) Re-initialize real turbocharger & supercharger
  applyTurbochargerTune(device, baseline, cfg, fuelProfile, valveCfg)
  applySuperchargerTune(device, baseline, cfg)

  -- 5) Apply real fuel consumption map (including Race Fuel volumetric flow!)
  applyFuelMap(device, baseline, cfg, fuelProfile)

  -- 6) Apply throttle actuator dynamics & baseline exhaust afterfire
  applyThrottleAndAfterfire(device, baseline, cfg, fuelProfile)

  -- 7) Recompute BeamNG torqueData & throttle map power reference, and update built-in TorqueCurve UI!
  if device.getTorqueData then
    device.torqueData = device:getTorqueData()
    device.maxPower = device.torqueData.maxPower
    device.maxTorque = device.torqueData.maxTorque
    device.maxPowerThrottleMap = (device.torqueData.maxPower or 100) * PS_TO_WATT
  end
  if device.sendTorqueData then
    device:sendTorqueData(device.torqueData)
  end

  -- 8) Apply or restore Indestructible Clutch protection (after device.maxTorque is known!)
  applyClutchProtection(device, baseline, indestructibleClutch)

  -- 9) Sync automatic/DCT shift points cleanly
  syncTransmissionShiftPoints(baseline, device.maxRPM)

  return true
end

-- Runtime per-frame update (runs inside vehicle extension updateGFX, right after controller.updateGFX)
function M.updateRuntimeGFX(device, baseline, cfg, protectionState, wearState, coldState, valveState, fuelProfile, dt, durabilityCfg)
  if not device or not baseline or not cfg then
    return
  end

  -- 0) Continuous Indestructible Engine & Clutch runtime guards
  if durabilityCfg and durabilityCfg.indestructibleEngine then
    device.maxTorqueRating = -1
    device.overTorqueDamage = 0
    device.overRevDamage = 0
    if damageTracker and damageTracker.setDamage then
      damageTracker.setDamage("engine", "overTorqueDanger", false)
      damageTracker.setDamage("engine", "overRevDanger", false)
    end
    local th = device.thermals
    if th then
      th.engineBlockOverheatDamage = 0
      th.oilOverheatDamage = 0
      th.cylinderWallOverheatDamage = 0
      if th.coolantTemperature and th.coolantTemperature > 112 then
        th.coolantTemperature = 112
      end
      if th.oilTemperature and th.oilTemperature > 138 then
        th.oilTemperature = 138
      end
      local safeCyl = max((baseline.cylinderWallTempDamageThreshold or 145) - 8, 120)
      if th.cylinderWallTemperature and th.cylinderWallTemperature > safeCyl then
        th.cylinderWallTemperature = safeCyl
      end
      if baseline.hasTurbo and baseline.turbo and th.exhaustTemperature then
        local turboCap = (baseline.turbo.damageThresholdTemp or 1000) - 30
        local coolAndOil = (th.coolantTemperature or 90) + (th.oilTemperature or 100)
        local maxSafeExh = max(turboCap - coolAndOil, 550)
        if th.exhaustTemperature > maxSafeExh then
          th.exhaustTemperature = maxSafeExh
        end
      end
    end
  end

  if durabilityCfg and durabilityCfg.indestructibleClutch and type(baseline.clutches) == "table" then
    for _, entry in ipairs(baseline.clutches) do
      local cDev = resolveClutchDevice(entry)
      if cDev then
        if entry.type == "frictionClutch" or entry.type == "centrifugalClutch" then
          cDev.clutchThermalsEnabledCoef = 0
          cDev.clutchPermanentlyDamaged = false
          cDev.thermalEfficiency = 1
          cDev.damageLockTorqueCoef = 1
          cDev.wearLockTorqueCoef = 1
          cDev.frictionLossPerUpdate = 0
        elseif entry.type == "dctGearbox" then
          cDev.damageLockTorqueCoef = 1
          cDev.wearLockTorqueCoef = 1
        elseif entry.type == "torqueConverter" then
          cDev.damageLockupClutchTorqueCoef = 1
          cDev.wearLockupClutchTorqueCoef = 1
        end
      end
    end
  end

  -- 1) Keep tachometers synced with tuned redline
  if electrics and electrics.values then
    electrics.values.maxrpm = device.maxRPM
  end

  -- 2) Real Electronic Drive-By-Wire Throttle Pedal Map
  if cfg.stageId ~= "stock" and electrics and electrics.values then
    local respPct = cfg.throttleResponsePct or 100
    if abs(respPct - 100) >= 2 and not electrics.values.isShifting then
      local tName = device.electricsThrottleName or "throttle"
      local rawT = electrics.values[tName]
      if type(rawT) == "number" and rawT > 0.004 and rawT < 0.996 then
        local gamma = clampVal(respPct * 0.01, 0.65, 2.25)
        electrics.values[tName] = clampVal(pow(rawT, 1.0 / gamma), 0, 1)
      end
    end
  end

  -- 3) Compose Wear + Cold Start oil viscosity friction, idle roughness & fuel waste cleanly!
  local wearFric = (wearState and wearState.frictionAddCoef) or 1.0
  local wearDynFric = (wearState and wearState.dynamicFrictionAddCoef) or 1.0
  local wearRough = (wearState and wearState.idleRoughnessCoef) or 1.0
  local wearFuelWaste = (wearState and wearState.wearFuelWasteMult) or 1.0
  local coldFric = (coldState and coldState.coldFrictionMult) or 1.0
  local coldRough = (coldState and coldState.coldRoughnessMult) or 1.0
  local coldFuel = (coldState and coldState.coldFuelMult) or 1.0

  -- Thicker track oil (10W-60) adds authentic cold-start viscous drag when freezing cold
  local coldFactor = (coldState and coldState.coldFactor) or 0
  if coldFactor > 0.05 and wearState and wearState.oilGrade == "10w60" then
    coldFric = coldFric + coldFactor * 0.06
  elseif coldFactor > 0.05 and wearState and wearState.oilGrade == "5w40" then
    coldFric = coldFric + coldFactor * 0.02
  end

  device.wearFrictionCoef = wearFric * coldFric
  device.wearDynamicFrictionCoef = wearDynFric * coldFric
  device.wearIdleAVReadErrorRangeCoef = wearRough * coldRough
  -- combustionEngine.lua:608 resets invBurnEfficiencyCoef = 1 every frame after updateFuelUsage -> safe per-frame cold + fouled-injector trim!
  device.invBurnEfficiencyCoef = coldFuel * wearFuelWaste

  -- Compose wear/bad-fuel misfire + freezing cold stumble without clobbering native BeamNG damage misfires
  local desiredMisfire = max((wearState and wearState.misfireChance) or 0, (coldState and coldState.coldStumbleChance) or 0)
  if desiredMisfire > 0 then
    device.slowIgnitionErrorChance = max(device.slowIgnitionErrorChance or 0, desiredMisfire)
    if coldState then coldState._ecuAppliedMisfire = true end
  elseif coldState and coldState._ecuAppliedMisfire then
    coldState._ecuAppliedMisfire = false
    if not device.isBroken then
      device.slowIgnitionErrorChance = 0
    end
  end

  -- 4) Modulate live overrun afterfire with Exhaust Valve openness (closed valve silences pops; straight-pipe opens them!)
  if not baseline.isDiesel and valveState then
    local instBase, sustBase = computeBaseAfterfireCoefs(baseline, cfg, fuelProfile)
    local afMult = valveState.afterfireMult or 1.0
    device.instantAfterFireCoef = instBase * afMult
    device.sustainedAfterFireCoef = sustBase * afMult
  end

  -- 5) Combine Thermal Protection + Cold Engine Protection + Forced Induction Wear boost loss
  local protBoostDerate = (protectionState and protectionState.boostDerateFrac) or 0
  local coldBoostDerate = (coldState and coldState.coldBoostDerateFrac) or 0
  local fiBoostLoss = (wearState and wearState.fiBoostLossFrac) or 0
  local guardDerate = max(protBoostDerate, coldBoostDerate)
  local boostDerateFrac = clampVal(1.0 - (1.0 - guardDerate) * (1.0 - fiBoostLoss), 0, 1.0)
  local torqueLimitCoef = (protectionState and protectionState.torqueLimitCoef) or 1.0
  local wearPowerCoef = (wearState and wearState.powerCoef) or 1.0
  local knockRetardCoef = (wearState and wearState.knockRetardCoef) or 1.0

  if baseline.hasTurbo and baseline.turbo and device.turbocharger and device.turbocharger.setWastegateOffset then
    local fuelBoostBonus = (fuelProfile and fuelProfile.boostBonusPSI) or 0
    local appliedFuelBonus = (cfg.stageId == "stock") and (fuelBoostBonus * 0.45) or fuelBoostBonus
    local baseTarget = cfg.stageId == "stock" and baseline.turbo.stockTargetPSI or (cfg.turboTargetPSI or baseline.turbo.stockTargetPSI)
    local targetPSI = max(baseTarget + appliedFuelBonus, 1.5)
    local gear = (electrics and electrics.values and electrics.values.gearIndex) or 1
    local gearPct = 100
    if cfg.stageId ~= "stock" and cfg.gearBoostEnabled and type(cfg.gearBoostPct) == "table" then
      gearPct = clampVal(tonumber(cfg.gearBoostPct[gear]) or 100, 35, 115)
    end
    local gearTargetPSI = targetPSI * (gearPct * 0.01)
    local safeFloorPSI = max(baseline.turbo.stockTargetPSI * 0.45, 2.0)
    local boostPullPSI = -max(gearTargetPSI - safeFloorPSI, 0) * boostDerateFrac
    device._ecuDesiredWgOffsetPSI = (boostPullPSI < -0.01) and boostPullPSI or 0
    -- Yield wastegate offset while native Anti-Lag / 2-Step partial-throttle cap is actively limiting boost
    if not device._alsWgOverrideActive then
      if boostPullPSI < -0.01 then
        device.turbocharger.setWastegateOffset(boostPullPSI)
        device._ecuWgPullActive = true
      elseif device._ecuWgPullActive then
        device.turbocharger.setWastegateOffset(0)
        device._ecuWgPullActive = false
      end
    end
  end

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
          capPSI = min(maxAllowedPSI, peakScPSI * (gearPct * 0.01))
        end
      end
      if boostDerateFrac > 0.001 then
        capPSI = min(capPSI, peakScPSI) * (1.0 - 0.65 * boostDerateFrac)
      end
      device.supercharger.setBypassPressure(max(capPSI, 1.0))
    end
  end

  -- 6) Real Torque Limiter (Thermal Limp Mode + Wear Compression Loss + Detonation Knock Retard)
  local combinedCoef = torqueLimitCoef * wearPowerCoef * knockRetardCoef
  if combinedCoef < 0.999 then
    local peakPossibleTorque = max(device.maxTorque or baseline.stockDyno.maxTorqueNm or 200, 50)
    if torqueLimitCoef < 0.999 then
      local refTorque = max(baseline.stockDyno.maxTorqueNm or peakPossibleTorque, 50)
      device.maxTorqueLimit = max(refTorque * torqueLimitCoef * wearPowerCoef * knockRetardCoef, 30)
    else
      device.maxTorqueLimit = max(peakPossibleTorque * wearPowerCoef * knockRetardCoef, 30)
    end
  else
    device.maxTorqueLimit = math.huge
  end

  -- 7) Soft Temp Rev Limiter (Thermal Limp Mode OR Cold Engine Guard — whichever is lower!)
  local limpRPM = protectionState and protectionState.limpRevLimitRPM or nil
  local coldRPM = coldState and coldState.coldRevLimitRPM or nil
  local activeTempRPM = nil
  if limpRPM and coldRPM then
    activeTempRPM = min(limpRPM, coldRPM)
  else
    activeTempRPM = limpRPM or coldRPM
  end

  if activeTempRPM and activeTempRPM < (device.maxRPM or 99999) and device.setTempRevLimiter then
    device:setTempRevLimiter(activeTempRPM * RPM_TO_AV, 200 * RPM_TO_AV)
  elseif device.isTempRevLimiterActive and device.resetTempRevLimiter then
    device:resetTempRevLimiter()
  end
end

return M
