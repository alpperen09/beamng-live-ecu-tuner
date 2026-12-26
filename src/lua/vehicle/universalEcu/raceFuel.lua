-- Universal ECU Tuning System v1.0 - Fuel Octane/Cetane & Fuel Quality Physics
-- Models real physical octane/cetane, fuel quality/contamination (clean, aged, dirty, water-mixed),
-- stoichiometric AFR, volumetric consumption, evaporative charge cooling, knock resistance,
-- injector/plug fouling rate, cold-start volatility, and mechanical timing/boost headroom.

local M = {}

local floor = math.floor
local max = math.max
local min = math.min

M.PETROL_FUELS = {
  pump_87 = {
    id = "pump_87",
    tier = "degraded",
    label = "87 RON Low-Octane",
    rating = "87 RON",
    isDiesel = false,
    stoichAfr = 14.7,
    torqueMultNA = 0.960,
    torqueMultFI = 0.945,
    boostBonusPSI = -2.4,
    burnRateMult = 1.03,
    thermalMult = 1.11,
    knockResist = 0.54,      -- High detonation risk on tuned / boosted engines!
    mechMarginBonus = -0.08,
    coldCrankPenalty = 0.06,
    flameBoost = 0.75,
    sootMult = 1.25
  },
  pump_91 = {
    id = "pump_91",
    tier = "degraded",
    label = "91 RON Pump",
    rating = "91 RON",
    isDiesel = false,
    stoichAfr = 14.7,
    torqueMultNA = 0.980,
    torqueMultFI = 0.970,
    boostBonusPSI = -1.2,
    burnRateMult = 1.00,
    thermalMult = 1.05,
    knockResist = 0.78,
    mechMarginBonus = -0.04,
    coldCrankPenalty = 0.0,
    flameBoost = 0.85,
    sootMult = 1.05
  },
  pump_95 = {
    id = "pump_95",
    tier = "stage",
    label = "95 RON Standard",
    rating = "95 RON",
    isDiesel = false,
    stoichAfr = 14.7,
    torqueMultNA = 1.000,
    torqueMultFI = 1.000,
    boostBonusPSI = 0.0,
    burnRateMult = 1.00,
    thermalMult = 1.00,
    knockResist = 1.00,
    mechMarginBonus = 0.00,
    coldCrankPenalty = 0.0,
    flameBoost = 1.00,
    sootMult = 1.0
  },
  premium_98 = {
    id = "premium_98",
    tier = "stage",
    label = "98/100 RON Premium",
    rating = "99 RON",
    isDiesel = false,
    stoichAfr = 14.6,
    torqueMultNA = 1.022,
    torqueMultFI = 1.032,
    boostBonusPSI = 1.2,
    burnRateMult = 0.99,
    thermalMult = 0.96,
    knockResist = 1.28,
    mechMarginBonus = 0.03,
    coldCrankPenalty = 0.0,
    flameBoost = 1.08,
    sootMult = 0.92
  },
  e85 = {
    id = "e85",
    tier = "stage",
    label = "E85 Flex Ethanol",
    rating = "105 RON",
    isDiesel = false,
    stoichAfr = 9.8,
    torqueMultNA = 1.045,
    torqueMultFI = 1.075,
    boostBonusPSI = 2.8,
    burnRateMult = 1.30,   -- Authentic ~30% higher volumetric consumption due to lower energy density
    thermalMult = 0.78,    -- Strong evaporative charge cooling!
    knockResist = 1.72,
    mechMarginBonus = 0.07,
    coldCrankPenalty = 0.45, -- Authentic E85 harder cold starting in freezing temperatures
    flameBoost = 1.30,
    sootMult = 0.60
  },
  race_110 = {
    id = "race_110",
    tier = "stage",
    label = "110 RON Race Gas",
    rating = "110 RON",
    isDiesel = false,
    stoichAfr = 14.2,
    torqueMultNA = 1.055,
    torqueMultFI = 1.088,
    boostBonusPSI = 3.6,
    burnRateMult = 1.06,
    thermalMult = 0.90,
    knockResist = 1.90,
    mechMarginBonus = 0.09,
    coldCrankPenalty = 0.10,
    flameBoost = 1.35,
    sootMult = 0.88
  },
  c16_meth = {
    id = "c16_meth",
    tier = "stage",
    label = "C16 / Methanol Blend",
    rating = "118 RON",
    isDiesel = false,
    stoichAfr = 8.6,
    torqueMultNA = 1.070,
    torqueMultFI = 1.120,
    boostBonusPSI = 5.0,
    burnRateMult = 1.48,   -- Extreme volumetric fuel flow for race methanol blend
    thermalMult = 0.70,    -- Massive intake & cylinder cooling
    knockResist = 2.25,
    mechMarginBonus = 0.12,
    coldCrankPenalty = 0.65,
    flameBoost = 1.55,
    sootMult = 0.55
  }
}

