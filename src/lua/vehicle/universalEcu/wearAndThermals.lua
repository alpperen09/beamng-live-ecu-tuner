-- Universal ECU Tuning System - Realistic Wear, Fuel & Thermal Protection
-- Tracks real mechanical/thermal stress, injects realistic extra heat load from
-- high boost or lean AFR into BeamNG's combustionEngineThermals, applies multi-stage
-- thermal protection (pre-derate + limp mode with hysteresis), and translates
-- cumulative engine wear into real BeamNG friction, idle roughness, and compression loss.

local M = {}

local max = math.max
local min = math.min
local abs = math.abs
local floor = math.floor

local AV_TO_RPM = 9.549296596425384

local function clampVal(x, lo, hi)
  if x < lo then return lo end
  if x > hi then return hi end
  return x
end

local function round2(x)
  return floor(x * 100 + 0.5) * 0.01
end

local function round1(x)
  return floor(x * 10 + 0.5) * 0.1
end

-- Create fresh per-engine state
function M.newState(initialWear)
  local wear = clampVal(tonumber(initialWear) or 0, 0, 100)
  return {
    -- Wear tracking (0 = brand new, 100 = severely worn)
    wearPercent = wear,
    sessionWearAdded = 0,
    stressRate = 0, -- instantaneous wear intensity indicator (0..100%)
    powerCoef = 1.0,
    frictionAddCoef = 1.0,
    dynamicFrictionAddCoef = 1.0,
    idleRoughnessCoef = 1.0,
    knockRisk = 0, -- 0..1 instantaneous detonation / mechanical stress risk

    -- Thermal protection state
    protectionStatus = "normal", -- "normal" | "warning" | "limp" | "disabled"
    protectionReason = "",
    boostDerateFrac = 0,         -- 0..1 smooth boost pull
    torqueLimitCoef = 1.0,       -- 1.0 = full, down to ~0.58 in limp
    limpRevLimitRPM = nil,       -- nil or soft RPM ceiling during severe overheat
    limpLatched = false,
    extraHeatWatts = 0,

    -- Live temperature snapshot
    coolantTemp = 80,
    oilTemp = 80,
    exhaustTemp = 80,
    cylWallTemp = 80,
    blockTemp = 80,
    turboTemp = 240,
    coolantLimit = 118,
    oilLimit = 142
  }
end

-- Reset wear back to fresh (engine service / rebuild)
function M.serviceEngine(state, device)
  if not state then return end
  state.wearPercent = 0
  state.sessionWearAdded = 0
  state.stressRate = 0
  state.powerCoef = 1.0
  state.frictionAddCoef = 1.0
  state.dynamicFrictionAddCoef = 1.0
  state.idleRoughnessCoef = 1.0
  state.knockRisk = 0
  state.boostDerateFrac = 0
  state.torqueLimitCoef = 1.0
  state.limpRevLimitRPM = nil
  state.limpLatched = false
  state.protectionStatus = "normal"
  state.protectionReason = ""

  if device then
    device.wearFrictionCoef = 1.0
    device.wearDynamicFrictionCoef = 1.0
    device.wearIdleAVReadErrorRangeCoef = 1.0
    device.maxTorqueLimit = math.huge
    if device.isTempRevLimiterActive and device.resetTempRevLimiter then
      device:resetTempRevLimiter()
    end
  end
end

