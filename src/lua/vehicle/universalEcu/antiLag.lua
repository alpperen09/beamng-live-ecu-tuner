-- Universal ECU Tuning System - Native Anti-Lag System (ALS), 2-Step Launch & Rolling ALS
-- Built natively into Universal ECU Tuner (based on sister project beamng-als).
-- Works across stock & modded turbocharged vehicles (plus 2-Step Launch Control on NA/SC engines).
-- Integrates directly with ecuRuntime (stage boost, boost-by-gear, race fuel, exhaust valve),
-- BeamNG turbocharger physics, 2000Hz ignition cut, thermals, FMOD exhaust bangs, flames & diesel soot.

local M = {}

local max = math.max
local min = math.min
local abs = math.abs
local floor = math.floor
local random = math.random

local RPM_TO_AV = 0.104719755
local AV_TO_RPM = 9.549296596425384
local PSI_TO_PA = 6894.757293178
local PA_TO_PSI = 0.00014503773773

-- Throttle-mapped spool curve for U (Hold/Rolling) & Shift+U (2-Step Launch):
-- <= 20% throttle is a lower deadzone (zero ALS boost); 20%..100% scales smoothly up to near-max boost.
local THROTTLE_DEADZONE = 0.20
local MAX_LAUNCH_BOOST_FRAC = 0.975
local MAX_ROLLING_BOOST_FRAC = 0.980

local function clampVal(x, lo, hi)
  if x < lo then return lo end
  if x > hi then return hi end
  return x
end

local function safeDeepCopy(orig)
  if deepcopy then return deepcopy(orig) end
  if type(orig) ~= "table" then return orig end
  local copy = {}
  for k, v in pairs(orig) do
    copy[safeDeepCopy(k)] = safeDeepCopy(v)
  end
  return copy
end

-- Safe fallback PID & temporal smoother if BeamNG controlSystems/filters are ever absent in minimal unit tests
local function createPid(kp, ki, kd, minOut, maxOut, integralInCoef, integralOutCoef, minInt, maxInt)
  if newPIDParallel then
    return newPIDParallel(kp, ki, kd, minOut, maxOut, integralInCoef, integralOutCoef, minInt, maxInt)
  end
  local integral = 0
  return {
    get = function(_, processVariable, setPoint, dt)
      local err = setPoint - processVariable
      integral = clampVal(integral + err * dt, minInt or -1000, maxInt or 1000)
      return clampVal(kp * err + ki * integral, minOut or -1, maxOut or 1)
    end,
    reset = function()
      integral = 0
    end
  }
end

local function createSmoother(inRate, outRate)
  if newTemporalSmoothing then
    return newTemporalSmoothing(inRate, outRate)
  end
  local st = 0
  return {
    getUncapped = function(_, sample, dt)
      local rate = (sample >= st) and inRate or outRate
      local step = rate * (dt or 0.016)
      if sample > st then
        st = min(st + step, sample)
      else
        st = max(st - step, sample)
      end
      return st
    end,
    reset = function()
      st = 0
    end
  }
end

local function computeThrottleBoostRatio(pedal, maxBoostFrac)
  if pedal <= (THROTTLE_DEADZONE + 0.002) then
    return 0.0, 0.0
  end
  local norm = clampVal((pedal - THROTTLE_DEADZONE) / (1.0 - THROTTLE_DEADZONE), 0.0, 1.0)
  return norm * maxBoostFrac, norm
end

-- Operating modes
M.MODES = {
  off = {
    id = "off",
    index = 0,
    label = "OFF",
    shortLabel = "OFF",
    boostRatio = 0.0,
    minRpmRatio = 0.35,
    armRpmRatio = 0.50,
    armThrottle = 0.50,
    armTime = 0.50,
    disarmRpmRatio = 0.30,
    disarmThrottle = 0.25,
    disarmTime = 3.0,
    maxActiveThrottle = 0.0,
    minActiveBrake = 1.0,
    minWheelSpeed = 1.0,
    alwaysArmed = false,
    shiftAls = false,
    bangIntervalMin = 0.20,
    bangIntervalMax = 0.35,
    flameIntensity = 0,
    volumeMult = 0.0,
    heatRate = 0.0,
    fuelRate = 0.0,
    maxContinuousTime = 999.0,
    cooldownTime = 1.0,
    liftCutTime = 0.0
  },
  street = {
    id = "street",
    index = 1,
    label = "STREET (Mild)",
    shortLabel = "STREET",
    boostRatio = 0.56,
    minRpmRatio = 0.30,
    armRpmRatio = 0.40,
    armThrottle = 0.40,
    armTime = 0.30,
    disarmRpmRatio = 0.27,
    disarmThrottle = 0.25,
    disarmTime = 4.5,
    maxActiveThrottle = 0.14,
    minActiveBrake = 0.22,
    minWheelSpeed = 1.5,
    alwaysArmed = false,
    shiftAls = true,
    bangIntervalMin = 0.115,
    bangIntervalMax = 0.240,
    flameIntensity = 1,
    volumeMult = 0.82,
    heatRate = 18.0,
    fuelRate = 4500.0,
    maxContinuousTime = 40.0,
    cooldownTime = 2.0,
    liftCutTime = 0.0
  },
  sport = {
    id = "sport",
    index = 2,
    label = "SPORT (Track)",
    shortLabel = "SPORT",
    boostRatio = 0.78,
    minRpmRatio = 0.25,
    armRpmRatio = 0.30,
    armThrottle = 0.28,
    armTime = 0.12,
    disarmRpmRatio = 0.22,
    disarmThrottle = 0.20,
    disarmTime = 6.0,
    maxActiveThrottle = 0.18,
    minActiveBrake = 0.18,
    minWheelSpeed = 1.0,
    alwaysArmed = false,
    shiftAls = true,
    bangIntervalMin = 0.068,
    bangIntervalMax = 0.140,
    flameIntensity = 2,
    volumeMult = 1.0,
    heatRate = 42.0,
    fuelRate = 9000.0,
    maxContinuousTime = 30.0,
    cooldownTime = 2.5,
    liftCutTime = 0.035
  },
  rally = {
    id = "rally",
    index = 3,
    label = "RALLY (Full WRC)",
    shortLabel = "RALLY",
    boostRatio = 0.95,
    minRpmRatio = 0.21,
    armRpmRatio = 0.24,
    armThrottle = 0.20,
    armTime = 0.05,
    disarmRpmRatio = 0.18,
    disarmThrottle = 0.15,
    disarmTime = 10.0,
    maxActiveThrottle = 0.24,
    minActiveBrake = 0.12,
    minWheelSpeed = 0.6,
    alwaysArmed = true,
    shiftAls = true,
    bangIntervalMin = 0.042,
    bangIntervalMax = 0.092,
    flameIntensity = 3,
    volumeMult = 1.18,
    heatRate = 75.0,
    fuelRate = 15000.0,
    maxContinuousTime = 22.0,
    cooldownTime = 2.8,
    liftCutTime = 0.045
  }
}

M.MODE_ORDER = {"street", "sport", "rally"}

local WANTED_FIXED_UPVALUES = {
  antilagMaxPower = true,
  backPressureCoef = true,
  frictionCoef = true,
  wearFrictionCoef = true,
  damageFrictionCoef = true,
  damageExhaustPowerCoef = true,
  exhaustPower = true,
  invTurboInertia = true,
  maxTurboAV = true,
  maxExhaustPower = true,
  wastegateTargetBoost = true,
  turbo = true,
  curTurboAV = true,
  turboPressure = true,
  turboPressureRaw = true,
  wastegateFactor = true,
  bovEngaged = true
}

local WANTED_GFX_UPVALUES = {
  maxWastegateLimit = true,
  maxWastegateStart = true,
  maxTurboPressure = true,
  wastegateStartPerGear = true,
  wastegateRangePerGear = true,
  wastegateOffset = true,
  turboDamageThresholdTemperature = true
}

local function findUpvalues(fn, wantedNames)
  local found = {}
  if type(fn) ~= "function" or not debug or not debug.getupvalue then
    return found
  end
  local i = 1
  while true do
    local name, val = debug.getupvalue(fn, i)
    if not name then break end
    if wantedNames[name] then
      found[name] = {index = i, value = val}
    end
    i = i + 1
  end
  return found
end

local function getUpvalue(fn, idx)
  if not fn or not idx or not debug or not debug.getupvalue then
    return nil
  end
  local _, val = debug.getupvalue(fn, idx)
  return val
end

