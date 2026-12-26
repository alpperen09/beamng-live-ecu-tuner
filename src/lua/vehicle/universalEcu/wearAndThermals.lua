-- Universal ECU Tuning System v1.0 - Real Engine Wear, Oil Burning, Fuel Quality & Thermal Protection
-- Tracks real subsystem wear (piston rings, rod bearings, spark plugs/injectors, turbo/SC seals),
-- real oil level / oil quality / oil burning (emitting BeamNG's native blue oil smoke 36/38),
-- real detonation & bearing knock audio (event:>Vehicle>Failures>failure_engine_knock),
-- poor/contaminated fuel misfires & smoke, multi-stage thermal protection, and targeted repairs.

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

M.WEAR_RATE_MULTS = {
  off = 0.0,
  realistic = 1.0,
  fast = 5.0,
  extreme = 20.0
}

M.OIL_GRADES = {
  ["5w30"] = {
    id = "5w30",
    label = "5W-30 OEM",
    coldDragAdd = 0.00,
    hotProtectMult = 1.15,   -- Thins slightly above 125C (more bearing wear when hot)
    burnMult = 1.15,         -- Thinner oil slips past worn rings slightly faster
    frictionMult = 0.995
  },
  ["5w40"] = {
    id = "5w40",
    label = "5W-40 Sport",
    coldDragAdd = 0.02,
    hotProtectMult = 0.92,
    burnMult = 1.00,
    frictionMult = 1.000
  },
  ["10w60"] = {
    id = "10w60",
    label = "10W-60 Track",
    coldDragAdd = 0.06,      -- Thicker when cold
    hotProtectMult = 0.68,   -- Strong hot-oil film on Stage 2/3 track abuse!
    burnMult = 0.72,         -- Noticeably reduces oil consumption on worn rings!
    frictionMult = 1.012
  }
}

-- Compute weighted overall wearPercent (0..100) from real mechanical subsystems
local function recomputeCompositeWear(state, hasFI)
  local r = clampVal(state.ringWearPct or 0, 0, 100)
  local b = clampVal(state.bearingWearPct or 0, 0, 100)
  local i = clampVal(state.ignitionWearPct or 0, 0, 100)
  local f = clampVal(state.fiWearPct or 0, 0, 100)
  if hasFI then
    state.wearPercent = clampVal(r * 0.34 + b * 0.30 + i * 0.20 + f * 0.16, 0, 100)
  else
    state.wearPercent = clampVal(r * 0.42 + b * 0.34 + i * 0.24, 0, 100)
  end
end

-- Recompute derived physical outputs immediately (also called after repairs/presets)
local function syncPhysicalOutputs(state, device, hasFI, fuelProfile)
  recomputeCompositeWear(state, hasFI)
  local w = state.wearPercent * 0.01
  local r = (state.ringWearPct or 0) * 0.01
  local b = (state.bearingWearPct or 0) * 0.01
  local ig = (state.ignitionWearPct or 0) * 0.01
  local fi = (state.fiWearPct or 0) * 0.01

  local oilLevel = clampVal(state.oilLevelPct or 100, 0, 100)
  local oilQual = clampVal(state.oilQualityPct or 100, 0, 100)
  local grade = M.OIL_GRADES[state.oilGrade] or M.OIL_GRADES["5w40"]

  -- Oil starvation (<35%) & oil degradation (<50%) directly elevate friction
  local oilStarve = oilLevel < 35 and clampVal((35 - oilLevel) / 35, 0, 1) or 0
  local oilDegrade = oilQual < 55 and clampVal((55 - oilQual) / 55, 0, 1) or 0
  state.oilStarvationSeverity = round2(oilStarve)

  -- Mechanical friction (static & dynamic)
  local oilFricAdd = oilStarve * oilStarve * 0.48 + oilDegrade * 0.12
  state.frictionAddCoef = (1.0 + w * 0.10 + b * b * 0.24 + r * 0.06 + oilFricAdd) * grade.frictionMult
  state.dynamicFrictionAddCoef = (1.0 + w * 0.12 + b * b * 0.30 + r * 0.08 + oilFricAdd * 1.15) * grade.frictionMult

  -- Idle roughness (driven by fouled spark plugs/injectors, ring blow-by, and dirty fuel)
  local fuelRoughAdd = (fuelProfile and fuelProfile.idleRoughAdd) or 0
  state.idleRoughnessCoef = 1.0 + ig * 2.2 + ig * ig * 3.0 + r * 0.9 + w * 0.6 + fuelRoughAdd

  -- Compression / blow-by power retention (piston rings + severe bearing drag)
  local ringLoss = r > 0.12 and (((r - 0.12) / 0.88) ^ 1.35 * 0.16) or 0
  local igLoss = ig > 0.30 and (((ig - 0.30) / 0.70) * 0.05) or 0
  state.powerCoef = clampVal(1.0 - ringLoss - igLoss, 0.76, 1.0)

  -- Forced induction seal/bearing wear -> real boost drop (up to -22%)
  state.fiBoostLossFrac = hasFI and clampVal(fi * fi * 0.22 + fi * 0.04, 0, 0.24) or 0.0

  -- Fouled plugs/injectors & worn rings waste fuel (1.0 .. 1.18x)
  state.wearFuelWasteMult = clampVal(1.0 + ig * 0.11 + r * 0.07, 1.0, 1.20)

  -- Misfire chance from worn plugs/injectors + poor/water-contaminated fuel
  local wearMisfire = ig > 0.42 and (((ig - 0.42) / 0.58) ^ 1.4 * 0.11) or 0
  local fuelMisfire = (fuelProfile and fuelProfile.misfireAdd) or 0
  state.misfireChance = (device and device.isBroken) and 0 or clampVal(wearMisfire + fuelMisfire, 0, 0.22)

  -- Oil burning rate estimate (L/1000 km) & visual severity (0..1)
  local ringBurn = r > 0.14 and (((r - 0.14) / 0.86) ^ 1.3 * 1.95) or 0
  local turboSealBurn = (hasFI and fi > 0.20) and (((fi - 0.20) / 0.80) ^ 1.2 * 0.95) or 0
  local degradeBurn = oilDegrade * 0.28
  local oilPresent = oilLevel > 3.0 and 1.0 or 0.0
  local burnL1000 = (ringBurn + turboSealBurn + degradeBurn) * grade.burnMult * oilPresent
  state.oilBurnLPer1000Km = round2(burnL1000)
  state.oilBurnSeverity = round2(clampVal(burnL1000 / 1.45, 0, 1.0))

  -- Active real-world faults list for UI diagnostics
  local faults = {}
  if state.oilBurnSeverity >= 0.18 then faults[#faults + 1] = "oil_burning" end
  if oilLevel < 32 then faults[#faults + 1] = "low_oil" end
  if oilQual < 35 then faults[#faults + 1] = "oil_degraded" end
  if (state.ringWearPct or 0) >= 35 then faults[#faults + 1] = "ring_blowby" end
  if (state.bearingWearPct or 0) >= 45 or oilLevel < 18 then faults[#faults + 1] = "bearing_knock" end
  if (state.ignitionWearPct or 0) >= 42 or fuelMisfire >= 0.04 then faults[#faults + 1] = "misfire_fouled" end
  if (state.knockRisk or 0) >= 0.52 then faults[#faults + 1] = "fuel_knock" end
  if fuelProfile and fuelProfile.qualityId and fuelProfile.qualityId ~= "clean" then faults[#faults + 1] = "bad_fuel" end
  if hasFI and (state.fiWearPct or 0) >= 40 then faults[#faults + 1] = "turbo_wear" end
  state.activeFaults = faults
end

-- Create fresh per-engine state
function M.newState(initialWear)
  local wear = clampVal(tonumber(initialWear) or 0, 0, 100)
  local st = {
    -- Composite & subsystem wear (0 = brand new, 100 = severely worn)
    wearPercent = wear,
    ringWearPct = wear,
    bearingWearPct = wear * 0.85,
    ignitionWearPct = wear * 0.95,
    fiWearPct = wear * 0.80,
    sessionWearAdded = 0,
    stressRate = 0,
    powerCoef = 1.0,
    knockRetardCoef = 1.0,
    fiBoostLossFrac = 0.0,
    wearFuelWasteMult = 1.0,
    frictionAddCoef = 1.0,
    dynamicFrictionAddCoef = 1.0,
    idleRoughnessCoef = 1.0,
    misfireChance = 0,
    knockRisk = 0,

    -- Oil system & oil burning
    oilLevelPct = 100.0,
    oilQualityPct = 100.0,
    oilGrade = "5w40",
    oilBurnLPer1000Km = 0.0,
    oilBurnSeverity = 0.0,
    oilStarvationSeverity = 0.0,

    -- Wear simulation speed
    wearRateMode = "realistic", -- "off" | "realistic" | "fast" | "extreme"

    -- Active diagnostic faults
    activeFaults = {},

    -- Audio/particle emission timers
    _oilSmokeTick = 0,
    _dirtySmokeTick = 0,
    _knockAudioTick = 0,
    _knockAudioCount = 0,

    -- Thermal protection state
    protectionStatus = "normal",
    protectionReason = "",
    boostDerateFrac = 0,
    torqueLimitCoef = 1.0,
    limpRevLimitRPM = nil,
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
  syncPhysicalOutputs(st, nil, false, nil)
  return st
end

function M.setWearConfig(state, rawCfg, device, baseline, fuelProfile)
  if not state or type(rawCfg) ~= "table" then return end
  if type(rawCfg.wearRateMode) == "string" and M.WEAR_RATE_MULTS[rawCfg.wearRateMode] ~= nil then
    state.wearRateMode = rawCfg.wearRateMode
  end
  if type(rawCfg.oilGrade) == "string" and M.OIL_GRADES[rawCfg.oilGrade] then
    state.oilGrade = rawCfg.oilGrade
  end
  local hasFI = baseline and (baseline.hasTurbo or baseline.hasSupercharger)
  syncPhysicalOutputs(state, device, hasFI, fuelProfile)
end

-- Full engine rebuild / overhaul
function M.serviceEngine(state, device, baseline, fuelProfile)
  if not state then return end
  state.wearPercent = 0
  state.ringWearPct = 0
  state.bearingWearPct = 0
  state.ignitionWearPct = 0
  state.fiWearPct = 0
  state.oilLevelPct = 100.0
  state.oilQualityPct = 100.0
  state.oilBurnLPer1000Km = 0.0
  state.oilBurnSeverity = 0.0
  state.oilStarvationSeverity = 0.0
  state.sessionWearAdded = 0
  state.stressRate = 0
  state.powerCoef = 1.0
  state.knockRetardCoef = 1.0
  state.fiBoostLossFrac = 0.0
  state.wearFuelWasteMult = 1.0
  state.frictionAddCoef = 1.0
  state.dynamicFrictionAddCoef = 1.0
  state.idleRoughnessCoef = 1.0
  state.misfireChance = 0
  state.knockRisk = 0
  state.boostDerateFrac = 0
  state.torqueLimitCoef = 1.0
  state.limpRevLimitRPM = nil
  state.limpLatched = false
  state.protectionStatus = "normal"
  state.protectionReason = ""
  state.activeFaults = {}

  local hasFI = baseline and (baseline.hasTurbo or baseline.hasSupercharger)
  syncPhysicalOutputs(state, device, hasFI, fuelProfile)

  if device then
    device.wearFrictionCoef = 1.0
    device.wearDynamicFrictionCoef = 1.0
    device.wearIdleAVReadErrorRangeCoef = 1.0
    device.maxTorqueLimit = math.huge
    if not device.isBroken then
      device.slowIgnitionErrorChance = 0
    end
    if device.isTempRevLimiterActive and device.resetTempRevLimiter then
      device:resetTempRevLimiter()
    end
  end
end

-- Targeted Repair 1: Oil Change & Top-Up
function M.changeOil(state, device, baseline, fuelProfile)
  if not state then return end
  state.oilLevelPct = 100.0
  state.oilQualityPct = 100.0
  local hasFI = baseline and (baseline.hasTurbo or baseline.hasSupercharger)
  syncPhysicalOutputs(state, device, hasFI, fuelProfile)
end

-- Targeted Repair 2: Spark Plugs & Injectors Tune-Up
function M.serviceIgnition(state, device, baseline, fuelProfile)
  if not state then return end
  state.ignitionWearPct = 0.0
  local hasFI = baseline and (baseline.hasTurbo or baseline.hasSupercharger)
  syncPhysicalOutputs(state, device, hasFI, fuelProfile)
end

-- Targeted Repair 3: Piston Rings & Turbo/Valve Seals Overhaul
function M.serviceRingsAndSeals(state, device, baseline, fuelProfile)
  if not state then return end
  state.ringWearPct = 0.0
  state.fiWearPct = 0.0
  local hasFI = baseline and (baseline.hasTurbo or baseline.hasSupercharger)
  syncPhysicalOutputs(state, device, hasFI, fuelProfile)
end

-- Quick real-condition scenarios so users can test real faults (oil burning, knock, misfire) on demand!
function M.applyConditionPreset(state, device, baseline, presetId, fuelProfile)
  if not state then return false end
  if presetId == "fresh" then
    M.serviceEngine(state, device, baseline, fuelProfile)
    return true
  elseif presetId == "high_mileage" then
    state.ringWearPct = 38.0
    state.bearingWearPct = 32.0
    state.ignitionWearPct = 44.0
    state.fiWearPct = 34.0
    state.oilLevelPct = 66.0
    state.oilQualityPct = 42.0
  elseif presetId == "oil_burner" then
    state.ringWearPct = 76.0
    state.bearingWearPct = 42.0
    state.ignitionWearPct = 52.0
    state.fiWearPct = 68.0
    state.oilLevelPct = 44.0
    state.oilQualityPct = 28.0
  elseif presetId == "neglected" then
    state.ringWearPct = 68.0
    state.bearingWearPct = 74.0
    state.ignitionWearPct = 78.0
    state.fiWearPct = 62.0
    state.oilLevelPct = 14.0
    state.oilQualityPct = 12.0
  else
    return false
  end
  local hasFI = baseline and (baseline.hasTurbo or baseline.hasSupercharger)
  syncPhysicalOutputs(state, device, hasFI, fuelProfile)
  return true
end

function M.exportPersistData(state)
  if not state then return {} end
  return {
    wearPercent = round2(state.wearPercent or 0),
    ringWearPct = round2(state.ringWearPct or 0),
    bearingWearPct = round2(state.bearingWearPct or 0),
    ignitionWearPct = round2(state.ignitionWearPct or 0),
    fiWearPct = round2(state.fiWearPct or 0),
    oilLevelPct = round2(state.oilLevelPct or 100),
    oilQualityPct = round2(state.oilQualityPct or 100),
    oilGrade = state.oilGrade or "5w40",
    wearRateMode = state.wearRateMode or "realistic"
  }
end

function M.importPersistData(state, data, baseline, fuelProfile)
  if not state or type(data) ~= "table" then return end
  if type(data.ringWearPct) == "number" then
    state.ringWearPct = clampVal(data.ringWearPct, 0, 100)
    state.bearingWearPct = clampVal(tonumber(data.bearingWearPct) or 0, 0, 100)
    state.ignitionWearPct = clampVal(tonumber(data.ignitionWearPct) or 0, 0, 100)
    state.fiWearPct = clampVal(tonumber(data.fiWearPct) or 0, 0, 100)
  elseif type(data.wearPercent) == "number" then
    local legacy = clampVal(data.wearPercent, 0, 100)
    state.ringWearPct = legacy
    state.bearingWearPct = legacy * 0.85
    state.ignitionWearPct = legacy * 0.95
    state.fiWearPct = legacy * 0.80
  end
  if type(data.oilLevelPct) == "number" then
    state.oilLevelPct = clampVal(data.oilLevelPct, 0, 100)
  end
  if type(data.oilQualityPct) == "number" then
    state.oilQualityPct = clampVal(data.oilQualityPct, 0, 100)
  end
  if type(data.oilGrade) == "string" and M.OIL_GRADES[data.oilGrade] then
    state.oilGrade = data.oilGrade
  end
  if type(data.wearRateMode) == "string" and M.WEAR_RATE_MULTS[data.wearRateMode] ~= nil then
    state.wearRateMode = data.wearRateMode
  end
  local hasFI = baseline and (baseline.hasTurbo or baseline.hasSupercharger)
  syncPhysicalOutputs(state, nil, hasFI, fuelProfile)
end

-- Update thermal model, thermal protection, real wear, oil burning, and knock audio every GFX tick
function M.updateGFX(state, device, baseline, cfg, dt, fuelProfile, durabilityCfg)
  if not state or not device or not baseline or not cfg or dt <= 0 then
    return
  end
  local engineShielded = (durabilityCfg and durabilityCfg.indestructibleEngine == true) or false

  local dtClamped = min(dt, 0.1)
  local thermals = device.thermals
  local hasThermals = thermals and baseline.thermalsEnabled
  local hasFI = baseline.hasTurbo or baseline.hasSupercharger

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
  local grade = M.OIL_GRADES[state.oilGrade] or M.OIL_GRADES["5w40"]

  -- 2) Realistic Extra Thermal Energy Injection (boost heat + lean AFR + fuel cooling + low/degraded oil heat!)
  local extraHeatWatts = 0
  local fuelThermalMult = (fuelProfile and fuelProfile.thermalMult) or 1.0
  local fuelKnockResist = (fuelProfile and fuelProfile.knockResist) or 1.0
  local oilStarve = state.oilLevelPct < 35 and clampVal((35 - state.oilLevelPct) / 35, 0, 1) or 0
  local oilDegrade = state.oilQualityPct < 55 and clampVal((55 - state.oilQualityPct) / 55, 0, 1) or 0

  if engineRunning and hasThermals then
    local stockBoost = max(baseline.stockBoostPSI, 0)
    local overBoostPSI = max(currentBoostPSI - stockBoost, 0)
    local enrichPct = cfg.fuelEnrichmentPct or 0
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
    -- Low oil or degraded oil friction generates real extra thermal heat!
    local oilFrictionHeatWatts = (oilStarve * 4200 + oilDegrade * 1100) * (0.25 + 0.75 * engineLoad)
    local rawHeat = (boostHeatWatts + timingAndAfrHeatWatts) * fuelThermalMult + oilFrictionHeatWatts

    if fuelThermalMult < 0.95 and engineLoad > 0.35 then
      local coolingCredit = instantPowerWatts * (1.0 - fuelThermalMult) * 0.14 * engineLoad
      rawHeat = rawHeat - coolingCredit
    end
    extraHeatWatts = rawHeat

    if thermals.additionalCoolantEnergyPerStep ~= nil and abs(extraHeatWatts) > 1 then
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
  else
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

  if mode == "off" or not hasThermals or engineShielded then
    state.protectionStatus = (mode == "off" and not engineShielded) and "disabled" or "normal"
    state.protectionReason = ""
    state.limpLatched = false
  else
    local sevCoolant = 0
    if thermals.coolantTemperature then
      sevCoolant = clampVal((coolantTemp - coolantWarn) / max(coolantLimp - coolantWarn, 1), 0, 2)
    end
    local sevOil = clampVal((oilTemp - oilWarn) / max(oilLimp - oilWarn, 1), 0, 2)
    local sevCyl = clampVal((cylWallTemp - cylWarn) / max(cylLimp - cylWarn, 1), 0, 2)
    local sevTurbo = baseline.hasTurbo and clampVal((turboTemp - turboWarn) / max(turboLimp - turboWarn, 1), 0, 2) or 0

    local maxSev = max(sevCoolant, max(sevOil, max(sevCyl, sevTurbo)))
    if maxSev > 0.05 then
      if maxSev == sevCoolant then reason = "coolant"
      elseif maxSev == sevOil then reason = "oil"
      elseif maxSev == sevTurbo then reason = "turbo"
      else reason = "cyl_wall" end
    end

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
    end
    state.protectionReason = reason
  end

  local blendRate = min(dtClamped * 3.5, 1.0)
  state.boostDerateFrac = state.boostDerateFrac + (targetDerate - state.boostDerateFrac) * blendRate
  state.torqueLimitCoef = state.torqueLimitCoef + (targetTorqueCoef - state.torqueLimitCoef) * blendRate
  state.limpRevLimitRPM = targetLimpRPM

  -- 4) Real Subsystem Mechanical Wear, Oil Burning, Oil Degradation & Knock Physics
  local stressRate = 0
  local knockRisk = 0
  local rateMult = engineShielded and 0 or (M.WEAR_RATE_MULTS[state.wearRateMode] or 1.0)

  if engineRunning then
    local torqueRating = baseline.hasTorqueRating and baseline.maxTorqueRating or (baseline.stockDyno.maxTorqueNm * 1.45)
    local torqueStressRatio = combustionTorque / max(torqueRating, 1)
    local rpmRatio = rpm / max(baseline.maxRPM, 1000)

    local torqueStress = 0
    if torqueStressRatio > 0.78 then
      local excess = torqueStressRatio - 0.78
      torqueStress = excess * excess * 4.2
      if torqueStressRatio > 1.0 then
        local over = torqueStressRatio - 1.0
        torqueStress = torqueStress + over * over * 16.0
      end
    end

    local rpmStress = 0
    if rpmRatio > 0.85 then
      local exRpm = rpmRatio - 0.85
      rpmStress = exRpm * exRpm * 3.0 * (0.35 + 0.65 * engineLoad)
    end

    local boostStress = 0
    if hasFI then
      local stockBoost = max(baseline.stockBoostPSI, 1)
      local overBoost = max(currentBoostPSI - stockBoost, 0)
      if overBoost > 0 or (fuelKnockResist < 0.95 and engineLoad > 0.62) then
        local normOver = max(overBoost / max(stockBoost, 8), 0)
        local leanPenalty = (cfg.fuelEnrichmentPct or 0) < 0 and (1.0 + abs(cfg.fuelEnrichmentPct) * 0.08) or 1.0
        local octaneFactor = 1.0 / max(fuelKnockResist, 0.40)
        boostStress = normOver * normOver * engineLoad * 0.95 * leanPenalty * clampVal(octaneFactor, 0.55, 1.85)
        local lowOctanePenalty = fuelKnockResist < 0.95 and ((1.0 - fuelKnockResist) * engineLoad * 0.88) or 0
        knockRisk = clampVal((normOver * engineLoad * leanPenalty * 0.55 + lowOctanePenalty) * octaneFactor + max((cylWallTemp - cylLimit * 0.85) / 25, 0) * 0.45, 0, 1)
      end
    else
      if ((cfg.fuelEnrichmentPct or 0) < -3 or fuelKnockResist < 0.88) and engineLoad > 0.65 then
        local leanTerm = max(-(cfg.fuelEnrichmentPct or 0) * 0.04, 0)
        local octTerm = max((1.0 - fuelKnockResist) * 0.82, 0)
        knockRisk = clampVal((leanTerm + octTerm) * engineLoad / max(fuelKnockResist, 0.45), 0, 0.92)
      end
    end

    local thermalStress = 0
    if hasThermals then
      if oilTemp < 62 and engineLoad > 0.55 and rpmRatio > 0.45 then
        local coldFactor = (62 - oilTemp) / 45
        thermalStress = thermalStress + coldFactor * engineLoad * 0.65
      end
      if oilTemp > 125 then
        local hotOil = (oilTemp - 125) / 20
        thermalStress = thermalStress + hotOil * hotOil * 1.4 * grade.hotProtectMult
      end
      if thermals.coolantTemperature and coolantTemp > 108 then
        local hotCoolant = (coolantTemp - 108) / 14
        thermalStress = thermalStress + hotCoolant * hotCoolant * 1.6
      end
    end

    -- Real ECU Knock Timing Retard under severe detonation (pulls torque transiently!)
    local targetKnockRetard = (not engineShielded and knockRisk > 0.52) and clampVal(1.0 - (knockRisk - 0.52) * 0.24, 0.86, 1.0) or 1.0
    state.knockRetardCoef = state.knockRetardCoef + (targetKnockRetard - state.knockRetardCoef) * min(dtClamped * 6.0, 1.0)

    local totalStress = torqueStress + rpmStress + boostStress + thermalStress + knockRisk * 1.15 + oilStarve * 2.8
    stressRate = clampVal(totalStress * 35, 0, 100)

    if rateMult > 0 then
      local blockFactor = baseline.engineBlockMaterial == "iron" and 0.88 or 1.0
      local oilProtectionFactor = 1.0 + oilStarve * 3.5 + oilDegrade * 0.95
      local foulingMult = (fuelProfile and fuelProfile.foulingRateMult) or 1.0
      local oilFoulAdd = state.oilBurnSeverity * 1.35

      local baseStep = 0.0004 * engineLoad * rpmRatio
      local ringDelta = (baseStep + (torqueStress * 0.9 + boostStress * 1.15 + thermalStress * 1.1 + knockRisk * 1.35) * 0.085) * oilProtectionFactor * blockFactor * rateMult * dtClamped
      local bearingDelta = (baseStep + (torqueStress * 1.1 + rpmStress * 1.25 + thermalStress * 0.95 + knockRisk * 1.1 + oilStarve * 3.8) * 0.080) * oilProtectionFactor * grade.hotProtectMult * blockFactor * rateMult * dtClamped
      local ignDelta = (baseStep * 1.4 + (boostStress * 0.5 + knockRisk * 0.95 + engineLoad * 0.06 * (foulingMult - 1.0) + oilFoulAdd * 0.18) * 0.095) * foulingMult * rateMult * dtClamped
      local fiDelta = hasFI and ((baseStep + (boostStress * 1.45 + thermalStress * 0.75 + oilStarve * 2.4) * 0.085) * oilProtectionFactor * rateMult * dtClamped) or 0

      local prevWear = state.wearPercent
      state.ringWearPct = clampVal((state.ringWearPct or 0) + ringDelta, 0, 100)
      state.bearingWearPct = clampVal((state.bearingWearPct or 0) + bearingDelta, 0, 100)
      state.ignitionWearPct = clampVal((state.ignitionWearPct or 0) + ignDelta, 0, 100)
      state.fiWearPct = clampVal((state.fiWearPct or 0) + fiDelta, 0, 100)
      recomputeCompositeWear(state, hasFI)
      state.sessionWearAdded = state.sessionWearAdded + max(state.wearPercent - prevWear, 0)

      -- Real Oil Quality Degradation (heat + blow-by + dirty/rich fuel dilution)
      local oilHeatFactor = oilTemp > 115 and (1.0 + (oilTemp - 115) * 0.08) or 1.0
      local blowByFactor = 1.0 + (state.ringWearPct * 0.025)
      local oilQualDelta = (0.0018 + (totalStress * 0.028)) * oilHeatFactor * blowByFactor * (0.35 + 0.65 * engineLoad) * rateMult * dtClamped
      state.oilQualityPct = clampVal((state.oilQualityPct or 100) - oilQualDelta, 0, 100)

      -- Real Oil Consumption (Oil Level drops proportionally to oilBurnLPer1000Km, RPM & load!)
      local burnActive = max(state.oilBurnLPer1000Km or 0, 0)
      if burnActive > 0.01 and state.oilLevelPct > 0 then
        -- 1.0 L/1000km at highway cruise (~100 km/h) burns ~0.00028 L/s; scaled with RPM/load & wearRateMode
        local oilDropPctPerSec = (burnActive * 0.016) * (0.25 + 0.75 * rpmRatio) * (0.4 + 0.6 * engineLoad) * rateMult
        state.oilLevelPct = clampVal(state.oilLevelPct - oilDropPctPerSec * dtClamped, 0, 100)
      end
    end

    -- 5) REAL BeamNG Visual Exhaust Smoke & Audible Knock Emissions!
    local endNodes = (thermals and thermals.exhaustEndNodes) or {}
    local airspeed = (electrics and electrics.values and electrics.values.airspeed) or 0

    -- a) REAL Blue Oil-Burning Exhaust Smoke (BeamNG native particle IDs 36 / 38 from combustionEngineThermals.lua:1027!)
    if state.oilBurnSeverity >= 0.16 and obj and obj.addParticleByNodesRelative and #endNodes > 0 then
      -- Classic oil burning puffs on high load OR overrun vacuum decel!
      local oilSmokeFactor = state.oilBurnSeverity * (0.35 + 0.65 * max(engineLoad, (rpmRatio > 0.45 and engineLoad < 0.08) and 0.85 or 0))
      state._oilSmokeTick = (state._oilSmokeTick or 0) + dtClamped * (1.2 + oilSmokeFactor * 8.5) * (0.35 + 0.65 * rpmRatio)
      if state._oilSmokeTick >= 1.0 then
        state._oilSmokeTick = 0
        local oilParticleType = airspeed < 10 and 36 or 38
        for _, n in ipairs(endNodes) do
          if not (obj.inWater and obj:inWater(n.finish)) then
            obj:addParticleByNodesRelative(n.finish, n.start, rpm * -0.0004 - 2.0, oilParticleType, 0, 1)
          end
        end
      end
    end

    -- b) REAL Poor/Contaminated/Water-Mixed Fuel Exhaust Smoke (BeamNG particle IDs 40/41 dark soot or 34/39 sputter steam!)
    local fuelSmoke = (fuelProfile and fuelProfile.smokeSeverity) or 0
    if fuelSmoke >= 0.15 and obj and obj.addParticleByNodesRelative and #endNodes > 0 then
      state._dirtySmokeTick = (state._dirtySmokeTick or 0) + dtClamped * (1.0 + fuelSmoke * 6.0) * (0.25 + 0.75 * engineLoad)
      if state._dirtySmokeTick >= 1.0 then
        state._dirtySmokeTick = 0
        local pType
        if fuelProfile and fuelProfile.qualityId == "water_mixed" then
          pType = airspeed < 10 and 34 or 39 -- white steamy sputter puffs!
        else
          pType = airspeed < 10 and 40 or 41 -- dark/grey impure fuel smoke!
        end
        for _, n in ipairs(endNodes) do
          if not (obj.inWater and obj:inWater(n.finish)) then
            obj:addParticleByNodesRelative(n.finish, n.start, rpm * -0.0004 - 2.5, pType, 0, 1)
          end
        end
      end
    end

    -- c) REAL Audible Engine Knock / Ping Audio (BeamNG native event:>Vehicle>Failures>failure_engine_knock!)
    local bearingKnockSev = (state.bearingWearPct > 55) and clampVal((state.bearingWearPct - 55) / 45, 0, 1) or 0
    local starveKnockSev = (state.oilLevelPct < 20) and clampVal((20 - state.oilLevelPct) / 20, 0, 1) or 0
    local detKnockSev = (knockRisk > 0.56) and clampVal((knockRisk - 0.56) / 0.44, 0, 1) or 0
    local knockAudioSev = max(bearingKnockSev, max(starveKnockSev, detKnockSev))
    if knockAudioSev > 0.05 and sounds and sounds.playSoundOnceFollowNode and device.engineNodeID then
      state._knockAudioTick = (state._knockAudioTick or 0) + dtClamped * rpm * 0.0065 * (0.45 + 0.55 * knockAudioSev)
      if state._knockAudioTick >= 1.0 then
        state._knockAudioTick = 0
        local vol = clampVal(0.28 + knockAudioSev * 0.72, 0.25, 1.0)
        sounds.playSoundOnceFollowNode("event:>Vehicle>Failures>failure_engine_knock", device.engineNodeID, vol)
        state._knockAudioCount = (state._knockAudioCount or 0) + 1
      end
    end
  else
    state.knockRetardCoef = 1.0
  end

  state.stressRate = round1(stressRate)
  state.knockRisk = round2(knockRisk)

  -- Sync derived physical wear/oil/fault metrics & write native BeamNG wear coefficients
  syncPhysicalOutputs(state, device, hasFI, fuelProfile)
  device.wearFrictionCoef = state.frictionAddCoef
  device.wearDynamicFrictionCoef = state.dynamicFrictionAddCoef
  device.wearIdleAVReadErrorRangeCoef = state.idleRoughnessCoef
end

return M
