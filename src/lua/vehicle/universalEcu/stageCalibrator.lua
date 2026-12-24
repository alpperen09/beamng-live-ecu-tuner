-- Universal ECU Tuning System - Physics-Driven Stage Auto-Calibrator
-- Automatically computes tailored Stock / Stage 1 / Stage 2 / Stage 3 / Custom ECU
-- maps for each specific vehicle based on induction type, fuel cycle, factory power,
-- turbo/supercharger map headroom, and real mechanical torque/RPM boundaries.

local M = {}

local floor = math.floor
local max = math.max
local min = math.min

local function clampVal(x, lo, hi)
  if x < lo then return lo end
  if x > hi then return hi end
  return x
end

local function round1(x)
  return floor(x * 10 + 0.5) * 0.1
end

local function round50(x)
  return floor((x + 25) / 50) * 50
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

-- Build default gear boost percentages (100% = full target boost; lower gears scaled for traction on high stages)
local function buildGearBoostTable(maxGearIndex, gear1Pct, gear2Pct, gear3Pct)
  local gears = {}
  local count = clampVal(maxGearIndex or 6, 1, 18)
  for g = 1, count do
    if g == 1 then
      gears[g] = gear1Pct
    elseif g == 2 then
      gears[g] = gear2Pct
    elseif g == 3 then
      gears[g] = gear3Pct
    else
      gears[g] = 100
    end
  end
  return gears
end