-- Invert turbo.turboPressureCurve to find exact turbine RPM for a target boost (PSI)
local function findTurboRPMForPSI(turboTable, maxTurboRPM, targetPSI)
  if not turboTable or not turboTable.turboPressureCurve then
    return maxTurboRPM * 0.70
  end
  local curve = turboTable.turboPressureCurve
  local step = max(200, floor(maxTurboRPM / 250))
  local bestRPM = maxTurboRPM * 0.70
  local foundBracket = false

  for rpm = 0, floor(maxTurboRPM), step do
    local p = curve[rpm]
    if p and p >= targetPSI then
      local low = max(0, rpm - step)
      local high = rpm
      for r = low, high, 50 do
        local pr = curve[r]
        if pr and pr >= targetPSI then
          bestRPM = r
          foundBracket = true
          break
        end
      end
      if not foundBracket then
        bestRPM = rpm
        foundBracket = true
      end
      break
    end
  end

  if not foundBracket then
    bestRPM = maxTurboRPM * 0.92
  end

  return clampVal(bestRPM, 0, maxTurboRPM * 0.99)
end

-- Resolve authentic exhaust afterfire sounds for this engine
local function resolveAfterFireSounds(device)
  local jdata = (v and v.data and device and device.name and v.data[device.name]) or {}
  local single = jdata.instantAfterFireSound
  local multi = jdata.sustainedAfterFireSound
  local shift = jdata.shiftAfterFireSound

  if not single or single == "" then
    single = "event:>Vehicle>Afterfire>i4_01>single"
  end
  if not multi or multi == "" then
    multi = "event:>Vehicle>Afterfire>i4_01>multi"
  end
  if not shift or shift == "" then
    shift = "event:>Vehicle>Afterfire>i4_01>shift"
  end

  return {
    single = single,
    multi = multi,
    shift = shift,
    baseSingleVol = jdata.instantAfterFireVolumeCoef or 1.0,
    baseMultiVol = jdata.sustainedAfterFireVolumeCoef or 0.85,
    baseShiftVol = jdata.shiftAfterFireVolumeCoef or 1.0
  }
end

-- Compute sensible default 2-Step RPM bounds & starting target for any engine (including low-RPM diesels)
local function computeLaunchRpmBounds(idleRPM, maxRPM)
  local idle = idleRPM or 800
  local maxR = maxRPM or 6500
  local rpmMin = max(1000, floor((idle * 1.5) / 250) * 250)
  local rpmMax = max(rpmMin + 500, floor((maxR * 0.85) / 250) * 250)
  local ideal = idle + (maxR - idle) * 0.50
  local defaultRpm = clampVal(floor((ideal + 125) / 250) * 250, rpmMin, rpmMax)
  return rpmMin, rpmMax, defaultRpm
end

function M.defaultConfig(baseline)
  local idle = (baseline and baseline.idleRPM) or 800
  local maxR = (baseline and baseline.maxRPM) or 6500
  local _, _, defLaunch = computeLaunchRpmBounds(idle, maxR)
  return {
    selectedMode = "sport",
    launchRPM = defLaunch
  }
end

function M.sanitizeConfig(raw, baseline, currentMaxRPM)
  local idle = (baseline and baseline.idleRPM) or 800
  local maxR = currentMaxRPM or (baseline and baseline.maxRPM) or 6500
  local rpmMin, rpmMax, defLaunch = computeLaunchRpmBounds(idle, maxR)
  if type(raw) ~= "table" then
    return {
      selectedMode = "sport",
      launchRPM = defLaunch
    }
  end
  local modeId = (raw.selectedMode and M.MODES[raw.selectedMode] and raw.selectedMode ~= "off") and raw.selectedMode or "sport"
  local rawRpm = tonumber(raw.launchRPM)
  local cleanRpm = rawRpm and clampVal(floor((rawRpm + 125) / 250) * 250, rpmMin, rpmMax) or defLaunch
  return {
    selectedMode = modeId,
    launchRPM = cleanRpm
  }
end