M.PETROL_ORDER = { "pump_87", "pump_91", "pump_95", "premium_98", "e85", "race_110", "c16_meth" }

M.DIESEL_FUELS = {
  diesel_heating = {
    id = "diesel_heating",
    tier = "degraded",
    label = "Off-Spec / Heating Oil",
    rating = "38 CN",
    isDiesel = true,
    stoichAfr = 14.8,
    torqueMultNA = 0.930,
    torqueMultFI = 0.920,
    boostBonusPSI = -2.2,
    burnRateMult = 1.10,
    thermalMult = 1.12,
    knockResist = 0.48,     -- Heavy combustion clatter & soot!
    mechMarginBonus = -0.09,
    coldCrankPenalty = 0.70,
    flameBoost = 0.0,
    sootMult = 2.40
  },
  diesel_low = {
    id = "diesel_low",
    tier = "degraded",
    label = "Poor Diesel 42 CN",
    rating = "42 CN",
    isDiesel = true,
    stoichAfr = 14.6,
    torqueMultNA = 0.955,
    torqueMultFI = 0.945,
    boostBonusPSI = -1.5,
    burnRateMult = 1.06,
    thermalMult = 1.08,
    knockResist = 0.62,     -- Heavy diesel clatter / ignition delay!
    mechMarginBonus = -0.06,
    coldCrankPenalty = 0.45,
    flameBoost = 0.0,
    sootMult = 1.90
  },
  diesel_std = {
    id = "diesel_std",
    tier = "stage",
    label = "EN590 Std Diesel",
    rating = "51 CN",
    isDiesel = true,
    stoichAfr = 14.5,
    torqueMultNA = 1.000,
    torqueMultFI = 1.000,
    boostBonusPSI = 0.0,
    burnRateMult = 1.00,
    thermalMult = 1.00,
    knockResist = 1.00,
    mechMarginBonus = 0.00,
    coldCrankPenalty = 0.15,
    flameBoost = 0.0,
    sootMult = 1.00
  },
  diesel_premium = {
    id = "diesel_premium",
    tier = "stage",
    label = "Premium Cetane+",
    rating = "58 CN",
    isDiesel = true,
    stoichAfr = 14.5,
    torqueMultNA = 1.028,
    torqueMultFI = 1.035,
    boostBonusPSI = 1.0,
    burnRateMult = 0.97,
    thermalMult = 0.96,
    knockResist = 1.22,
    mechMarginBonus = 0.03,
    coldCrankPenalty = -0.15, -- Higher cetane ignites easier when cold!
    flameBoost = 0.0,
    sootMult = 0.80
  },
  diesel_race = {
    id = "diesel_race",
    tier = "stage",
    label = "Race Diesel 65 CN",
    rating = "65 CN",
    isDiesel = true,
    stoichAfr = 14.4,
    torqueMultNA = 1.055,
    torqueMultFI = 1.075,
    boostBonusPSI = 2.5,
    burnRateMult = 1.08,
    thermalMult = 0.91,
    knockResist = 1.55,
    mechMarginBonus = 0.07,
    coldCrankPenalty = -0.20,
    flameBoost = 0.0,
    sootMult = 1.35
  },
  diesel_water_meth = {
    id = "diesel_water_meth",
    tier = "stage",
    label = "Race Diesel + WMI",
    rating = "65 CN + WMI",
    isDiesel = true,
    stoichAfr = 13.8,
    torqueMultNA = 1.075,
    torqueMultFI = 1.110,
    boostBonusPSI = 4.0,
    burnRateMult = 1.18,
    thermalMult = 0.74, -- Strong water-methanol EGT drop!
    knockResist = 1.90,
    mechMarginBonus = 0.10,
    coldCrankPenalty = 0.0,
    flameBoost = 0.0,
    sootMult = 0.65
  }
}

