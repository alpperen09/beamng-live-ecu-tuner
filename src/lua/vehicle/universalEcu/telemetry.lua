-- Universal ECU Tuning System - Real-Time Telemetry & Performance Benchmark Tracker
-- Computes live HP, Nm, PSI, RPM, temperatures, fuel consumption (L/h & L/100km),
-- Stock vs Active Stage dyno comparison, and automatic road acceleration benchmarks
-- (0-100 km/h, 100-200 km/h, 1/4 mile ET & trap speed) per Stage.

local M = {}

local max = math.max
local min = math.min
local abs = math.abs
local floor = math.floor

local AV_TO_RPM = 9.549296596425384
local TORQUE_TO_HP = 0.0001404345295653085 -- Matches BeamNG combustionEngine.lua (PS)
local GASOLINE_J_PER_L = 34200000
local DIESEL_J_PER_L = 36000000

local function round1(x)
  return floor(x * 10 + 0.5) * 0.1
end

local function round2(x)
  return floor(x * 100 + 0.5) * 0.01
end

local function clampValue(x, lo, hi)
  if x < lo then return lo end
  if x > hi then return hi end
  return x
end

function M.newState()
  return {
    -- Smoothed live readings
    hp = 0,
    kw = 0,
    torqueNm = 0,
    rpm = 0,
    boostPSI = 0,
    boostBar = 0,
    boostMaxPSI = 0,
    gearIndex = 0,
    gearName = "N",
    speedKmh = 0,
    throttlePct = 0,
    engineLoadPct = 0,
    fuelRateLph = 0,
    fuelRateL100 = 0,
    fuelRemainingPct = 100,
    estimatedAfr = 14.7,

    -- Peak session capture for current stage
    peakObservedHP = 0,
    peakObservedNm = 0,
    peakObservedPSI = 0,

    -- Acceleration timer state machine
    timerActive = false,
    timerArmed = false,
    runElapsed = 0,
    runDistM = 0,
    run0to100 = nil,
    run0to200 = nil,
    runQuarterET = nil,
    runQuarterTrapKmh = nil,
    -- Separate 100-200 rolling timer
    roll100Active = false,
    roll100Elapsed = 0,
    run100to200 = nil,

    -- Recorded best performance per stageId ("stock", "stage1", "stage2", "stage3", "custom")
    stageBenchmarks = {},

    -- Internal smoothing
    _smoothFuelLph = 0,
    _smoothHP = 0,
    _smoothNm = 0
  }
end

function M.resetSessionPeaks(tState)
  if not tState then return end
  tState.peakObservedHP = 0
  tState.peakObservedNm = 0
  tState.peakObservedPSI = 0
  tState.timerActive = false
  tState.timerArmed = false
  tState.runElapsed = 0
  tState.runDistM = 0
  tState.roll100Active = false
  tState.roll100Elapsed = 0
end

local function recordBest(stageBenchmarks, stageId, key, val, higherIsBetter)
  if not stageId or not val then return end
  stageBenchmarks[stageId] = stageBenchmarks[stageId] or {}
  local cur = stageBenchmarks[stageId][key]
  if cur == nil then
    stageBenchmarks[stageId][key] = round2(val)
  elseif higherIsBetter and val > cur then
    stageBenchmarks[stageId][key] = round2(val)
  elseif (not higherIsBetter) and val < cur then
    stageBenchmarks[stageId][key] = round2(val)
  end
end