-- Update thermal model, thermal protection, and realistic wear every GFX tick
function M.updateGFX(state, device, baseline, cfg, dt)
  if not state or not device or not baseline or not cfg or dt <= 0 then
    return
  end

  local dtClamped = min(dt, 0.1)
  local thermals = device.thermals
  local hasThermals = thermals and baseline.thermalsEnabled

  -- 1) Read real temperatures from BeamNG combustionEngineThermals
  local coolantTemp = hasThermals and (thermals.coolantTemperature or thermals.oilTemperature or 80) or 80
  local oilTemp = hasThermals and (thermals.oilTemperature or 80) or 80
  local exhaustTemp = hasThermals and (thermals.exhaustTemperature or 80) or 80
  local cylWallTemp = hasThermals and (thermals.cylinderWallTemperature or 80) or 80
  local blockTemp = hasThermals and (thermals.engineBlockTemperature or 80) or 80
  local turboTemp = exhaustTemp + coolantTemp + oilTemp

  state.coolantTemp = round1(coolantTemp)
  state.oilTemp = round1(oilTemp)
  state.exhaustTemp = round1(exhaustTemp)
  state.cylWallTemp = round1(cylWallTemp)
  state.blockTemp = round1(blockTemp)
  state.turboTemp = round1(turboTemp)

  local rpm = abs((device.outputAV1 or 0) * AV_TO_RPM)
  local engineLoad = clampVal(device.engineLoad or device.instantEngineLoad or 0, 0, 1)
  local engineRunning = not device.isDisabled and not device.isStalled and rpm > max(baseline.idleRPM * 0.45, 250)
  local currentBoostPSI = (electrics and electrics.values and electrics.values.boost) or 0
  local combustionTorque = max(device.combustionTorque or 0, 0)

  -- 2) Realistic Extra Thermal Energy Injection (high boost compression heat + lean AFR heat + aggressive timing)
  -- BeamNG's combustionEngineThermals.lua:789 integrates `device.thermals.additionalCoolantEnergyPerStep` directly!
  local extraHeatWatts = 0
  if engineRunning and cfg.stageId ~= "stock" and hasThermals then
    local stockBoost = max(baseline.stockBoostPSI, 0)
    local overBoostPSI = max(currentBoostPSI - stockBoost, 0)
    local enrichPct = cfg.fuelEnrichmentPct or 0
    -- Lean AFR (< 0%) increases combustion chamber heat; rich AFR (> 0%) provides slight evaporative cooling
    local afrHeatFactor = enrichPct < 0 and (abs(enrichPct) * 0.045) or (-min(enrichPct, 25) * 0.004)
    local stageThermalBias = 0
    if cfg.stageId == "stage2" then
      stageThermalBias = 0.05
    elseif cfg.stageId == "stage3" then
      stageThermalBias = 0.11
    elseif cfg.stageId == "custom" then
      local avgMap = ((cfg.torqueLowPct or 100) + (cfg.torqueMidPct or 100) + (cfg.torqueHighPct or 100)) / 3
      stageThermalBias = max((avgMap - 100) * 0.0045, 0)
    end

    local instantPowerWatts = max(combustionTorque * abs(device.outputAV1 or 0), 0)
    local boostHeatWatts = overBoostPSI * engineLoad * (baseline.isDiesel and 480 or 620)
    local timingAndAfrHeatWatts = instantPowerWatts * max(stageThermalBias + afrHeatFactor, 0)
    extraHeatWatts = max(boostHeatWatts + timingAndAfrHeatWatts, 0)

    if thermals.additionalCoolantEnergyPerStep ~= nil then
      thermals.additionalCoolantEnergyPerStep = (thermals.additionalCoolantEnergyPerStep or 0) + extraHeatWatts * dtClamped
    end
  end
  state.extraHeatWatts = floor(extraHeatWatts + 0.5)

  -- 3) Multi-Stage Active Thermal Protection with Hysteresis
  local mode = cfg.thermalProtectionMode or "balanced"
  local cylLimit = baseline.cylinderWallTempDamageThreshold or 145
  local turboLimit = (baseline.hasTurbo and baseline.turbo and baseline.turbo.damageThresholdTemp) or 1000

  local coolantWarn, coolantLimp
  local oilWarn, oilLimp
  local cylWarn, cylLimp
  local turboWarn, turboLimp

  if mode == "strict" then
    coolantWarn, coolantLimp = 104, 112
    oilWarn, oilLimp = 124, 134
    cylWarn, cylLimp = cylLimit * 0.86, cylLimit * 0.94
    turboWarn, turboLimp = turboLimit * 0.85, turboLimit * 0.93
  else -- balanced
    coolantWarn, coolantLimp = 110, 118
    oilWarn, oilLimp = 132, 143
    cylWarn, cylLimp = cylLimit * 0.91, cylLimit * 0.98
    turboWarn, turboLimp = turboLimit * 0.90, turboLimit * 0.98
  end
  state.coolantLimit = coolantLimp
  state.oilLimit = oilLimp

  local targetDerate = 0
  local targetTorqueCoef = 1.0
  local targetLimpRPM = nil
  local reason = ""

  if mode == "off" or not hasThermals then
    state.protectionStatus = (mode == "off") and "disabled" or "normal"
    state.protectionReason = ""
    state.limpLatched = false
    targetDerate = 0
    targetTorqueCoef = 1.0
    targetLimpRPM = nil
  else
    -- Normalized severity across all monitored sensors (0 = safe, 1 = warning, >=2 = limp)
    local sevCoolant = 0
    if thermals.coolantTemperature then
      sevCoolant = clampVal((coolantTemp - coolantWarn) / max(coolantLimp - coolantWarn, 1), 0, 2)
    end
    local sevOil = clampVal((oilTemp - oilWarn) / max(oilLimp - oilWarn, 1), 0, 2)
    local sevCyl = clampVal((cylWallTemp - cylWarn) / max(cylLimp - cylWarn, 1), 0, 2)
    local sevTurbo = baseline.hasTurbo and clampVal((turboTemp - turboWarn) / max(turboLimp - turboWarn, 1), 0, 2) or 0

    local maxSev = max(sevCoolant, max(sevOil, max(sevCyl, sevTurbo)))
    if maxSev > 0.05 then
      if maxSev == sevCoolant then
        reason = "coolant"
      elseif maxSev == sevOil then
        reason = "oil"
      elseif maxSev == sevTurbo then
        reason = "turbo"
      else
        reason = "cyl_wall"
      end
    end

    -- Hysteresis for Limp Mode latch so engine doesn't oscillate on/off rapidly
    if maxSev >= 1.0 then
      state.limpLatched = true
    elseif state.limpLatched and maxSev <= 0.45 then
      state.limpLatched = false
    end

    if state.limpLatched then
      state.protectionStatus = "limp"
      targetDerate = 1.0
      targetTorqueCoef = 0.58
      targetLimpRPM = max(baseline.idleRPM + 1200, floor(baseline.maxRPM * 0.62))
    elseif maxSev > 0.05 then
      state.protectionStatus = "warning"
      targetDerate = clampVal(maxSev * 0.55, 0, 0.65)
      targetTorqueCoef = 1.0 - clampVal(maxSev * 0.22, 0, 0.25)
      targetLimpRPM = nil
    else
      state.protectionStatus = "normal"
      reason = ""
      targetDerate = 0
      targetTorqueCoef = 1.0
      targetLimpRPM = nil
    end
    state.protectionReason = reason
  end

  -- Smooth transitions so throttle/boost never jerks violently
  local blendRate = min(dtClamped * 3.5, 1.0)
  state.boostDerateFrac = state.boostDerateFrac + (targetDerate - state.boostDerateFrac) * blendRate
  state.torqueLimitCoef = state.torqueLimitCoef + (targetTorqueCoef - state.torqueLimitCoef) * blendRate
  state.limpRevLimitRPM = targetLimpRPM

  -- 4) Realistic Cumulative Engine Wear & Mechanical Stress Model
  local stressRate = 0
  local knockRisk = 0

  if engineRunning then
    local torqueRating = baseline.hasTorqueRating and baseline.maxTorqueRating or (baseline.stockDyno.maxTorqueNm * 1.45)
    local torqueStressRatio = combustionTorque / max(torqueRating, 1)
    local rpmRatio = rpm / max(baseline.maxRPM, 1000)

    -- a) Mechanical torque stress (negligible under 75%, rises smoothly above 85%, steeply past 100%)
    local torqueStress = 0
    if torqueStressRatio > 0.78 then
      local excess = torqueStressRatio - 0.78
      torqueStress = excess * excess * 4.2
      if torqueStressRatio > 1.0 then
        local over = torqueStressRatio - 1.0
        torqueStress = torqueStress + over * over * 16.0
      end
    end

    -- b) High RPM valvetrain/piston-speed stress (above 85% of factory redline)
    local rpmStress = 0
    if rpmRatio > 0.85 then
      local exRpm = rpmRatio - 0.85
      rpmStress = exRpm * exRpm * 3.0 * (0.35 + 0.65 * engineLoad)
    end

    -- c) Over-boost cylinder pressure & knock risk
    local boostStress = 0
    if baseline.hasTurbo or baseline.hasSupercharger then
      local stockBoost = max(baseline.stockBoostPSI, 1)
      local overBoost = max(currentBoostPSI - stockBoost, 0)
      if overBoost > 0 then
        local normOver = overBoost / max(stockBoost, 8)
        -- Lean AFR under high boost spikes detonation / knock stress!
        local leanPenalty = (cfg.fuelEnrichmentPct or 0) < 0 and (1.0 + abs(cfg.fuelEnrichmentPct) * 0.08) or 1.0
        boostStress = normOver * normOver * engineLoad * 0.95 * leanPenalty
        knockRisk = clampVal(normOver * engineLoad * leanPenalty * 0.55 + max((cylWallTemp - cylLimit * 0.85) / 25, 0) * 0.5, 0, 1)
      end
    else
      -- NA lean-knock risk at high load
      if (cfg.fuelEnrichmentPct or 0) < -3 and engineLoad > 0.75 then
        knockRisk = clampVal(abs(cfg.fuelEnrichmentPct) * 0.04 * engineLoad, 0, 0.8)
      end
    end

    -- d) Thermal stress: BOTH cold-engine WOT abuse (oil < 60°C) AND overheating (oil > 125°C or coolant > 108°C)
    local thermalStress = 0
    if hasThermals then
      if oilTemp < 62 and engineLoad > 0.55 and rpmRatio > 0.45 then
        local coldFactor = (62 - oilTemp) / 45
        thermalStress = thermalStress + coldFactor * engineLoad * 0.65
      end
      if oilTemp > 125 then
        local hotOil = (oilTemp - 125) / 20
        thermalStress = thermalStress + hotOil * hotOil * 1.4
      end
      if thermals.coolantTemperature and coolantTemp > 108 then
        local hotCoolant = (coolantTemp - 108) / 14
        thermalStress = thermalStress + hotCoolant * hotCoolant * 1.6
      end
    end

    -- Combine into realistic wear rate (% per second):
    -- Daily Stock/Stage 1 cruising: ~0.0004–0.002%/s (virtually zero over normal driving)
    -- Hard Stage 2 track pushing:   ~0.02–0.06%/s
    -- Aggressive Stage 3 / abusive Custom overboost/overheat: ~0.12–0.45%/s
    local totalStress = torqueStress + rpmStress + boostStress + thermalStress
    local baseWearPerSec = 0.0004 * engineLoad * rpmRatio
    local wearDelta = (baseWearPerSec + totalStress * 0.085) * dtClamped

    -- Cast-iron blocks wear slightly slower under boost than aluminum blocks
    if baseline.engineBlockMaterial == "iron" then
      wearDelta = wearDelta * 0.88
    end

    state.wearPercent = clampVal(state.wearPercent + wearDelta, 0, 100)
    state.sessionWearAdded = state.sessionWearAdded + wearDelta
    stressRate = clampVal(totalStress * 35, 0, 100)
  end

  state.stressRate = round1(stressRate)
  state.knockRisk = round2(knockRisk)

  -- 5) Apply Real Physical Wear Consequences to BeamNG combustionEngine!
  local w = state.wearPercent * 0.01 -- 0.0 .. 1.0
  -- Mechanical friction rises progressively with wear (1.0 -> 1.32 static, 1.0 -> 1.38 dynamic)
  state.frictionAddCoef = 1.0 + w * 0.10 + w * w * 0.22
  state.dynamicFrictionAddCoef = 1.0 + w * 0.12 + w * w * 0.26
  -- Idle becomes rougher as engine wears (1.0 -> 5.5x roughness)
  state.idleRoughnessCoef = 1.0 + w * 1.2 + w * w * 3.3
  -- Compression / blow-by power loss begins subtly above 25% wear (up to -12% at 100% wear)
  if w > 0.25 then
    local excessW = (w - 0.25) / 0.75
    state.powerCoef = 1.0 - excessW * excessW * 0.12
  else
    state.powerCoef = 1.0
  end

  -- Write to BeamNG's native wear coefficients (preserving BeamNG's independent damageFrictionCoef!)
  device.wearFrictionCoef = state.frictionAddCoef
  device.wearDynamicFrictionCoef = state.dynamicFrictionAddCoef
  device.wearIdleAVReadErrorRangeCoef = state.idleRoughnessCoef

  -- Severe wear (>72%) introduces occasional subtle misfire via BeamNG's native slowIgnitionErrorChance
  if w > 0.72 and not device.isBroken then
    local misfireChance = ((w - 0.72) / 0.28) * 0.12
    device.slowIgnitionErrorChance = max(device.slowIgnitionErrorChance or 0, misfireChance)
  end
end

return M