M.DIESEL_ORDER = { "diesel_heating", "diesel_low", "diesel_std", "diesel_premium", "diesel_race", "diesel_water_meth" }

-- Real-world Fuel Quality / Purity conditions (independent of Octane/Cetane grade!)
M.FUEL_QUALITIES = {
  clean = {
    id = "clean",
    powerMult = 1.000,
    knockMult = 1.00,
    burnPenalty = 1.00,
    thermalAdd = 0.00,
    crankPenalty = 0.00,
    foulingRateMult = 1.0,    -- Baseline spark plug / injector wear
    misfireAdd = 0.00,        -- Zero fuel-induced misfire
    idleRoughAdd = 0.00,
    smokeSeverity = 0.00      -- 0..1 dirty combustion exhaust smoke
  },
  aged = {
    id = "aged",
    powerMult = 0.965,        -- Varnished / stale fuel loses ~3.5% energy & volatility
    knockMult = 0.84,         -- Oxidized fuel loses octane resistance
    burnPenalty = 1.05,
    thermalAdd = 0.03,
    crankPenalty = 0.35,
    foulingRateMult = 1.8,    -- Gum deposits foul injectors/plugs faster
    misfireAdd = 0.015,
    idleRoughAdd = 0.35,
    smokeSeverity = 0.12
  },
  contaminated = {
    id = "contaminated",
    powerMult = 0.930,        -- Sediment & impure fuel starves injectors (-7%)
    knockMult = 0.72,
    burnPenalty = 1.11,
    thermalAdd = 0.06,
    crankPenalty = 0.55,
    foulingRateMult = 3.2,    -- Rapid injector & plug fouling!
    misfireAdd = 0.055,       -- Real fuel-delivery hesitation & stumble!
    idleRoughAdd = 0.90,
    smokeSeverity = 0.48      -- Visible dark/grey dirty exhaust puffs!
  },
  water_mixed = {
    id = "water_mixed",
    powerMult = 0.880,        -- Water slugs in fuel tank cause severe power drop (-12%)
    knockMult = 0.80,
    burnPenalty = 1.16,
    thermalAdd = 0.04,
    crankPenalty = 0.95,      -- Very hard to start!
    foulingRateMult = 4.0,    -- Corrosion + severe injector/ignition wear
    misfireAdd = 0.125,       -- Heavy sputtering / cylinder misfires!
    idleRoughAdd = 1.65,
    smokeSeverity = 0.65      -- Heavy white/grey sputter exhaust!
  }
}

M.QUALITY_ORDER = { "clean", "aged", "contaminated", "water_mixed" }

function M.defaultFuelId(baseline)
  if baseline and baseline.isDiesel then
    return "diesel_std"
  end
  return "pump_95"
end

function M.defaultQualityId()
  return "clean"
end

function M.sanitizeFuelId(fuelId, baseline)
  local isDiesel = baseline and baseline.isDiesel
  local tableRef = isDiesel and M.DIESEL_FUELS or M.PETROL_FUELS
  if type(fuelId) == "string" and tableRef[fuelId] then
    return fuelId
  end
  return M.defaultFuelId(baseline)
end

function M.sanitizeQualityId(qualityId)
  if type(qualityId) == "string" and M.FUEL_QUALITIES[qualityId] then
    return qualityId
  end
  return "clean"
end

function M.getQualityProfile(qualityId)
  return M.FUEL_QUALITIES[M.sanitizeQualityId(qualityId)]
end

function M.isDegradedFuel(fuelId, baseline)
  local id = M.sanitizeFuelId(fuelId, baseline)
  local tableRef = (baseline and baseline.isDiesel) and M.DIESEL_FUELS or M.PETROL_FUELS
  local entry = tableRef[id]
  return entry ~= nil and entry.tier == "degraded"
end

function M.isStageFuel(fuelId, baseline)
  return not M.isDegradedFuel(fuelId, baseline)