local function discoverNativeControllers()
  local list = {}
  if controller and controller.getControllersByType then
    local found = controller.getControllersByType("powertrainControl/antiLag") or {}
    for _, ctrl in ipairs(found) do
      list[#list + 1] = ctrl
    end
  end
  return list
end

local function setNativeControllersSuppressed(state, suppress)
  if not state or not state.nativeAntilagControllers then return end
  for _, ctrl in ipairs(state.nativeAntilagControllers) do
    if ctrl and ctrl.setAntilagState then
      if suppress then
        ctrl.setAntilagState("off")
      else
        ctrl.setAntilagState("idle")
      end
    end
  end
end

-- Restore untouched ECU/stock wastegate offset whenever partial-throttle cap is not active
local function restoreWastegateOffset(state, device)
  if state and state.wgOverrideActive and device and device.turbocharger and type(device.turbocharger.setWastegateOffset) == "function" then
    local targetPsi = (device._ecuDesiredWgOffsetPSI ~= nil) and device._ecuDesiredWgOffsetPSI or ((state.externalWgOffsetPa or 0) * PA_TO_PSI)
    device.turbocharger.setWastegateOffset(targetPsi)
    state.wgOverrideActive = false
    device._alsWgOverrideActive = false
  end
end

-- Calibrate turbocharger context and inject inertia-aware maxAntilagPower while preserving
-- every active Universal ECU stage, boost-by-gear, fuel, and exhaust parameter!
function M.calibrateTurbo(state, device, baseline, forceReinit)
  if not state or not device then return end
  local tc = device.turbocharger
  state.idleRPM = device.idleRPM or (baseline and baseline.idleRPM) or 800
  state.maxRPM = device.maxRPM or (baseline and baseline.maxRPM) or 6500
  local rpmMin, rpmMax = computeLaunchRpmBounds(state.idleRPM, state.maxRPM)
  state.launchRPMMin = rpmMin
  state.launchRPMMax = rpmMax

  if not tc or not tc.isExisting then
    state.hasTurbo = false
    if not state.isEnabled then
      state.currentState = "noturbo"
    end
    return
  end

  state.hasTurbo = true
  state.fnFixed = tc.updateFixedStep
  state.fnGFX = tc.updateGFX

  local uvFixed = findUpvalues(state.fnFixed, WANTED_FIXED_UPVALUES)
  local uvGFX = findUpvalues(state.fnGFX, WANTED_GFX_UPVALUES)
  state.upvalues.fixed = uvFixed
  state.upvalues.gfx = uvGFX

  local turboTable = (uvFixed.turbo and uvFixed.turbo.value) or (v and v.data and v.data.turbocharger)
  state.turboTable = turboTable

  local maxTurboAV = (uvFixed.maxTurboAV and uvFixed.maxTurboAV.value) or 10000
  state.maxTurboAV = max(maxTurboAV, 100)
  state.maxTurboRPM = state.maxTurboAV * AV_TO_RPM

  local backPressureCoef = (uvFixed.backPressureCoef and uvFixed.backPressureCoef.value) or (turboTable and turboTable.backPressureCoef) or 0.0005
  local frictionCoef = (uvFixed.frictionCoef and uvFixed.frictionCoef.value) or (turboTable and turboTable.frictionCoef) or 0.01
  local invTurboInertia = (uvFixed.invTurboInertia and uvFixed.invTurboInertia.value)
    or (1 / max(0.000003 * (((turboTable and turboTable.inertia) or 1) * 100) * 2.5, 1e-9))

  state.backPressureCoef = backPressureCoef
  state.frictionCoef = frictionCoef

  -- Find actual maximum pressure this turbo's pressurePSI curve can deliver
  local maxCurvePSI = 0
  if turboTable and type(turboTable.pressurePSI) == "table" then
    for i = 1, #turboTable.pressurePSI do
      local pt = turboTable.pressurePSI[i]
      if pt and pt[2] and pt[2] > maxCurvePSI then
        maxCurvePSI = pt[2]
      end
    end
  end
  state.maxCurvePSI = maxCurvePSI

  -- Find true highest wastegate target across all gears (handles both scalar and per-gear tables)
  local highestWgPSI = 0
  if turboTable and type(turboTable.wastegateStart) == "table" then
    for k, sVal in pairs(turboTable.wastegateStart) do
      if type(sVal) == "number" then
        local lVal = (type(turboTable.wastegateLimit) == "table" and turboTable.wastegateLimit[k])
          or (type(turboTable.wastegateLimit) == "number" and turboTable.wastegateLimit)
          or (sVal + 0.01)
        local mid = (sVal + lVal) * 0.5
        if mid > highestWgPSI then highestWgPSI = mid end
      end
    end
  elseif turboTable and type(turboTable.wastegateStart) == "number" then
    local sVal = turboTable.wastegateStart
    local lVal = (type(turboTable.wastegateLimit) == "number" and turboTable.wastegateLimit) or (sVal + 0.01)
    highestWgPSI = (sVal + lVal) * 0.5
  end

  if highestWgPSI <= 0 then
    local wgStartPa = uvGFX.maxWastegateStart and uvGFX.maxWastegateStart.value
    local wgLimitPa = uvGFX.maxWastegateLimit and uvGFX.maxWastegateLimit.value
    local nominalPa
    if type(wgStartPa) == "number" and wgStartPa > 0 and type(wgLimitPa) == "number" and wgLimitPa > 0 then
      nominalPa = (wgStartPa + wgLimitPa) * 0.5
    else
      nominalPa = wgLimitPa
        or (uvGFX.maxTurboPressure and uvGFX.maxTurboPressure.value)
        or (((electrics and electrics.values and electrics.values.turboBoostMax) or 15) * PSI_TO_PA)
    end
    highestWgPSI = (nominalPa or (15 * PSI_TO_PA)) * PA_TO_PSI
  end

  -- Preserve any active ECU thermal/cold/FI wastegate offset across tc.init()
  local savedWgOffsetPa
  if state.wgOverrideActive then
    savedWgOffsetPa = state.externalWgOffsetPa or 0
    state.wgOverrideActive = false
    device._alsWgOverrideActive = false
  else
    savedWgOffsetPa = (uvGFX.wastegateOffset and uvGFX.wastegateOffset.value) or 0
    state.externalWgOffsetPa = savedWgOffsetPa
  end
  local wgOffsetPSI = max(savedWgOffsetPa * PA_TO_PSI, 0)

  local maxWgPSI = max(highestWgPSI + wgOffsetPSI, 4.0)
  if maxCurvePSI > 4.0 then
    maxWgPSI = min(maxWgPSI, maxCurvePSI * 0.99)
  end
  state.maxWastegatePSI = maxWgPSI

  state.damageTempThreshold = (uvGFX.turboDamageThresholdTemperature and uvGFX.turboDamageThresholdTemperature.value)
    or (turboTable and turboTable.damageThresholdTemperature)
    or 1000

  local origPower = (uvFixed.antilagMaxPower and uvFixed.antilagMaxPower.value) or 0
  state.originalAntilagMaxPower = origPower

  -- Calculate exact turbine RPM for 100% nominal wastegate boost & steady-state drag power
  local fullBoostRPM = findTurboRPMForPSI(turboTable, state.maxTurboRPM, state.maxWastegatePSI)
  local fullBoostAV = fullBoostRPM * RPM_TO_AV
  local steadyDragPower = (fullBoostAV * fullBoostAV * backPressureCoef) + frictionCoef
  local accelPowerNeeded = fullBoostAV / max(0.50 * 0.01 * invTurboInertia, 1e-6)
  local calibratedPower = max(steadyDragPower * 1.60, steadyDragPower + accelPowerNeeded, frictionCoef * 2.5, 45)
  calibratedPower = min(calibratedPower, max(steadyDragPower * 3.0, steadyDragPower + accelPowerNeeded * 1.3))
  state.calibratedAntilagMaxPower = max(origPower, calibratedPower)

  local kp = clampVal(1.15 / max(fullBoostAV * 0.20, 100), 0.00015, 0.015)
  local ki = kp * 0.45
  state.pid = createPid(kp, ki, 0.0, -0.55, 0.85, 3, 1, -0.25 / max(ki, 1e-6), 0.35 / max(ki, 1e-6))

  state.fullBoostRPM = fullBoostRPM
  state.fullBoostAV = fullBoostAV

  -- Inject calibrated maxAntilagPower while preserving every tuned turbocharger field.
  -- When ALS is OFF, antilagCoef == 0 -> antilagPower == 0 (zero impact on normal driving).
  if (forceReinit or origPower < calibratedPower * 0.85) and turboTable and type(tc.init) == "function" then
    local patchedData = safeDeepCopy(turboTable)
    patchedData.turboPressureCurve = nil
    patchedData.turboExhaustCurve = nil
    patchedData.turboEfficiencyCurve = nil
    patchedData.maxAntilagPower = state.calibratedAntilagMaxPower
    tc.init(device, patchedData)

    if savedWgOffsetPa ~= 0 and type(tc.setWastegateOffset) == "function" then
      tc.setWastegateOffset(savedWgOffsetPa * PA_TO_PSI)
    end

    state.fnFixed = tc.updateFixedStep
    state.fnGFX = tc.updateGFX
    state.upvalues.fixed = findUpvalues(state.fnFixed, WANTED_FIXED_UPVALUES)
    state.upvalues.gfx = findUpvalues(state.fnGFX, WANTED_GFX_UPVALUES)
    state.turboTable = (state.upvalues.fixed.turbo and state.upvalues.fixed.turbo.value) or turboTable
    local verifiedPower = (state.upvalues.fixed.antilagMaxPower and state.upvalues.fixed.antilagMaxPower.value) or 0
    state.activeAntilagMaxPower = max(verifiedPower, 1)
    state.patchedPower = (verifiedPower >= state.calibratedAntilagMaxPower * 0.9)
  else
    state.activeAntilagMaxPower = max(origPower, 1)
    state.patchedPower = (origPower > 0)
  end
end

-- Watchdog safety net in case any third-party mod re-initializes turbocharger
local function syncTurboCalibrationIfChanged(state, device, baseline, dt)
  if not state.hasTurbo or not state.upvalues.fixed then return end
  state.recalCooldown = max((state.recalCooldown or 0) - dt, 0)
  if state.recalCooldown > 0 then return end

  local uvF = state.upvalues.fixed
  local liveTurboTable = uvF.turbo and getUpvalue(state.fnFixed, uvF.turbo.index)
  local liveAlMax = uvF.antilagMaxPower and getUpvalue(state.fnFixed, uvF.antilagMaxPower.index)

  local tableReplaced = (liveTurboTable ~= nil and liveTurboTable ~= state.turboTable)
  local powerWiped = (type(liveAlMax) == "number" and liveAlMax < max(state.calibratedAntilagMaxPower * 0.5, 10))

  if tableReplaced or powerWiped then
    state.recalCooldown = 0.35
    M.calibrateTurbo(state, device, baseline, false)
  end
end

function M.newState(device, baseline)
  local idle = (device and device.idleRPM) or (baseline and baseline.idleRPM) or 800
  local maxR = (device and device.maxRPM) or (baseline and baseline.maxRPM) or 6500
  local rpmMin, rpmMax = computeLaunchRpmBounds(idle, maxR)

  local st = {
    name = (device and device.name) or (baseline and baseline.engineName) or "mainEngine",
    hasTurbo = false,
    isDiesel = (baseline and baseline.isDiesel) == true,
    idleRPM = idle,
    maxRPM = maxR,
    launchRPMMin = rpmMin,
    launchRPMMax = rpmMax,
    sounds = resolveAfterFireSounds(device),
    nativeAntilagControllers = discoverNativeControllers(),
    pid = createPid(0.001, 0.0003, 0.0, -0.55, 0.85, 1, 3, -0.25, 0.35),
    antilagCoefSmoother = createSmoother(22, 22),

    -- User runtime switches (preserved across vehicle reset 'R')
    isEnabled = false,
    launchEnabled = false,
    manualHoldActive = false,
    rollingLockAV = nil,

    -- Runtime state machine
    currentState = "off",
    isArmed = false,
    armTimer = 0,
    disarmTimer = 0,
    continuousTimer = 0,
    cooldownTimer = 0,
    shiftAlsTimer = 0,
    prevThrottle = 0,
    prevGearIndex = 0,

    -- 2000Hz Spark cut state
    sparkCutArmed = false,
    sparkCutTargetAV = 0,
    sparkCutHysteresisAV = 150 * RPM_TO_AV,
    sparkCutLatched = false,
    sparkCutMinOnTimer = 0,
    sparkCutJustFired = false,

    -- Audio / particle timers & telemetry
    bangTimer = 0,
    doubleBangPending = false,
    doubleBangTimer = 0,
    dieselSmokeTimer = 0,
    flameBurstCount = 0,
    smokeBurstCount = 0,

    -- Turbo calibration & live values
    currentCoef = 0,
    targetBoostPSI = 0,
    currentBoostPSI = 0,
    currentTurboRPM = 0,
    maxWastegatePSI = 0,
    maxCurvePSI = 0,
    maxTurboAV = 1,
    maxTurboRPM = 100000,
    backPressureCoef = 0.0005,
    frictionCoef = 0.01,
    damageTempThreshold = 1000,
    originalAntilagMaxPower = 0,
    calibratedAntilagMaxPower = 0,
    activeAntilagMaxPower = 0,
    patchedPower = false,
    recalCooldown = 0,
    externalWgOffsetPa = 0,
    wgOverrideActive = false,
    lastBaseWgPSI = 0,
    needsPostResetSync = false,
    upvalues = {}
  }

  M.calibrateTurbo(st, device, baseline, false)
  if not st.hasTurbo then
    st.currentState = "noturbo"
  end

  return st
end

function M.syncAfterTune(state, cfg, device, baseline)
  if not state or not device then return end
  M.calibrateTurbo(state, device, baseline, false)
  if cfg then
    cfg.launchRPM = clampVal(cfg.launchRPM or state.launchRPMMin, state.launchRPMMin, state.launchRPMMax)
  end
end

function M.getActiveMode(state, cfg)
  if not state or not state.isEnabled then
    return M.MODES.off
  end
  local id = (cfg and cfg.selectedMode) or "sport"
  return M.MODES[id] or M.MODES.sport
end

-- ============================================================================
-- Public Control Helpers (called by universalEcu.lua API & Input Actions)
-- ============================================================================

function M.setEnabled(state, cfg, device, enabled, isTr)
  if not state or not device then return false, nil, nil end

  if enabled and not state.hasTurbo then
    state.isEnabled = false
    state.currentState = "noturbo"
    local msg = isTr
      and "Anti-Lag: Bu araçta turbo yok! (2-Step Launch [Shift+U] kullanılabilir)"
      or "Anti-Lag: No turbocharger detected! (2-Step Launch [Shift+U] is available)"
    return false, msg, "exhaustMuffler"
  end

  state.isEnabled = enabled == true
  if state.isEnabled then
    setNativeControllersSuppressed(state, true)
    local mode = M.getActiveMode(state, cfg)
    state.isArmed = mode.alwaysArmed
    state.armTimer = 0
    state.disarmTimer = 0
    state.cooldownTimer = 0
    state.currentState = state.isArmed and "armed" or "standby"
    local pct = floor(mode.boostRatio * 100 + 0.5)
    local msg = isTr
      and string.format("Anti-Lag: AÇIK — %s (Hedef ~%%%d Boost)", mode.label, pct)
      or string.format("Anti-Lag: ON — %s (Target ~%d%% Boost)", mode.label, pct)
    return true, msg, "exhaustMuffler"
  else
    state.isArmed = false
    state.armTimer = 0
    state.disarmTimer = 0
    state.continuousTimer = 0
    state.cooldownTimer = 0
    if not state.launchEnabled and not state.manualHoldActive then
      setNativeControllersSuppressed(state, false)
    end
    restoreWastegateOffset(state, device)
    if device.setAntilagCoef then device:setAntilagCoef(0) end
    state.currentCoef = 0
    state.targetBoostPSI = 0
    state.pid:reset()
    state.antilagCoefSmoother:reset()
    state.currentState = state.hasTurbo and "off" or "noturbo"
    local msg = isTr and "Anti-Lag: KAPALI" or "Anti-Lag: OFF"
    return true, msg, "exhaustMuffler"
  end
end

function M.setMode(state, cfg, device, modeId, isTr)
  if not state or not cfg then return false, nil, nil end
  if modeId == "off" then
    return M.setEnabled(state, cfg, device, false, isTr)
  end
  if not M.MODES[modeId] then return false, nil, nil end

  cfg.selectedMode = modeId
  if not state.hasTurbo then
    local msg = isTr
      and "Anti-Lag: Bu araçta turbo yok! (2-Step Launch [Shift+U] kullanılabilir)"
      or "Anti-Lag: No turbocharger detected! (2-Step Launch [Shift+U] is available)"
    return false, msg, "exhaustMuffler"
  end

  if not state.isEnabled then
    return M.setEnabled(state, cfg, device, true, isTr)
  end

  local mode = M.getActiveMode(state, cfg)
  state.isArmed = mode.alwaysArmed or state.isArmed
  state.cooldownTimer = 0
  local pct = floor(mode.boostRatio * 100 + 0.5)
  local msg = isTr
    and string.format("Anti-Lag Modu: %s (Hedef ~%%%d Boost)", mode.label, pct)
    or string.format("Anti-Lag Mode: %s (Target ~%d%% Boost)", mode.label, pct)
  return true, msg, "exhaustMuffler"
end

function M.cycleMode(state, cfg, device, isTr)
  if not state or not cfg then return false, nil, nil end
  if not state.hasTurbo then
    local msg = isTr
      and "Anti-Lag: Bu araçta turbo yok! (2-Step Launch [Shift+U] kullanılabilir)"
      or "Anti-Lag: No turbocharger detected! (2-Step Launch [Shift+U] is available)"
    return false, msg, "exhaustMuffler"
  end
  if not state.isEnabled then
    cfg.selectedMode = M.MODE_ORDER[1]
    return M.setEnabled(state, cfg, device, true, isTr)
  end
  local nextIdx = 1
  for i, id in ipairs(M.MODE_ORDER) do
    if id == cfg.selectedMode then
      nextIdx = (i % #M.MODE_ORDER) + 1
      break
    end
  end
  return M.setMode(state, cfg, device, M.MODE_ORDER[nextIdx], isTr)
end

function M.setLaunchControl(state, cfg, device, enabled, isTr)
  if not state or not cfg or not device then return false, nil, nil end
  state.launchEnabled = enabled == true
  if state.launchEnabled then
    if state.hasTurbo then
      setNativeControllersSuppressed(state, true)
    end
    local msg
    if isTr then
      local tag = state.hasTurbo and "2-Step Launch Anti-Lag" or "2-Step Launch (NA)"
      msg = string.format("%s: AÇIK (%d RPM) — Fren/El Freni/Debriyaj + Gaz", tag, cfg.launchRPM)
    else
      local tag = state.hasTurbo and "2-Step Launch Anti-Lag" or "2-Step Launch (NA)"
      msg = string.format("%s: ON (%d RPM) — Brake/Handbrake/Clutch + Throttle", tag, cfg.launchRPM)
    end
    return true, msg, "powerGauge05"
  else
    state.sparkCutArmed = false
    state.sparkCutLatched = false
    if not state.isEnabled and not state.manualHoldActive then
      setNativeControllersSuppressed(state, false)
    end
    local msg = isTr and "2-Step Launch: KAPALI" or "2-Step Launch: OFF"
    return true, msg, "powerGauge05"
  end
end

function M.changeLaunchRPM(state, cfg, delta, isTr)
  if not state or not cfg then return false, nil, nil end
  cfg.launchRPM = clampVal((cfg.launchRPM or 4000) + (delta or 0), state.launchRPMMin, state.launchRPMMax)
  local msg = isTr
    and string.format("2-Step Kalkış Devri: %d RPM", cfg.launchRPM)
    or string.format("2-Step Launch RPM: %d RPM", cfg.launchRPM)
  return true, msg, "powerGauge05"
end

function M.setLaunchRPM(state, cfg, rpm, isTr)
  if not state or not cfg or type(rpm) ~= "number" then return false, nil, nil end
  cfg.launchRPM = clampVal(floor((rpm + 125) / 250) * 250, state.launchRPMMin, state.launchRPMMax)
  local msg = isTr
    and string.format("2-Step Kalkış Devri: %d RPM", cfg.launchRPM)
    or string.format("2-Step Launch RPM: %d RPM", cfg.launchRPM)
  return true, msg, "powerGauge05"
end

function M.setManualHold(state, device, held)
  if not state or not device then return false end
  state.manualHoldActive = held == true
  if state.manualHoldActive then
    if state.hasTurbo then
      setNativeControllersSuppressed(state, true)
    end
    -- Rolling lock RPM is captured in updateGFX only once driver throttle exceeds the 20% deadzone
    state.rollingLockAV = nil
  else
    state.rollingLockAV = nil
    if state.sparkCutArmed or state.sparkCutLatched then
      device.ignitionCutTime = 0
    end
    state.sparkCutArmed = false
    state.sparkCutLatched = false
    restoreWastegateOffset(state, device)
    if not state.isEnabled and not state.launchEnabled then
      setNativeControllersSuppressed(state, false)
      if device.setAntilagCoef then device:setAntilagCoef(0) end
      state.currentCoef = 0
      state.targetBoostPSI = 0
    end
  end
  return true
end

function M.onReset(state, cfg, device)
  if not state then return end
  state.armTimer = 0
  state.disarmTimer = 0
  state.continuousTimer = 0
  state.cooldownTimer = 0
  state.shiftAlsTimer = 0
  state.bangTimer = 0
  state.dieselSmokeTimer = 0
  state.doubleBangPending = false
  state.flameBurstCount = 0
  state.smokeBurstCount = 0
  state.sparkCutArmed = false
  state.sparkCutLatched = false
  state.sparkCutJustFired = false
  state.rollingLockAV = nil
  state.manualHoldActive = false

  restoreWastegateOffset(state, device)
  state.pid:reset()
  state.antilagCoefSmoother:reset()
  state.currentCoef = 0
  state.targetBoostPSI = 0

  if state.isEnabled and state.hasTurbo then
    state.isArmed = M.getActiveMode(state, cfg).alwaysArmed
    state.currentState = state.isArmed and "armed" or "standby"
  else
    state.isArmed = false
    state.currentState = state.hasTurbo and "off" or "noturbo"
  end

  state.needsPostResetSync = true
end

-- ============================================================================
-- Exhaust Audio, Flame & Diesel Soot Emitters
-- ============================================================================

local function emitDieselSootStream(state, device, intensity)
  local thermals = device and device.thermals
  if not thermals or not thermals.exhaustEndNodes or #thermals.exhaustEndNodes == 0 then return end
  if not obj or not obj.addParticleByNodesRelative then return end

  local airspeed = (electrics and electrics.values and electrics.values.airspeed) or 0
  local lightSmoke = airspeed < 10 and 40 or 41
  local heavySmoke = airspeed < 10 and 42 or 43
  local emitted = false

  for _, n in ipairs(thermals.exhaustEndNodes) do
    if n.finish and n.start and not (obj.inWater and obj:inWater(n.finish)) then
      if intensity <= 1 then
        obj:addParticleByNodesRelative(n.finish, n.start, -6, lightSmoke, 0, 1)
      elseif intensity == 2 then
        obj:addParticleByNodesRelative(n.finish, n.start, -8, heavySmoke, 0, 1)
        obj:addParticleByNodesRelative(n.finish, n.start, -6, lightSmoke, 0, 1)
      else
        obj:addParticleByNodesRelative(n.finish, n.start, -11, heavySmoke, 0, 1)
        obj:addParticleByNodesRelative(n.finish, n.start, -7, heavySmoke, 0, 1)
        obj:addParticleByNodesRelative(n.finish, n.start, -9, lightSmoke, 0, 1)
      end
      emitted = true
    end
  end

  if emitted then
    state.smokeBurstCount = state.smokeBurstCount + 1
  end
end

local function triggerExhaustBang(state, device, intensity, isShift, volumeScale)
  local thermals = device and device.thermals
  if not thermals or not thermals.exhaustEndNodes or #thermals.exhaustEndNodes == 0 then return end
  if not obj then return end

  local endNodes = thermals.exhaustEndNodes
  local airspeed = (electrics and electrics.values and electrics.values.airspeed) or 0
  local lightSmoke = airspeed < 10 and 40 or 41
  local heavySmoke = airspeed < 10 and 42 or 43
  local graySmoke = airspeed < 10 and 44 or 45

  if state.isDiesel then
    -- Diesel engines NEVER shoot flames: emit dense black diesel smoke + muffled hardcut/popcorn bark
    local sample = state.sounds.multi
    local baseVol = state.sounds.baseMultiVol or 0.85
    local emittedSmoke = false

    for _, n in ipairs(endNodes) do
      if n.finish and not (obj.inWater and obj:inWater(n.finish)) then
        if obj.playSFXOnceCT then
          local muffling = n.afterFireMufflingCoef or 0.6
          local color = clampVal(0.85 - muffling * 0.55, 0.25, 0.85)
          local vol = clampVal((n.afterFireVolumeCoef or 1.0) * baseVol * (volumeScale or 1.0) * 0.72, 0.18, 1.05)
          local pitch = 0.72 + random() * 0.14
          obj:playSFXOnceCT(sample, n.finish, vol, pitch, color, 0)
        end

        if obj.addParticleByNodesRelative and n.start and intensity >= 1 then
          if intensity == 1 then
            obj:addParticleByNodesRelative(n.finish, n.start, -6, lightSmoke, 0, 1)
            obj:addParticleByNodesRelative(n.finish, n.start, -9, heavySmoke, 0, 1)
          elseif intensity == 2 then
            obj:addParticleByNodesRelative(n.finish, n.start, -7, heavySmoke, 0, 1)
            obj:addParticleByNodesRelative(n.finish, n.start, -12, heavySmoke, 0, 1)
            obj:addParticleByNodesRelative(n.finish, n.start, -10, lightSmoke, 0, 1)
          else
            obj:addParticleByNodesRelative(n.finish, n.start, -6, heavySmoke, 0, 1)
            obj:addParticleByNodesRelative(n.finish, n.start, -10, heavySmoke, 0, 1)
            obj:addParticleByNodesRelative(n.finish, n.start, -15, heavySmoke, 0, 1)
            obj:addParticleByNodesRelative(n.finish, n.start, -12, lightSmoke, 0, 1)
            obj:addParticleByNodesRelative(n.finish, n.start, -4, graySmoke, 0, 1)
          end
          emittedSmoke = true
        end
      end
    end

    if emittedSmoke then
      state.smokeBurstCount = state.smokeBurstCount + 1
    end
    return
  end

  -- Gasoline / Petrol engines: authentic gunshot/pop + tailpipe flames scaled to intensity
  local sample = isShift and state.sounds.shift or (intensity >= 2 and state.sounds.single or state.sounds.multi)
  local baseVol = isShift and state.sounds.baseShiftVol or state.sounds.baseSingleVol
  local emittedFlame = false

  for _, n in ipairs(endNodes) do
    if n.finish and not (obj.inWater and obj:inWater(n.finish)) then
      if obj.playSFXOnceCT then
        local muffling = n.afterFireMufflingCoef or 0.5
        local color = clampVal(1.0 - muffling * 0.65, 0.35, 1.0)
        local vol = clampVal((n.afterFireVolumeCoef or 1.0) * baseVol * (volumeScale or 1.0), 0.25, 1.5)
        local pitch = 0.90 + random() * 0.22
        obj:playSFXOnceCT(sample, n.finish, vol, pitch, color, 0)
      end

      if obj.addParticleByNodesRelative and n.start and intensity >= 1 then
        if intensity == 1 then
          if random() < 0.65 then
            obj:addParticleByNodesRelative(n.finish, n.start, -11, 62, 0, 1)
            obj:addParticleByNodesRelative(n.finish, n.start, -9, 64, 0, 1)
            emittedFlame = true
          end
        elseif intensity == 2 then
          obj:addParticleByNodesRelative(n.finish, n.start, -14, 61, 0, 1)
          obj:addParticleByNodesRelative(n.finish, n.start, -10, 62, 0, 1)
          obj:addParticleByNodesRelative(n.finish, n.start, -18, 63, 0, 1)
          obj:addParticleByNodesRelative(n.finish, n.start, -9, 64, 0, 1)
          obj:addParticleByNodesRelative(n.finish, n.start, -4, graySmoke, 0, 1)
          emittedFlame = true
        else
          obj:addParticleByNodesRelative(n.finish, n.start, -16, 61, 0, 1)
          obj:addParticleByNodesRelative(n.finish, n.start, -11, 62, 0, 1)
          obj:addParticleByNodesRelative(n.finish, n.start, -22, 63, 0, 1)
          obj:addParticleByNodesRelative(n.finish, n.start, -9, 64, 0, 1)
          obj:addParticleByNodesRelative(n.finish, n.start, -13, 65, 0, 1)
          obj:addParticleByNodesRelative(n.finish, n.start, -5, graySmoke, 0, 1)
          obj:addParticleByNodesRelative(n.finish, n.start, -3, graySmoke, 0, 1)
          emittedFlame = true
        end
      end
    end
  end

  if emittedFlame then
    state.flameBurstCount = state.flameBurstCount + 1
  end
end

-- ============================================================================
-- Live Wastegate & Target Boost Computation
-- ============================================================================

local function getLiveBaseWastegatePSI(state, device)
  local uvG = state.upvalues and state.upvalues.gfx
  if not state.wgOverrideActive then
    if device and device._ecuDesiredWgOffsetPSI ~= nil then
      state.externalWgOffsetPa = device._ecuDesiredWgOffsetPSI * PSI_TO_PA
    elseif uvG and uvG.wastegateOffset then
      local liveOff = getUpvalue(state.fnGFX, uvG.wastegateOffset.index)
      if type(liveOff) == "number" then
        state.externalWgOffsetPa = liveOff
      end
    end
  end

  local rawGearPSI = nil
  if uvG and uvG.wastegateStartPerGear then
    local wgStartPa = getUpvalue(state.fnGFX, uvG.wastegateStartPerGear.index)
    local wgRangePa = (uvG.wastegateRangePerGear and getUpvalue(state.fnGFX, uvG.wastegateRangePerGear.index)) or 0
    if type(wgStartPa) == "number" and wgStartPa > (1 * PSI_TO_PA) then
      rawGearPSI = (wgStartPa + (type(wgRangePa) == "number" and wgRangePa or 0) * 0.5) * PA_TO_PSI
    end
  end

  local wgPSI = state.maxWastegatePSI
  if rawGearPSI then
    wgPSI = max(rawGearPSI + (state.externalWgOffsetPa or 0) * PA_TO_PSI, 2.0)
  elseif not state.wgOverrideActive then
    local currentWgPa = state.upvalues.fixed and state.upvalues.fixed.wastegateTargetBoost
      and getUpvalue(state.fnFixed, state.upvalues.fixed.wastegateTargetBoost.index)
    if type(currentWgPa) == "number" and currentWgPa > (2 * PSI_TO_PA) then
      wgPSI = currentWgPa * PA_TO_PSI
    end
  elseif (state.lastBaseWgPSI or 0) > 2.0 then
    wgPSI = state.lastBaseWgPSI
  end

  if state.maxCurvePSI and state.maxCurvePSI > 4.0 then
    wgPSI = min(wgPSI, state.maxCurvePSI * 0.99)
  end
  state.lastBaseWgPSI = wgPSI
  return wgPSI, rawGearPSI
end

local function getTargetTurboAV(state, device, boostFraction)
  local wgPSI, rawGearPSI = getLiveBaseWastegatePSI(state, device)
  local targetPSI = clampVal(wgPSI * boostFraction, 0.0, wgPSI * 0.985)
  state.targetBoostPSI = targetPSI
  if targetPSI <= 0.05 then
    return 0, wgPSI, rawGearPSI
  end
  local targetRPM = findTurboRPMForPSI(state.turboTable, state.maxTurboRPM, targetPSI)
  return targetRPM * RPM_TO_AV, wgPSI, rawGearPSI
end

-- ============================================================================
-- 2000Hz Physics Step (Closed-Loop, Zero-Overshoot 2-Step & Rolling Spark Cut)
-- ============================================================================

function M.onPhysicsStep(state, device, dtPhys)
  if not state or not state.sparkCutArmed or not device then
    if state then state.sparkCutLatched = false end
    return
  end

  if device.isDisabled or device.isStalled or (device.ignitionCoef or 0) <= 0 then
    state.sparkCutLatched = false
    return
  end

  local engAV = device.outputAV1 or 0
  if state.sparkCutLatched then
    if engAV > (state.sparkCutTargetAV - state.sparkCutHysteresisAV) then
      if (device.ignitionCutTime or 0) < 0.015 then
        device:cutIgnition(0.025)
      end
    else
      state.sparkCutLatched = false
      state.sparkCutMinOnTimer = 0.012
      device.ignitionCutTime = 0
    end
  else
    state.sparkCutMinOnTimer = max(state.sparkCutMinOnTimer - dtPhys, 0)
    if engAV >= state.sparkCutTargetAV and state.sparkCutMinOnTimer <= 0 then
      state.sparkCutLatched = true
      state.sparkCutJustFired = true
      device:cutIgnition(0.025)
    end
  end
end

-- ============================================================================
-- Per-Frame Graphics Update (ALS Arming, PID Boost, Flames/Soot, Cooldown)
-- ============================================================================

function M.updateGFX(state, cfg, device, baseline, dt, isTr, notifyFn)
  if not state or not cfg or not device or dt <= 0 then return end

  if state.needsPostResetSync then
    state.needsPostResetSync = false
    if state.isEnabled or state.launchEnabled or state.manualHoldActive then
      if state.hasTurbo then
        setNativeControllersSuppressed(state, true)
      end
    end
  end

  if (state.isEnabled or state.launchEnabled or state.manualHoldActive) and #state.nativeAntilagControllers > 0 then
    setNativeControllersSuppressed(state, true)
  end

  local ev = (electrics and electrics.values) or {}
  local throttle = ev.throttle or 0
  -- Exact driver gas pedal [0..1] (immune to Arcade Reverse brake->throttle inversion & ECU pedal gamma)
  local driverThrottle = clampVal(
    ev.throttleOverride
      or (input and input.throttle)
      or (input and input.state and input.state.throttle and input.state.throttle.val)
      or 0,
    0, 1
  )
  local brake = max(ev.brake or 0, (input and input.brake) or 0)
  -- Read ONLY direct user clutch input (never electrics.values.clutch, which Clutch Assistant holds at 1 while stopped)
  local userClutch = max((input and input.clutch) or 0, (input and input.state and input.state.clutch and input.state.clutch.val) or 0)
  local parkingbrake = max(ev.parkingbrake or 0, (input and input.parkingbrake) or 0)
  local wheelSpeed = abs(ev.wheelspeed or 0)
  local groundSpeed
  if obj and obj.getVelocity then
    local vel = obj:getVelocity()
    groundSpeed = (type(vel) == "table" or type(vel) == "cdata") and vel.length and vel:length() or abs(ev.airspeed or wheelSpeed)
  else
    groundSpeed = abs(ev.airspeed or wheelSpeed)
  end
  local gearIndex = ev.gearIndex or 0

  local engineRunning = (not device.isDisabled) and (not device.isStalled) and ((device.ignitionCoef or 0) > 0) and (device.hasFuel ~= false)
  local engineAV = device.outputAV1 or 0
  local engineRPM = engineAV * AV_TO_RPM

  if state.hasTurbo then
    syncTurboCalibrationIfChanged(state, device, baseline, dt)
    local tc = device.turbocharger
    state.currentTurboRPM = (tc and tc.turboAV or 0) * AV_TO_RPM
    state.currentBoostPSI = ev.turboBoost or 0
  end

  if not engineRunning then
    state.sparkCutArmed = false
    state.sparkCutJustFired = false
    restoreWastegateOffset(state, device)
    if device.setAntilagCoef then device:setAntilagCoef(0) end
    state.currentCoef = 0
    state.targetBoostPSI = 0
    state.pid:reset()
    state.currentState = state.isEnabled and "standby" or (state.hasTurbo and "off" or "noturbo")
    state.prevThrottle = throttle
    state.prevGearIndex = gearIndex
    return
  end

  local mode = M.getActiveMode(state, cfg)

  -- Detect gear shift for Shift Anti-Lag (keeps turbo spooled through upshifts & fires shift bang)
  local gearChanged = (gearIndex ~= state.prevGearIndex) and (gearIndex > 0) and (state.prevGearIndex > 0)
  if state.isEnabled and mode.shiftAls and gearChanged and engineRPM > state.maxRPM * 0.42 then
    state.shiftAlsTimer = 0.28
    if state.hasTurbo then
      triggerExhaustBang(state, device, max(mode.flameIntensity, 2), true, mode.volumeMult * 1.1)
    end
  end
  if state.shiftAlsTimer > 0 then
    state.shiftAlsTimer = max(state.shiftAlsTimer - dt, 0)
  end

  -- Determine highest-priority active operating state:
  -- 1) Rolling Anti-Lag / Manual Hold [U]
  -- 2) Stationary 2-Step Launch Control [Shift+U]
  -- 3) Off-throttle / Braking / Shift Anti-Lag [Y / Shift+Y]
  local activeRole = "none"
  local desiredBoostFraction = 0
  local bangIntensity = 0
  local bangIntervalMin = 0.08
  local bangIntervalMax = 0.16
  local bangVolScale = 1.0
  local heatRate = 0
  local fuelRate = 0

  local isStationary = (groundSpeed <= (state.currentState == "launch" and 3.5 or 2.2))
  local launchHoldInput = (brake >= 0.15) or (parkingbrake >= 0.35) or (userClutch >= 0.35) or (gearIndex == 0)

  -- Priority 1: Manual / Rolling Hold [U]
  if state.manualHoldActive then
    local maxFrac = (groundSpeed > 3.0) and MAX_ROLLING_BOOST_FRAC or MAX_LAUNCH_BOOST_FRAC
    local boostFrac, normThr = computeThrottleBoostRatio(driverThrottle, maxFrac)

    if boostFrac > 0 then
      if groundSpeed > 3.0 then
        activeRole = "rolling"
        if not state.rollingLockAV then
          local minRollAV = max(state.idleRPM * 2.0, state.maxRPM * 0.28) * RPM_TO_AV
          local maxRollAV = state.maxRPM * 0.88 * RPM_TO_AV
          state.rollingLockAV = clampVal(engineAV, minRollAV, maxRollAV)
        end
        state.sparkCutTargetAV = state.rollingLockAV
        state.sparkCutHysteresisAV = 75 * RPM_TO_AV
        state.sparkCutArmed = true
      elseif isStationary then
        activeRole = "launch"
        state.rollingLockAV = nil
        state.sparkCutTargetAV = (cfg.launchRPM or 4000) * RPM_TO_AV
        state.sparkCutHysteresisAV = 150 * RPM_TO_AV
        state.sparkCutArmed = true
      else
        activeRole = "manual"
        state.rollingLockAV = nil
        state.sparkCutArmed = false
      end

      desiredBoostFraction = boostFrac
      bangIntensity = normThr < 0.35 and 1 or (normThr < 0.70 and 2 or 3)
      bangIntervalMin = 0.048 + (1.0 - normThr) * 0.055
      bangIntervalMax = 0.085 + (1.0 - normThr) * 0.085
      bangVolScale = 0.70 + 0.50 * normThr
      heatRate = 20.0 + 45.0 * normThr
      fuelRate = 4000.0 + 10000.0 * normThr
    else
      state.rollingLockAV = nil
      if state.sparkCutArmed or state.sparkCutLatched then
        device.ignitionCutTime = 0
      end
      state.sparkCutArmed = false
      state.sparkCutLatched = false
      activeRole = "standby"
    end

  -- Priority 2: Stationary 2-Step Launch Control [Shift+U]
  elseif state.launchEnabled and isStationary and launchHoldInput and driverThrottle > (THROTTLE_DEADZONE + 0.002) then
    local boostFrac, normThr = computeThrottleBoostRatio(driverThrottle, MAX_LAUNCH_BOOST_FRAC)
    activeRole = "launch"
    state.sparkCutTargetAV = (cfg.launchRPM or 4000) * RPM_TO_AV
    state.sparkCutHysteresisAV = 150 * RPM_TO_AV
    state.sparkCutArmed = true
    desiredBoostFraction = boostFrac
    bangIntensity = normThr < 0.35 and 1 or (normThr < 0.70 and 2 or 3)
    bangIntervalMin = 0.050 + (1.0 - normThr) * 0.055
    bangIntervalMax = 0.090 + (1.0 - normThr) * 0.085
    bangVolScale = 0.70 + 0.45 * normThr
    heatRate = 18.0 + 36.0 * normThr
    fuelRate = 3500.0 + 8000.0 * normThr

  -- Priority 3: Standard Decel / Braking / Shift Anti-Lag [Y / Shift+Y]
  else
    if state.sparkCutArmed or state.sparkCutLatched then
      device.ignitionCutTime = 0
    end
    state.sparkCutArmed = false
    state.sparkCutLatched = false

    if state.isEnabled and state.hasTurbo then
      local turboTemp = 0
      if device.thermals then
        turboTemp = (device.thermals.exhaustTemperature or 0) + (device.thermals.coolantTemperature or 0) + (device.thermals.oilTemperature or 0)
      end
      local thermalDanger = turboTemp >= (state.damageTempThreshold * 0.94)

      if state.cooldownTimer > 0 then
        state.cooldownTimer = max(state.cooldownTimer - dt, 0)
        state.continuousTimer = max(state.continuousTimer - dt * 4, 0)
        activeRole = "cooldown"
        if state.cooldownTimer <= 0 then
          state.isArmed = mode.alwaysArmed
        end
      elseif thermalDanger then
        state.cooldownTimer = mode.cooldownTime + 1.5
        activeRole = "cooldown"
        if notifyFn then
          notifyFn(
            isTr and "Anti-Lag: Yüksek turbo sıcaklığı — Kısa soğutma aktif" or "Anti-Lag: High turbo temperature — Brief cooldown active",
            "vehicle.universalEcu.alsThermal",
            "coolantTemp",
            2.5
          )
        end
      else
        local minActiveRPM = max(state.idleRPM * 1.65, state.maxRPM * mode.minRpmRatio)
        local armRPM = state.maxRPM * mode.armRpmRatio
        local disarmRPM = state.maxRPM * mode.disarmRpmRatio

        if mode.alwaysArmed then
          state.isArmed = true
        elseif not state.isArmed then
          if throttle >= mode.armThrottle and engineRPM >= armRPM then
            state.armTimer = state.armTimer + dt
            if state.armTimer >= mode.armTime then
              state.isArmed = true
              state.armTimer = 0
              state.disarmTimer = 0
            end
          else
            state.armTimer = max(state.armTimer - dt * 2, 0)
          end
        end

        if state.isArmed then
          local speedOk = (wheelSpeed >= mode.minWheelSpeed) or (state.shiftAlsTimer > 0)
          local rpmOk = (engineRPM >= minActiveRPM)
          local throttleLow = (throttle <= mode.maxActiveThrottle)
          local brakingHard = (brake >= mode.minActiveBrake)
          local shifting = (state.shiftAlsTimer > 0) or ((device.ignitionCutTime or 0) > 0)
          local liftOffJustHappened = (state.prevThrottle >= 0.45 and throttle <= mode.maxActiveThrottle)

          if speedOk and rpmOk and (throttleLow or brakingHard or shifting) then
            activeRole = "als"
            desiredBoostFraction = mode.boostRatio
            bangIntensity = mode.flameIntensity
            bangIntervalMin = mode.bangIntervalMin
            bangIntervalMax = mode.bangIntervalMax
            bangVolScale = mode.volumeMult
            heatRate = mode.heatRate
            fuelRate = mode.fuelRate

            if liftOffJustHappened and mode.liftCutTime > 0 then
              device:cutIgnition(mode.liftCutTime)
              triggerExhaustBang(state, device, mode.flameIntensity, false, mode.volumeMult * 1.1)
              state.bangTimer = bangIntervalMin * 1.2
            end

            state.continuousTimer = state.continuousTimer + dt
            if state.continuousTimer >= mode.maxContinuousTime then
              state.cooldownTimer = mode.cooldownTime
              activeRole = "cooldown"
              if notifyFn then
                notifyFn(
                  isTr and "Anti-Lag: Termal koruma — Kısa soğutma molası" or "Anti-Lag: Thermal protection — Brief cooldown pause",
                  "vehicle.universalEcu.alsThermal",
                  "coolantTemp",
                  2.0
                )
              end
            end
          else
            state.continuousTimer = max(state.continuousTimer - dt * 3.0, 0)
            activeRole = "armed"

            if not mode.alwaysArmed then
              if throttle < mode.disarmThrottle and engineRPM < disarmRPM then
                state.disarmTimer = state.disarmTimer + dt
                if state.disarmTimer >= mode.disarmTime then
                  state.isArmed = false
                  state.disarmTimer = 0
                end
              else
                state.disarmTimer = 0
              end
            end
          end
        else
          state.continuousTimer = max(state.continuousTimer - dt * 3.5, 0)
          activeRole = "standby"
        end
      end
    else
      state.continuousTimer = max(state.continuousTimer - dt * 4.0, 0)
      activeRole = state.hasTurbo and "off" or "noturbo"
    end
  end

  -- Open-clutch launch assist while holding stationary 2-Step Launch
  if activeRole == "launch" and isStationary and electrics and electrics.values then
    if electrics.values.clutchRatio1 ~= nil then electrics.values.clutchRatio1 = 0 end
    if electrics.values.clutchRatio2 ~= nil then electrics.values.clutchRatio2 = 0 end
    if electrics.values.clutchRatio ~= nil then electrics.values.clutchRatio = 0 end
  end

  local anyAlsFiring = (activeRole == "als" or activeRole == "launch" or activeRole == "rolling" or activeRole == "manual")
  local isThrottleMapped = (activeRole == "launch" or activeRole == "rolling" or activeRole == "manual")

  if anyAlsFiring and state.hasTurbo then
    -- Keep BeamNG's BOV closed during ALS / 2-Step / Rolling / Manual spool
    device.revLimiterWasActiveTimer = 0

    local targetAV, baseWgPSI, rawGearPSI = getTargetTurboAV(state, device, desiredBoostFraction)
    local curTurboAV = (device.turbocharger and device.turbocharger.turboAV) or 0

    -- Dynamic partial-throttle wastegate cap (prevents natural exhaust overshoot at partial pedal)
    if isThrottleMapped and desiredBoostFraction < 0.94 and rawGearPSI and device.turbocharger and type(device.turbocharger.setWastegateOffset) == "function" then
      local wgCapPSI = min(baseWgPSI, state.targetBoostPSI + 0.25)
      device.turbocharger.setWastegateOffset(wgCapPSI - rawGearPSI)
      state.wgOverrideActive = true
      device._alsWgOverrideActive = true
    else
      restoreWastegateOffset(state, device)
    end

    -- Exact analytical feedforward + closed-loop PID trim
    local uvF = state.upvalues.fixed
    local liveWgFactor = (uvF and uvF.wastegateFactor and getUpvalue(state.fnFixed, uvF.wastegateFactor.index)) or 1.0
    local liveWearFric = (uvF and uvF.wearFrictionCoef and getUpvalue(state.fnFixed, uvF.wearFrictionCoef.index)) or 1.0
    local liveDmgFric = (uvF and uvF.damageFrictionCoef and getUpvalue(state.fnFixed, uvF.damageFrictionCoef.index)) or 1.0
    local liveDmgExh = (uvF and uvF.damageExhaustPowerCoef and getUpvalue(state.fnFixed, uvF.damageExhaustPowerCoef.index)) or 1.0
    local liveExhStep = (uvF and uvF.exhaustPower and getUpvalue(state.fnFixed, uvF.exhaustPower.index)) or 0
    local fixedDt = max(device.fixedStepTime or 0.01, 1e-4)
    local liveExhPower = max(liveExhStep / fixedDt, 0)

    local steadyDrag = (targetAV * targetAV * state.backPressureCoef) + (state.frictionCoef * liveWearFric * liveDmgFric)
    local effWg = clampVal(liveWgFactor, 0.25, 1.0)
    local neededTotalPower = steadyDrag / effWg
    local neededAntilagPower = max(neededTotalPower - liveExhPower, 0)
    local denom = max((state.activeAntilagMaxPower or 1) * max(liveDmgExh, 0.1), 1)
    local ffCoef = clampVal(neededAntilagPower / denom, 0.0, 1.0)

    if state.isDiesel then
      device.instantAfterFireFuel = 0
      device.sustainedAfterFireFuel = 0
      device.shiftAfterFireFuel = 0
      device.continuousAfterFireFuel = 0
    end

    local trimCoef = state.pid:get(curTurboAV, targetAV, dt)
    local floorCoef = (activeRole == "als") and 0.04 or 0.0
    local rawCoef = clampVal(ffCoef + trimCoef, floorCoef, 1.0)

    local smoothedCoef = clampVal(state.antilagCoefSmoother:getUncapped(rawCoef, dt), 0, 1)
    if device.setAntilagCoef then device:setAntilagCoef(smoothedCoef) end
    state.currentCoef = smoothedCoef

    if smoothedCoef > 0.05 then
      if device.thermals and device.thermals.exhaustTemperature then
        local maxSafeExhTemp = max(state.damageTempThreshold - 240, 620)
        if device.thermals.exhaustTemperature < maxSafeExhTemp then
          device.thermals.exhaustTemperature = device.thermals.exhaustTemperature + heatRate * smoothedCoef * dt
        end
      end
      if fuelRate > 0 and device.spentEnergy ~= nil then
        device.spentEnergy = device.spentEnergy + fuelRate * smoothedCoef * dt
      end
    end
  else
    restoreWastegateOffset(state, device)
    local smoothedCoef = state.antilagCoefSmoother:getUncapped(0, dt)
    if smoothedCoef < 0.01 then smoothedCoef = 0 end
    if device.setAntilagCoef then device:setAntilagCoef(smoothedCoef) end
    state.currentCoef = smoothedCoef
    if smoothedCoef == 0 then
      state.targetBoostPSI = 0
      state.pid:reset()
    end
  end

  -- Synchronized Exhaust Bangs/Flames (Gasoline) or Thick Black Diesel Soot Smoke (Diesel)
  if anyAlsFiring then
    state.bangTimer = max(state.bangTimer - dt, 0)
    state.dieselSmokeTimer = max(state.dieselSmokeTimer - dt, 0)

    if state.isDiesel and state.dieselSmokeTimer <= 0 and (state.currentCoef > 0.03 or desiredBoostFraction > 0.05) then
      emitDieselSootStream(state, device, bangIntensity)
      state.dieselSmokeTimer = (bangIntensity >= 3) and 0.055 or ((bangIntensity == 2) and 0.075 or 0.105)
    end

    if state.doubleBangPending then
      state.doubleBangTimer = state.doubleBangTimer - dt
      if state.doubleBangTimer <= 0 then
        state.doubleBangPending = false
        if state.hasTurbo or activeRole == "launch" or activeRole == "rolling" then
          triggerExhaustBang(state, device, bangIntensity, false, bangVolScale * 0.85)
        end
      end
    end

    local shouldFireBang = false
    if (activeRole == "launch" or activeRole == "rolling") and state.sparkCutJustFired then
      state.sparkCutJustFired = false
      if state.bangTimer <= 0 then
        shouldFireBang = true
      end
    elseif (activeRole == "launch" or activeRole == "rolling") and state.bangTimer <= 0 and state.currentCoef > 0.05 then
      shouldFireBang = true
    elseif (activeRole == "als" or activeRole == "manual") and state.bangTimer <= 0 and state.currentCoef > 0.04 then
      shouldFireBang = true
    end

    if shouldFireBang then
      local rpmFactor = clampVal(engineRPM / max(state.maxRPM, 1000), 0.3, 1.0)
      local vol = bangVolScale * (0.75 + 0.30 * rpmFactor)
      if state.hasTurbo or activeRole == "launch" or activeRole == "rolling" then
        triggerExhaustBang(state, device, bangIntensity, false, vol)
      end

      local speedScale = 1.25 - 0.45 * rpmFactor
      state.bangTimer = (bangIntervalMin + random() * (bangIntervalMax - bangIntervalMin)) * speedScale

      if bangIntensity >= 2 and random() < (bangIntensity == 3 and 0.38 or 0.18) then
        state.doubleBangPending = true
        state.doubleBangTimer = 0.025 + random() * 0.025
      end
    end
  else
    state.bangTimer = 0
    state.dieselSmokeTimer = 0
    state.doubleBangPending = false
    state.sparkCutJustFired = false
  end

  if activeRole == "als" then
    state.currentState = "active"
  elseif activeRole == "none" then
    state.currentState = state.isEnabled and "standby" or (state.hasTurbo and "off" or "noturbo")
  else
    state.currentState = activeRole
  end

  state.prevThrottle = throttle
  state.prevGearIndex = gearIndex