-- Compute engine-specific headroom factors (0.5 .. 1.35) so no two engines share a blind flat multiplier
local function computeCalibrationFactors(baseline)
  local stockHP = max(baseline.stockDyno.maxPowerHP or 100, 15)
  local stockTorque = max(baseline.stockDyno.maxTorqueNm or 100, 20)
  local maxRPM = max(baseline.maxRPM or 6000, 1800)

  -- 1) Factory Power Tier Factor:
  -- Lower-output everyday engines have more untapped conservative OEM margin than 900+ HP hypercars or drag mods.
  local powerTierFactor = clampVal(1.14 - 0.00048 * stockHP, 0.52, 1.15)

  -- 2) Mechanical Torque Limit Margin Factor:
  -- Respects real BeamNG maxTorqueRating! Tight factory internals moderate aggressive multipliers.
  local torqueMargin = baseline.stockTorqueMargin or 1.45
  local mechFactor = clampVal((torqueMargin - 0.92) / 0.48, 0.55, 1.25)

  -- 3) Block material thermal durability factor (cast iron blocks handle higher boost/heat margin than thin aluminum)
  local blockFactor = 1.0
  if baseline.engineBlockMaterial == "iron" or baseline.engineBlockMaterial == "cast_iron" then
    blockFactor = 1.06
  elseif baseline.engineBlockMaterial == "magnesium" then
    blockFactor = 0.92
  end

  -- 4) Turbocharger capacity / headroom factor (if turbo exists)
  local turboHeadroomFactor = 1.0
  local turboSafeDeltaS1 = 0
  local turboSafeDeltaS2 = 0
  local turboSafeDeltaS3 = 0
  local turboCustomMaxBoostPSI = 0

  if baseline.hasTurbo and baseline.turbo then
    local t = baseline.turbo
    local stockPSI = max(t.stockTargetPSI, 2.0)
    local mapMaxPSI = max(t.maxMapPSI, stockPSI + 4.0)
    local rawHeadroom = max(mapMaxPSI - stockPSI, 0)
    -- Stress ratio: how hard factory already pushes the turbo (0.3 = lazy OEM turbo, 0.9 = maxed race turbo)
    local factoryStressRatio = clampVal(stockPSI / max(mapMaxPSI, 1), 0.2, 0.98)
    turboHeadroomFactor = clampVal(1.30 - factoryStressRatio * 0.72, 0.45, 1.25)

    -- Compute realistic stage boost deltas (PSI) scaled by BOTH turbo map capacity AND factory power/stress
    local baseScale = powerTierFactor * turboHeadroomFactor * blockFactor
    if baseline.isDiesel then
      -- Diesels run higher absolute PSI with thicker walls & lower RPM
      turboSafeDeltaS1 = clampVal(stockPSI * 0.16 * baseScale, 1.8, max(rawHeadroom * 0.45, 5.5))
      turboSafeDeltaS2 = clampVal(stockPSI * 0.34 * baseScale, 3.8, max(rawHeadroom * 0.80, 11.0))
      turboSafeDeltaS3 = clampVal(stockPSI * 0.52 * baseScale, 6.0, max(rawHeadroom * 1.15, 17.5))
    else
      -- Petrol turbo: e.g., 12 PSI stock on 33 PSI map -> S1 +3.0, S2 +6.2, S3 +10.0 PSI
      -- High-boost 29 PSI stock on 33 PSI map -> S1 +1.8, S2 +3.6, S3 +5.6 PSI
      turboSafeDeltaS1 = clampVal(stockPSI * 0.22 * baseScale, 1.4, max(rawHeadroom * 0.42, 4.5))
      turboSafeDeltaS2 = clampVal(stockPSI * 0.45 * baseScale, 3.0, max(rawHeadroom * 0.78, 9.5))
      turboSafeDeltaS3 = clampVal(stockPSI * 0.70 * baseScale, 4.8, max(rawHeadroom * 1.12, 15.0))
    end

    -- Moderate boost further if factory maxTorqueRating is very tight (remember ~6% torque per PSI * eff!)
    if baseline.hasTorqueRating then
      local eff = clampVal(t.peakEfficiency or 0.7, 0.45, 1.0)
      local psiToTorqueGainPerPSI = 0.06 * eff / (1 + 0.06 * eff * stockPSI)
      -- Keep Stage 1 safely below ~95% of maxTorqueRating
      local maxSafeTotalTorqueFactorS1 = max((baseline.maxTorqueRating * 0.95) / stockTorque, 1.07)
      local maxS1BoostFromMech = max((maxSafeTotalTorqueFactorS1 - 1.02) / max(psiToTorqueGainPerPSI, 0.015), 1.2)
      turboSafeDeltaS1 = min(turboSafeDeltaS1, maxS1BoostFromMech)

      -- Stage 2 targets up to ~105% of stock rating (with ECU knock/fuel control margin)
      local maxSafeTotalTorqueFactorS2 = max((baseline.maxTorqueRating * 1.07) / stockTorque, 1.16)
      local maxS2BoostFromMech = max((maxSafeTotalTorqueFactorS2 - 1.05) / max(psiToTorqueGainPerPSI, 0.015), turboSafeDeltaS1 + 1.2)
      turboSafeDeltaS2 = min(turboSafeDeltaS2, maxS2BoostFromMech)

      -- Stage 3 targets up to ~120% of stock rating (race stress territory!)
      local maxSafeTotalTorqueFactorS3 = max((baseline.maxTorqueRating * 1.22) / stockTorque, 1.26)
      local maxS3BoostFromMech = max((maxSafeTotalTorqueFactorS3 - 1.08) / max(psiToTorqueGainPerPSI, 0.015), turboSafeDeltaS2 + 1.5)
      turboSafeDeltaS3 = min(turboSafeDeltaS3, maxS3BoostFromMech)
    end

    -- Ensure monotonic progression S1 < S2 < S3
    turboSafeDeltaS2 = max(turboSafeDeltaS2, turboSafeDeltaS1 + 1.0)
    turboSafeDeltaS3 = max(turboSafeDeltaS3, turboSafeDeltaS2 + 1.4)

    turboCustomMaxBoostPSI = round1(max(stockPSI + turboSafeDeltaS3 * 1.45, mapMaxPSI * 1.25))
  end

  -- 5) Supercharger headroom (pulley overdrive ratio)
  local scRatioS1, scRatioS2, scRatioS3 = 1.0, 1.0, 1.0
  local scCustomMaxBoostPSI = 0
  if baseline.hasSupercharger and baseline.supercharger then
    local sc = baseline.supercharger
    local scScale = powerTierFactor * mechFactor * blockFactor
    -- Centrifugal blowers tolerate more overdrive than old non-twisted roots
    local typeFactor = sc.scType == "centrifugal" and 1.15 or (sc.scType == "screws" and 1.08 or 0.95)
    scRatioS1 = clampVal(1.0 + 0.11 * scScale * typeFactor, 1.06, 1.18)
    scRatioS2 = clampVal(1.0 + 0.23 * scScale * typeFactor, 1.14, 1.34)
    scRatioS3 = clampVal(1.0 + 0.36 * scScale * typeFactor, 1.22, 1.52)
    scCustomMaxBoostPSI = round1(max(sc.stockMaxBoostPSI * 1.75, sc.stockMaxBoostPSI + 10))
  end

  -- 6) RPM Extension Calibration (respects Diesel cycle & real maxPhysicalRPM)
  local physicalGap = max(baseline.maxPhysicalRPM - maxRPM, 0)
  local rpmAddS1, rpmAddS2, rpmAddS3
  if baseline.isDiesel then
    rpmAddS1 = round50(clampVal(min(maxRPM * 0.025, max(100, physicalGap * 0.35)), 50, 150))
    rpmAddS2 = round50(clampVal(min(maxRPM * 0.050, max(200, physicalGap * 0.60)), 100, 300))
    rpmAddS3 = round50(clampVal(min(maxRPM * 0.080, max(300, physicalGap * 0.85)), 150, 450))
  else
    local highRevPenalty = maxRPM > 8200 and 0.65 or (maxRPM < 5000 and 0.80 or 1.0)
    rpmAddS1 = round50(clampVal(min(maxRPM * 0.032, max(150, physicalGap * 0.35)) * highRevPenalty, 100, 300))
    rpmAddS2 = round50(clampVal(min(maxRPM * 0.068, max(300, physicalGap * 0.68)) * highRevPenalty, 200, 650))
    rpmAddS3 = round50(clampVal(min(maxRPM * 0.110, max(500, physicalGap * 0.92)) * highRevPenalty, 350, 1000))
  end

  return {
    powerTierFactor = round1(powerTierFactor * 100) * 0.01,
    mechFactor = round1(mechFactor * 100) * 0.01,
    blockFactor = blockFactor,
    turboHeadroomFactor = round1(turboHeadroomFactor * 100) * 0.01,
    turboSafeDeltaS1 = round1(turboSafeDeltaS1),
    turboSafeDeltaS2 = round1(turboSafeDeltaS2),
    turboSafeDeltaS3 = round1(turboSafeDeltaS3),
    turboCustomMaxBoostPSI = turboCustomMaxBoostPSI,
    scRatioS1 = round1(scRatioS1 * 100) * 0.01,
    scRatioS2 = round1(scRatioS2 * 100) * 0.01,
    scRatioS3 = round1(scRatioS3 * 100) * 0.01,
    scCustomMaxBoostPSI = scCustomMaxBoostPSI,
    rpmAddS1 = rpmAddS1,
    rpmAddS2 = rpmAddS2,
    rpmAddS3 = rpmAddS3
  }