end

-- Returns combined effective fuel profile (Octane/Cetane grade + Fuel Purity/Quality)
function M.getFuelProfile(fuelId, baseline, qualityId)
  local id = M.sanitizeFuelId(fuelId, baseline)
  local tableRef = (baseline and baseline.isDiesel) and M.DIESEL_FUELS or M.PETROL_FUELS
  local base = tableRef[id]
  local qId = M.sanitizeQualityId(qualityId)
  local q = M.FUEL_QUALITIES[qId]

  if qId == "clean" then
    return {
      id = base.id,
      tier = base.tier or "stage",
      label = base.label,
      rating = base.rating,
      isDiesel = base.isDiesel,
      qualityId = "clean",
      stoichAfr = base.stoichAfr,
      torqueMultNA = base.torqueMultNA,
      torqueMultFI = base.torqueMultFI,
      boostBonusPSI = base.boostBonusPSI,
      burnRateMult = base.burnRateMult,
      thermalMult = base.thermalMult,
      knockResist = base.knockResist,
      mechMarginBonus = base.mechMarginBonus,
      coldCrankPenalty = base.coldCrankPenalty,
      flameBoost = base.flameBoost,
      sootMult = base.sootMult,
      foulingRateMult = 1.0,
      misfireAdd = 0.0,
      idleRoughAdd = 0.0,
      smokeSeverity = (base.sootMult > 1.5) and 0.35 or 0.0
    }
  end

  return {
    id = base.id,
    tier = base.tier or "stage",
    label = base.label,
    rating = base.rating,
    isDiesel = base.isDiesel,
    qualityId = qId,
    stoichAfr = base.stoichAfr,
    torqueMultNA = base.torqueMultNA * q.powerMult,
    torqueMultFI = base.torqueMultFI * q.powerMult,
    boostBonusPSI = base.boostBonusPSI - (1.0 - q.powerMult) * 10.0,
    burnRateMult = base.burnRateMult * q.burnPenalty,
    thermalMult = base.thermalMult + q.thermalAdd,
    knockResist = max(base.knockResist * q.knockMult, 0.38),
    mechMarginBonus = base.mechMarginBonus - (1.0 - q.powerMult) * 0.4,
    coldCrankPenalty = base.coldCrankPenalty + q.crankPenalty,
    flameBoost = base.flameBoost * q.powerMult,
    sootMult = base.sootMult * (1.0 + q.smokeSeverity),
    foulingRateMult = q.foulingRateMult,
    misfireAdd = q.misfireAdd,
    idleRoughAdd = q.idleRoughAdd,
    smokeSeverity = max(q.smokeSeverity, (base.sootMult > 1.5) and 0.35 or 0.0)
  }
end

function M.getAvailableFuels(baseline)
  local isDiesel = baseline and baseline.isDiesel
  local order = isDiesel and M.DIESEL_ORDER or M.PETROL_ORDER
  local tableRef = isDiesel and M.DIESEL_FUELS or M.PETROL_FUELS
  local out = {}
  for _, id in ipairs(order) do
    local p = tableRef[id]
    out[#out + 1] = {
      id = p.id,
      tier = p.tier or "stage",
      label = p.label,
      rating = p.rating,
      stoichAfr = p.stoichAfr,
      torquePct = floor((((baseline and (baseline.hasTurbo or baseline.hasSupercharger)) and p.torqueMultFI or p.torqueMultNA) - 1.0) * 1000 + 0.5) * 0.1,
      boostBonusPSI = p.boostBonusPSI,
      burnRatePct = floor((p.burnRateMult - 1.0) * 100 + 0.5),
      coolingPct = floor((1.0 - p.thermalMult) * 100 + 0.5),
      knockResist = p.knockResist
    }
  end
  return out
end

-- Effective torque multiplier for this engine's induction architecture
function M.getTorqueMultiplier(fuelProfile, baseline)
  if not fuelProfile then return 1.0 end
  local hasFI = baseline and (baseline.hasTurbo or baseline.hasSupercharger)
  return hasFI and (fuelProfile.torqueMultFI or 1.0) or (fuelProfile.torqueMultNA or 1.0)
end

return M