end

-- Export clean UI & telemetry payload (embedded natively inside UniversalEcuState & UniversalEcuTelemetry)
function M.buildPayload(state, cfg, device)
  if not state or not cfg then return nil end
  local mode = M.getActiveMode(state, cfg)
  local ev = (electrics and electrics.values) or {}
  local exhaustTemp = 0
  local turboTemp = 0
  if device and device.thermals then
    exhaustTemp = device.thermals.exhaustTemperature or 0
    turboTemp = exhaustTemp + (device.thermals.coolantTemperature or 0) + (device.thermals.oilTemperature or 0)
  end

  return {
    hasCombustion = true,
    hasTurbo = state.hasTurbo == true,
    isDiesel = state.isDiesel == true,
    throttleDeadzone = THROTTLE_DEADZONE,
    flameBurstCount = state.flameBurstCount or 0,
    smokeBurstCount = state.smokeBurstCount or 0,
    isEnabled = state.isEnabled == true,
    mode = state.isEnabled and (cfg.selectedMode or "sport") or "off",
    modeLabel = mode.shortLabel,
    selectedMode = cfg.selectedMode or "sport",
    state = state.currentState or "off",
    launchEnabled = state.launchEnabled == true,
    launchRPM = cfg.launchRPM or 4000,
    launchRPMMin = state.launchRPMMin or 1500,
    launchRPMMax = state.launchRPMMax or 7000,
    manualHold = state.manualHoldActive == true,
    rollingRPM = state.rollingLockAV and floor(state.rollingLockAV * AV_TO_RPM) or 0,
    boostPSI = ev.turboBoost or state.currentBoostPSI or 0,
    maxBoostPSI = state.maxWastegatePSI or ev.turboBoostMax or 0,
    targetBoostPSI = state.targetBoostPSI or 0,
    turboRPM = state.currentTurboRPM or 0,
    exhaustTemp = exhaustTemp,
    turboTemp = turboTemp,
    damageTemp = state.damageTempThreshold or 1000,
    antilagCoef = state.currentCoef or 0,
    cooldownRemaining = state.cooldownTimer or 0,
    thermalLoad = clampVal((state.continuousTimer or 0) / max(mode.maxContinuousTime or 30, 1), 0, 1)
  }
end

-- Export standard electrics channels for telemetry & gauges
function M.exportElectrics(state, cfg)
  if not state or not cfg or not electrics or not electrics.values then return end
  electrics.values.alsActive = (state.currentCoef or 0) > 0.02
  electrics.values.alsState = state.currentState or "off"
  electrics.values.alsMode = state.isEnabled and (cfg.selectedMode or "sport") or "off"
  electrics.values.alsLaunchEnabled = state.launchEnabled == true
  electrics.values.alsBoostTarget = state.targetBoostPSI or 0
end

return M