end

-- Build all 4 calibrated presets (stock, stage1, stage2, stage3) + custom bounds for this exact engine
function M.buildCalibrationSuite(baseline)
  local f = computeCalibrationFactors(baseline)
  local maxRPM = baseline.maxRPM
  local stockBoost = baseline.stockBoostPSI or 0
  local stockTurboPSI = (baseline.hasTurbo and baseline.turbo) and baseline.turbo.stockTargetPSI or 0
  local stockScPSI = (baseline.hasSupercharger and baseline.supercharger) and baseline.supercharger.stockMaxBoostPSI or 0
  local maxGear = baseline.maxGearIndex or 6
  local hasBoost = baseline.hasTurbo or baseline.hasSupercharger

  -- Base torque map shaping (multiplicative over NA base curve; forced induction adds ON TOP of this!)
  -- This ensures NA engines get realistic ignition/VVT/VE gains, while Turbo/SC engines get
  -- realistic combined boost + ignition/fueling gains rather than double-compounding wildly.
  local s1Low, s1Mid, s1High
  local s2Low, s2Mid, s2High
  local s3Low, s3Mid, s3High

  local scale = f.powerTierFactor * clampVal(f.mechFactor, 0.72, 1.15)

  if baseline.inductionType == "na_petrol" then
    -- Naturally Aspirated Petrol: realistic ECU timing, VVT/cam phasing, volumetric efficiency
    -- Note: rev limiter extension also adds top-end HP (P = T * RPM), so torque gains stay realistic (~5-7% / ~10-14% / ~16-22% HP)
    s1Low  = round1(100 + 3.0 * scale)
    s1Mid  = round1(100 + 4.2 * scale)
    s1High = round1(100 + 4.8 * scale)

    s2Low  = round1(100 + 5.0 * scale)
    s2Mid  = round1(100 + 7.5 * scale)
    s2High = round1(100 + 9.2 * scale)

    s3Low  = round1(100 + 7.0 * scale)
    s3Mid  = round1(100 + 11.0 * scale)
    s3High = round1(100 + 14.2 * scale)
  elseif baseline.inductionType == "diesel_na" then
    -- NA Diesel: injection pump fueling & advance -> low/mid torque emphasis
    s1Low  = round1(100 + 7.0 * scale)
    s1Mid  = round1(100 + 6.5 * scale)
    s1High = round1(100 + 4.5 * scale)

    s2Low  = round1(100 + 12.5 * scale)
    s2Mid  = round1(100 + 11.5 * scale)
    s2High = round1(100 + 8.5 * scale)

    s3Low  = round1(100 + 17.5 * scale)
    s3Mid  = round1(100 + 16.0 * scale)
    s3High = round1(100 + 12.5 * scale)
  elseif baseline.inductionType == "diesel_turbo" then
    -- Turbo Diesel: injection quantity + timing + boost
    s1Low  = round1(100 + 5.5 * scale)
    s1Mid  = round1(100 + 4.5 * scale)
    s1High = round1(100 + 3.0 * scale)

    s2Low  = round1(100 + 9.5 * scale)
    s2Mid  = round1(100 + 8.5 * scale)
    s2High = round1(100 + 6.5 * scale)

    s3Low  = round1(100 + 13.5 * scale)
    s3Mid  = round1(100 + 12.5 * scale)
    s3High = round1(100 + 10.5 * scale)
  elseif baseline.inductionType == "turbo_petrol" then
    -- Turbo Petrol: boost carries most of the power increase; ignition/fuel map polishes delivery
    s1Low  = round1(100 + 3.5 * scale)
    s1Mid  = round1(100 + 4.0 * scale)
    s1High = round1(100 + 4.5 * scale)

    s2Low  = round1(100 + 6.0 * scale)
    s2Mid  = round1(100 + 7.5 * scale)
    s2High = round1(100 + 9.0 * scale)

    s3Low  = round1(100 + 7.5 * scale)
    s3Mid  = round1(100 + 10.5 * scale)
    s3High = round1(100 + 14.0 * scale)
  elseif baseline.inductionType == "supercharged" then
    -- Supercharged: pulley overdrive carries boost; ignition/fuel trims shape top-end
    s1Low  = round1(100 + 3.0 * scale)
    s1Mid  = round1(100 + 4.0 * scale)
    s1High = round1(100 + 5.0 * scale)

    s2Low  = round1(100 + 5.5 * scale)
    s2Mid  = round1(100 + 7.0 * scale)
    s2High = round1(100 + 9.0 * scale)

    s3Low  = round1(100 + 7.5 * scale)
    s3Mid  = round1(100 + 10.0 * scale)
    s3High = round1(100 + 13.5 * scale)
  else
    -- Twincharged: coordinated modest base curve + dual forced induction
    s1Low  = round1(100 + 2.5 * scale)
    s1Mid  = round1(100 + 3.5 * scale)
    s1High = round1(100 + 4.0 * scale)

    s2Low  = round1(100 + 4.5 * scale)
    s2Mid  = round1(100 + 6.5 * scale)
    s2High = round1(100 + 7.5 * scale)

    s3Low  = round1(100 + 6.5 * scale)
    s3Mid  = round1(100 + 9.0 * scale)
    s3High = round1(100 + 11.5 * scale)
  end

  local stockGears = buildGearBoostTable(maxGear, 100, 100, 100)
  -- Per-gear boost traction control: Stage 2 & 3 progressively ramp boost across lower gears
  local s1Gears = buildGearBoostTable(maxGear, 92, 97, 100)
  local s2Gears = buildGearBoostTable(maxGear, 82, 92, 98)
  local s3Gears = buildGearBoostTable(maxGear, 72, 86, 95)

  local stockConfig = {
    stageId = "stock",
    label = "Stock",
    torqueLowPct = 100,
    torqueMidPct = 100,
    torqueHighPct = 100,
    globalTorquePct = 100,
    turboTargetPSI = round1(stockTurboPSI),
    turboSpoolGainPct = 100,
    scPulleyRatioPct = 100,
    scBypassPSI = round1(max(stockScPSI * 1.15, 30)),
    revLimiterRPM = maxRPM,
    revLimiterType = baseline.revLimiterType or "rpmDrop",
    throttleResponsePct = 100, -- 100 = linear factory
    gearBoostEnabled = false,
    gearBoostPct = stockGears,
    fuelEnrichmentPct = 0, -- 0 = stock AFR
    afterfireLevel = 0,    -- 0 = stock
    thermalProtectionMode = "balanced",
    mechanicalMarginScale = 1.00,
    stressTier = "factory"
  }

  local stage1Config = {
    stageId = "stage1",
    label = "Stage 1",
    torqueLowPct = s1Low,
    torqueMidPct = s1Mid,
    torqueHighPct = s1High,
    globalTorquePct = 100,
    turboTargetPSI = baseline.hasTurbo and round1(stockTurboPSI + f.turboSafeDeltaS1) or 0,
    turboSpoolGainPct = 112,
    scPulleyRatioPct = baseline.hasSupercharger and round1(f.scRatioS1 * 100) or 100,
    scBypassPSI = baseline.hasSupercharger and round1(stockScPSI * f.scRatioS1 * 1.15) or 30,
    revLimiterRPM = maxRPM + f.rpmAddS1,
    revLimiterType = baseline.revLimiterType or "rpmDrop",
    throttleResponsePct = 122,
    gearBoostEnabled = hasBoost,
    gearBoostPct = s1Gears,
    fuelEnrichmentPct = 6,
    afterfireLevel = baseline.isDiesel and 0 or 1,
    thermalProtectionMode = "balanced",
    mechanicalMarginScale = 1.02,
    stressTier = "daily"
  }

  local stage2Config = {
    stageId = "stage2",
    label = "Stage 2",
    torqueLowPct = s2Low,
    torqueMidPct = s2Mid,
    torqueHighPct = s2High,
    globalTorquePct = 100,
    turboTargetPSI = baseline.hasTurbo and round1(stockTurboPSI + f.turboSafeDeltaS2) or 0,
    turboSpoolGainPct = 128,
    scPulleyRatioPct = baseline.hasSupercharger and round1(f.scRatioS2 * 100) or 100,
    scBypassPSI = baseline.hasSupercharger and round1(stockScPSI * f.scRatioS2 * 1.15) or 30,
    revLimiterRPM = maxRPM + f.rpmAddS2,
    revLimiterType = baseline.isDiesel and (baseline.revLimiterType or "soft") or "rpmDrop",
    throttleResponsePct = 148,
    gearBoostEnabled = hasBoost,
    gearBoostPct = s2Gears,
    fuelEnrichmentPct = 14,
    afterfireLevel = baseline.isDiesel and 0 or 2,
    thermalProtectionMode = "balanced",
    mechanicalMarginScale = 1.07,
    stressTier = "sport"
  }

  local stage3Config = {
    stageId = "stage3",
    label = "Stage 3",
    torqueLowPct = s3Low,
    torqueMidPct = s3Mid,
    torqueHighPct = s3High,
    globalTorquePct = 100,
    turboTargetPSI = baseline.hasTurbo and round1(stockTurboPSI + f.turboSafeDeltaS3) or 0,
    turboSpoolGainPct = 145,
    scPulleyRatioPct = baseline.hasSupercharger and round1(f.scRatioS3 * 100) or 100,
    scBypassPSI = baseline.hasSupercharger and round1(stockScPSI * f.scRatioS3 * 1.15) or 30,
    revLimiterRPM = maxRPM + f.rpmAddS3,
    revLimiterType = baseline.isDiesel and "rpmDrop" or "timeBased",
    throttleResponsePct = 178,
    gearBoostEnabled = hasBoost,
    gearBoostPct = s3Gears,
    fuelEnrichmentPct = 24,
    afterfireLevel = baseline.isDiesel and 0 or 3,
    thermalProtectionMode = "balanced",
    mechanicalMarginScale = 1.14,
    stressTier = "race"
  }

  -- Custom bounds dynamically tailored to THIS specific engine
  local customMaxRPM = maxRPM + (baseline.isDiesel and max(f.rpmAddS3 + 250, 600) or max(f.rpmAddS3 + 500, 1400))
  local customMinRPM = max(baseline.idleRPM + 800, floor(maxRPM * 0.65))
  local customMinBoost = baseline.hasTurbo and round1(max(stockTurboPSI * 0.4, 2.0)) or 0
  local customMaxBoost = baseline.hasTurbo and f.turboCustomMaxBoostPSI or (baseline.hasSupercharger and f.scCustomMaxBoostPSI or 0)
  local customTorqueMaxPct = baseline.hasTurbo and 135 or (baseline.hasSupercharger and 135 or 140)

  local limits = {
    minTorqueBandPct = 75,
    maxTorqueBandPct = customTorqueMaxPct,
    minGlobalTorquePct = 70,
    maxGlobalTorquePct = 130,
    minBoostPSI = customMinBoost,
    maxBoostPSI = customMaxBoost,
    minSpoolPct = 80,
    maxSpoolPct = 165,
    minScPulleyPct = 80,
    maxScPulleyPct = 165,
    minRevLimiterRPM = round50(customMinRPM),
    maxRevLimiterRPM = round50(customMaxRPM),
    minThrottleRespPct = 65,
    maxThrottleRespPct = 220,
    minFuelEnrichPct = -12,
    maxFuelEnrichPct = 40
  }

  return {
    factors = f,
    limits = limits,
    presets = {
      stock = stockConfig,
      stage1 = stage1Config,
      stage2 = stage2Config,
      stage3 = stage3Config
    }
  }