-- Called every GFX frame BEFORE powertrain.updateGFX so device.spentEnergy is intact!
function M.updateGFX(tState, device, baseline, cfg, dt, fuelProfile, coldState)
  if not tState or not device or not baseline or dt <= 0 then
    return
  end

  local dtSafe = min(max(dt, 1e-4), 0.1)
  local rpm = abs((device.outputAV1 or 0) * AV_TO_RPM)
  local rawTorque = max(device.combustionTorque or 0, 0)
  local rawHP = rawTorque * rpm * TORQUE_TO_HP

  local alpha = min(dtSafe * 14, 1.0)
  tState._smoothNm = tState._smoothNm + (rawTorque - tState._smoothNm) * alpha
  tState._smoothHP = tState._smoothHP + (rawHP - tState._smoothHP) * alpha

  local ev = (electrics and electrics.values) or {}
  local boostPSI = ev.boost or 0
  local boostMaxPSI = ev.boostMax or 0
  local speedMs = abs(ev.wheelspeed or (obj and obj.getGroundSpeed and obj:getGroundSpeed()) or 0)
  local speedKmh = speedMs * 3.6
  local gearIndex = ev.gearIndex or 0
  local gearName = tostring(ev.gear or gearIndex)
  local throttle = (device.throttle or ev.throttle or 0)
  local load = (device.engineLoad or device.instantEngineLoad or 0)

  tState.rpm = floor(rpm + 0.5)
  tState.torqueNm = round1(tState._smoothNm)
  tState.hp = round1(tState._smoothHP)
  tState.kw = round1(tState._smoothHP * 0.735499)
  tState.boostPSI = round1(boostPSI)
  tState.boostBar = round2(boostPSI * 0.0689476)
  tState.boostMaxPSI = round1(boostMaxPSI)
  tState.gearIndex = gearIndex
  tState.gearName = gearName
  tState.speedKmh = round1(speedKmh)
  tState.throttlePct = floor(throttle * 100 + 0.5)
  tState.engineLoadPct = floor(load * 100 + 0.5)
  tState.fuelRemainingPct = round1((ev.fuel or device.remainingFuelRatio or 1) * 100)

  -- Peak tracking
  if tState.hp > tState.peakObservedHP then tState.peakObservedHP = tState.hp end
  if tState.torqueNm > tState.peakObservedNm then tState.peakObservedNm = tState.torqueNm end
  if tState.boostPSI > tState.peakObservedPSI then tState.peakObservedPSI = tState.boostPSI end

  -- Real instantaneous fuel burn rate from BeamNG's device.spentEnergy (Joules accumulated this frame!)
  -- Scale by fuel energy density so E85 (~30% less J/L) & C16/Meth reflect real volumetric L/h flow!
  local spentJ = max(device.spentEnergy or 0, 0)
  local baseJPerL = baseline.isDiesel and DIESEL_J_PER_L or GASOLINE_J_PER_L
  local instantLph = (spentJ / baseJPerL) * (3600 / dtSafe)
  -- Smooth slightly for clean readout
  local fAlpha = min(dtSafe * 5.0, 1.0)
  tState._smoothFuelLph = tState._smoothFuelLph + (instantLph - tState._smoothFuelLph) * fAlpha
  tState.fuelRateLph = round1(max(tState._smoothFuelLph, 0))
  if speedKmh > 5.0 then
    tState.fuelRateL100 = round1(min((tState._smoothFuelLph / speedKmh) * 100, 99.9))
  else
    tState.fuelRateL100 = 0
  end

  -- Estimated Wideband AFR reflecting active fuel stoichiometry (e.g. 14.7 Pump vs 9.8 E85 vs 8.6 Meth) + load + cold enrichment!
  local enrichFrac = (cfg and cfg.fuelEnrichmentPct or 0) * 0.01
  local coldEnrich = (coldState and coldState.coldFuelMult and (coldState.coldFuelMult - 1.0)) or 0
  local stoich = (fuelProfile and fuelProfile.stoichAfr) or 14.7
  if baseline.isDiesel then
    local baseDieselAfr = 42.0 - load * 23.0
    tState.estimatedAfr = round1(max(baseDieselAfr / (1 + (enrichFrac + coldEnrich * 0.5) * 0.5 * max(load, 0.2)), 13.0))
  else
    -- Lambda ~1.0 cruise (1.03 lean cruise S1), ~0.83 WOT
    local lambda = 1.0 - max(load - 0.55, 0) * 0.34
    if cfg and cfg.stageId == "stage1" and load >= 0.15 and load <= 0.55 and coldEnrich <= 0.02 then
      lambda = 1.035 -- lean cruise
    end
    lambda = clampValue(lambda / (1 + enrichFrac * 0.35 * max(load, 0.2) + coldEnrich * 0.55), 0.68, 1.12)
    tState.estimatedAfr = round1(stoich * lambda)
  end

  -- Automatic Road Acceleration Benchmark Recorder (0-100, 0-200, 100-200, 1/4 Mile)
  local stageId = cfg and cfg.stageId or "stock"
  if speedKmh < 1.5 then
    tState.timerArmed = true
    tState.timerActive = false
    tState.runElapsed = 0
    tState.runDistM = 0
    tState.run0to100 = nil
    tState.run0to200 = nil
    tState.runQuarterET = nil
    tState.runQuarterTrapKmh = nil
  elseif tState.timerArmed and speedKmh >= 2.0 and throttle > 0.35 then
    tState.timerArmed = false
    tState.timerActive = true
    tState.runElapsed = 0
    tState.runDistM = 0
  end

  if tState.timerActive then
    tState.runElapsed = tState.runElapsed + dtSafe
    tState.runDistM = tState.runDistM + speedMs * dtSafe

    if not tState.run0to100 and speedKmh >= 100.0 then
      tState.run0to100 = round2(tState.runElapsed)
      recordBest(tState.stageBenchmarks, stageId, "zeroTo100", tState.run0to100, false)
    end
    if not tState.run0to200 and speedKmh >= 200.0 then
      tState.run0to200 = round2(tState.runElapsed)
      recordBest(tState.stageBenchmarks, stageId, "zeroTo200", tState.run0to200, false)
    end
    if not tState.runQuarterET and tState.runDistM >= 402.336 then
      tState.runQuarterET = round2(tState.runElapsed)
      tState.runQuarterTrapKmh = round1(speedKmh)
      recordBest(tState.stageBenchmarks, stageId, "quarterET", tState.runQuarterET, false)
      recordBest(tState.stageBenchmarks, stageId, "quarterTrapKmh", tState.runQuarterTrapKmh, true)
    end
    -- Auto-stop after 45s or braking hard
    if tState.runElapsed > 45 or (ev.brake and ev.brake > 0.5) then
      tState.timerActive = false
    end
  end

  -- Rolling 100-200 km/h tracker
  if speedKmh < 96 then
    tState.roll100Active = false
    tState.roll100Elapsed = 0
  elseif not tState.roll100Active and speedKmh >= 100 and speedKmh < 108 and throttle > 0.5 then
    tState.roll100Active = true
    tState.roll100Elapsed = 0
    tState.run100to200 = nil
  elseif tState.roll100Active then
    tState.roll100Elapsed = tState.roll100Elapsed + dtSafe
    if speedKmh >= 200.0 then
      tState.run100to200 = round2(tState.roll100Elapsed)
      recordBest(tState.stageBenchmarks, stageId, "roll100to200", tState.run100to200, false)
      tState.roll100Active = false
    elseif tState.roll100Elapsed > 40 or (ev.brake and ev.brake > 0.4) then
      tState.roll100Active = false
    end
  end