end

-- Sanitize a user-supplied custom config against this engine's limits
function M.sanitizeConfig(rawCfg, calibrationSuite, baseline)
  local base = safeDeepCopy(calibrationSuite.presets.stage1)
  if type(rawCfg) ~= "table" then
    return safeDeepCopy(calibrationSuite.presets.stock)
  end

  local stageId = rawCfg.stageId
  if stageId == "stock" or stageId == "stage1" or stageId == "stage2" or stageId == "stage3" then
    local preset = safeDeepCopy(calibrationSuite.presets[stageId])
    -- Preserve thermal protection mode & gear boost user overrides if explicitly sent
    if rawCfg.thermalProtectionMode == "strict" or rawCfg.thermalProtectionMode == "balanced" or rawCfg.thermalProtectionMode == "off" then
      preset.thermalProtectionMode = rawCfg.thermalProtectionMode
    end
    if type(rawCfg.gearBoostEnabled) == "boolean" and stageId ~= "stock" then
      preset.gearBoostEnabled = rawCfg.gearBoostEnabled
    end
    if type(rawCfg.gearBoostPct) == "table" and stageId ~= "stock" then
      for g = 1, (baseline.maxGearIndex or 6) do
        local v = tonumber(rawCfg.gearBoostPct[g]) or tonumber(rawCfg.gearBoostPct[tostring(g)])
        if v then
          preset.gearBoostPct[g] = clampVal(floor(v + 0.5), 35, 115)
        end
      end
    end
    return preset
  end

  -- Custom map sanitization
  local lim = calibrationSuite.limits
  local cfg = safeDeepCopy(base)
  cfg.stageId = "custom"
  cfg.label = "Custom"
  cfg.stressTier = "custom"
  cfg.torqueLowPct = round1(clampVal(tonumber(rawCfg.torqueLowPct) or 100, lim.minTorqueBandPct, lim.maxTorqueBandPct))
  cfg.torqueMidPct = round1(clampVal(tonumber(rawCfg.torqueMidPct) or 100, lim.minTorqueBandPct, lim.maxTorqueBandPct))
  cfg.torqueHighPct = round1(clampVal(tonumber(rawCfg.torqueHighPct) or 100, lim.minTorqueBandPct, lim.maxTorqueBandPct))
  cfg.globalTorquePct = round1(clampVal(tonumber(rawCfg.globalTorquePct) or 100, lim.minGlobalTorquePct, lim.maxGlobalTorquePct))

  if baseline.hasTurbo then
    cfg.turboTargetPSI = round1(clampVal(tonumber(rawCfg.turboTargetPSI) or baseline.turbo.stockTargetPSI, lim.minBoostPSI, lim.maxBoostPSI))
    cfg.turboSpoolGainPct = floor(clampVal(tonumber(rawCfg.turboSpoolGainPct) or 100, lim.minSpoolPct, lim.maxSpoolPct) + 0.5)
  else
    cfg.turboTargetPSI = 0
    cfg.turboSpoolGainPct = 100
  end

  if baseline.hasSupercharger then
    cfg.scPulleyRatioPct = floor(clampVal(tonumber(rawCfg.scPulleyRatioPct) or 100, lim.minScPulleyPct, lim.maxScPulleyPct) + 0.5)
    local scPeak = baseline.supercharger.stockMaxBoostPSI * (cfg.scPulleyRatioPct * 0.01)
    cfg.scBypassPSI = round1(clampVal(tonumber(rawCfg.scBypassPSI) or (scPeak * 1.15), 2.0, max(lim.maxBoostPSI * 1.2, 45)))
  else
    cfg.scPulleyRatioPct = 100
    cfg.scBypassPSI = 30
  end

  cfg.revLimiterRPM = round50(clampVal(tonumber(rawCfg.revLimiterRPM) or baseline.maxRPM, lim.minRevLimiterRPM, lim.maxRevLimiterRPM))
  local rType = rawCfg.revLimiterType
  if rType == "soft" or rType == "rpmDrop" or rType == "timeBased" then
    cfg.revLimiterType = rType
  else
    cfg.revLimiterType = baseline.revLimiterType or "rpmDrop"
  end

  cfg.throttleResponsePct = floor(clampVal(tonumber(rawCfg.throttleResponsePct) or 100, lim.minThrottleRespPct, lim.maxThrottleRespPct) + 0.5)
  cfg.gearBoostEnabled = rawCfg.gearBoostEnabled == true
  cfg.gearBoostPct = buildGearBoostTable(baseline.maxGearIndex or 6, 100, 100, 100)
  if type(rawCfg.gearBoostPct) == "table" then
    for g = 1, (baseline.maxGearIndex or 6) do
      local v = tonumber(rawCfg.gearBoostPct[g]) or tonumber(rawCfg.gearBoostPct[tostring(g)])
      if v then
        cfg.gearBoostPct[g] = clampVal(floor(v + 0.5), 35, 115)
      end
    end
  end

  cfg.fuelEnrichmentPct = floor(clampVal(tonumber(rawCfg.fuelEnrichmentPct) or 0, lim.minFuelEnrichPct, lim.maxFuelEnrichPct) + 0.5)
  cfg.afterfireLevel = baseline.isDiesel and 0 or clampVal(floor((tonumber(rawCfg.afterfireLevel) or 0) + 0.5), 0, 3)

  if rawCfg.thermalProtectionMode == "strict" or rawCfg.thermalProtectionMode == "balanced" or rawCfg.thermalProtectionMode == "off" then
    cfg.thermalProtectionMode = rawCfg.thermalProtectionMode
  else
    cfg.thermalProtectionMode = "balanced"
  end

  -- Custom map gets realistic ECU knock-control margin proportional to fuel enrichment (max +14%, never infinite!)
  local enrichMargin = clampVal(cfg.fuelEnrichmentPct * 0.003, -0.04, 0.08)
  cfg.mechanicalMarginScale = clampVal(1.06 + enrichMargin, 0.98, 1.14)

  return cfg
end

return M