end

-- Build Before (Stock) vs After (Current Active Stage) Dyno & Spec Comparison
function M.buildComparison(baseline, currentDyno, cfg, fuelProfile)
  if not baseline or not currentDyno then
    return nil
  end
  local stock = baseline.stockDyno
  local stockHP = max(stock.maxPowerHP or 1, 0.1)
  local stockNm = max(stock.maxTorqueNm or 1, 0.1)
  local curHP = currentDyno.maxPowerHP or stockHP
  local curNm = currentDyno.maxTorqueNm or stockNm

  local stockBoost = baseline.stockBoostPSI or 0
  local fuelBoostBonus = (fuelProfile and fuelProfile.boostBonusPSI) or 0
  local curBoost = 0
  if baseline.hasTurbo then
    local baseTarget = cfg.stageId == "stock" and baseline.turbo.stockTargetPSI or (cfg.turboTargetPSI or baseline.turbo.stockTargetPSI)
    local appliedBonus = cfg.stageId == "stock" and (fuelBoostBonus * 0.45) or fuelBoostBonus
    curBoost = curBoost + max(baseTarget + appliedBonus, 1.5)
  end
  if baseline.hasSupercharger then
    local mult = cfg.stageId == "stock" and 1.0 or ((cfg.scPulleyRatioPct or 100) * 0.01)
    curBoost = curBoost + (baseline.supercharger.stockMaxBoostPSI * mult)
  end

  local mechLoadPct = 0
  if baseline.hasTorqueRating and baseline.maxTorqueRating > 0 then
    mechLoadPct = round1((curNm / baseline.maxTorqueRating) * 100)
  else
    mechLoadPct = round1((curNm / (stockNm * 1.45)) * 100)
  end

  return {
    stock = {
      maxPowerHP = stockHP,
      maxPowerKW = stock.maxPowerKW,
      maxPowerRPM = stock.maxPowerRPM,
      maxTorqueNm = stockNm,
      maxTorqueRPM = stock.maxTorqueRPM,
      maxRPM = baseline.maxRPM,
      boostPSI = round1(stockBoost),
      points = stock.points
    },
    current = {
      maxPowerHP = curHP,
      maxPowerKW = currentDyno.maxPowerKW,
      maxPowerRPM = currentDyno.maxPowerRPM,
      maxTorqueNm = curNm,
      maxTorqueRPM = currentDyno.maxTorqueRPM,
      maxRPM = currentDyno.maxRPM,
      boostPSI = round1(curBoost),
      points = currentDyno.points
    },
    delta = {
      powerHP = round1(curHP - stockHP),
      powerPct = round1(((curHP - stockHP) / stockHP) * 100),
      torqueNm = round1(curNm - stockNm),
      torquePct = round1(((curNm - stockNm) / stockNm) * 100),
      boostPSI = round1(curBoost - stockBoost),
      maxRPM = (currentDyno.maxRPM or baseline.maxRPM) - baseline.maxRPM,
      mechLoadPct = mechLoadPct
    }
  }
end

return M
