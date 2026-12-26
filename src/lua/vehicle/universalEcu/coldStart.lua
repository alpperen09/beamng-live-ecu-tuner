-- Universal ECU Tuning System v1.0 - Realistic Cold Start Simulation
-- Drives BeamNG's real idleAVOverwrite, maxIdleThrottleOverwrite, starter crank time,
-- cold oil viscosity friction, idle roughness, catalyst light-off exhaust bark,
-- cold condensation vapor particles, rich cold fueling, and optional cold rev/boost guard.

local M = {}

local max = math.max
local min = math.min
local abs = math.abs
local floor = math.floor

local RPM_TO_AV = 0.104719755
local AV_TO_RPM = 9.549296596425384

local function clampVal(x, lo, hi)
  if x < lo then return lo end
  if x > hi then return hi end
  return x
end

local function round1(x)
  return floor(x * 10 + 0.5) * 0.1
end

function M.defaultConfig()
  return {
    enabled = true,
    startColdOnSpawn = false,    -- If true, cools engine to ambient automatically on spawn/reset
    ambientMode = "auto",        -- "auto" (map temp) | "mild" (16C) | "chilly" (4C) | "freezing" (-10C)
    coldProtection = true,       -- Soft boost & RPM cap until oil warms past ~60C
    loudCatWarmup = true         -- Authentic 18-25s high-idle catalyst heating exhaust bark
  }
end

function M.sanitizeConfig(raw)
  local def = M.defaultConfig()
  if type(raw) ~= "table" then return def end
  local amb = raw.ambientMode
  if amb ~= "auto" and amb ~= "mild" and amb ~= "chilly" and amb ~= "freezing" then
    amb = def.ambientMode
  end
  return {
    enabled = raw.enabled == nil and def.enabled or (raw.enabled == true),
    startColdOnSpawn = raw.startColdOnSpawn == true,
    ambientMode = amb,
    coldProtection = raw.coldProtection == nil and def.coldProtection or (raw.coldProtection == true),
    loudCatWarmup = raw.loudCatWarmup == nil and def.loudCatWarmup or (raw.loudCatWarmup == true)
  }
end

function M.newState(baseline)
  return {
    phase = "warm",              -- "off_cold" | "cranking" | "flare" | "cat_warmup" | "warming" | "warm"
    coldFactor = 0.0,            -- 0.0 (warm >= 65C) .. 1.0 (freezing <= -5C)
    timeSinceStart = 999,
    wasRunning = true,
    targetIdleRPM = 0,
    barkFrac = 0.0,              -- 0..1 catalyst light-off exhaust bark passed to exhaustValve
    coldFrictionMult = 1.0,      -- oil viscosity drag
    coldRoughnessMult = 1.0,     -- cold idle lopey roughness
    coldFuelMult = 1.0,          -- cold enrichment multiplier
    coldBoostDerateFrac = 0.0,   -- optional cold-engine boost cap
    coldRevLimitRPM = nil,       -- optional soft redline while freezing cold
    coldStumbleChance = 0.0,     -- freezing cold startup stumble chance (clears cleanly when warm)
    condensationTick = 0,
    ambientTempC = 20.0,
    baseStarterKillTime = (baseline and baseline.starterThrottleKillTime) or 0.5
  }
end

function M.resolveAmbientTempC(cfg)
  if cfg.ambientMode == "mild" then return 16.0 end
  if cfg.ambientMode == "chilly" then return 4.0 end
  if cfg.ambientMode == "freezing" then return -10.0 end
  if obj and obj.getEnvTemperature then
    return clampVal((obj:getEnvTemperature() or 293.15) - 273.15, -25.0, 45.0)
  end
  return 18.0
end

-- Trigger a true realistic cold soak: drops real BeamNG thermal temperatures to ambient
-- and optionally stops engine so the player experiences authentic cold cranking + startup flare!
function M.triggerColdSoak(state, device, baseline, coldCfg, fuelProfile, stopEngine)
  if not state or not device then return false end
  local cfg = M.sanitizeConfig(coldCfg)
  local ambC = M.resolveAmbientTempC(cfg)
  state.ambientTempC = ambC

  if device.thermals then
    device.thermals.engineBlockTemperature = ambC
    device.thermals.cylinderWallTemperature = ambC
    device.thermals.oilTemperature = ambC
    if device.thermals.coolantTemperature ~= nil then
      device.thermals.coolantTemperature = ambC
    end
    device.thermals.exhaustTemperature = ambC
  end

  state.timeSinceStart = 0
  state.phase = "off_cold"
  state.wasRunning = false

  -- Scale starter cranking duration realistically by ambient temp + diesel + fuel volatility (e.g. E85!)
  local coldDepth = clampVal((20 - ambC) / 35, 0, 1.2)
  local fuelPen = (fuelProfile and fuelProfile.coldCrankPenalty) or 0
  local dieselMult = (baseline and baseline.isDiesel) and 1.35 or 1.0
  device.starterThrottleKillTime = clampVal(state.baseStarterKillTime * (1.0 + coldDepth * 1.6 + max(fuelPen, 0) * coldDepth * 1.4) * dieselMult, 0.4, 3.2)

  -- If stopEngine requested (UI "Trigger Cold Start" button), shut engine off and re-crank cleanly!
  if stopEngine and electrics and electrics.setIgnitionLevel then
    device.outputAV1 = 0
    electrics.setIgnitionLevel(1)
    if device.setIgnition then
      device:setIgnition(0)
    end
  end
  return true
end

-- Update cold-start physics every GFX tick
function M.updateGFX(state, device, baseline, coldCfg, fuelProfile, dt)
  if not state or not device or not baseline then return end
  local cfg = M.sanitizeConfig(coldCfg)
  local dtSafe = min(max(dt or 0.016, 1e-4), 0.1)

  state.ambientTempC = M.resolveAmbientTempC(cfg)

  if not cfg.enabled or not baseline.thermalsEnabled or not device.thermals then
    state.phase = "warm"
    state.coldFactor = 0.0
    state.barkFrac = 0.0
    state.coldFrictionMult = 1.0
    state.coldRoughnessMult = 1.0
    state.coldFuelMult = 1.0
    state.coldBoostDerateFrac = 0.0
    state.coldRevLimitRPM = nil
    state.coldStumbleChance = 0.0
    state.targetIdleRPM = baseline.idleRPM
    device.idleAVOverwrite = 0
    device.maxIdleThrottleOverwrite = 0
    return
  end

  local thermals = device.thermals
  local coolantT = thermals.coolantTemperature or thermals.oilTemperature or 80
  local oilT = thermals.oilTemperature or 80
  local cylT = thermals.cylinderWallTemperature or 80
  local exhT = thermals.exhaustTemperature or 80
  local rpm = abs((device.outputAV1 or 0) * AV_TO_RPM)
  local cranking = (device.starterEngagedCoef or 0) > 0
  local running = (not device.isDisabled) and (not device.isStalled) and (device.ignitionCoef or 0) > 0 and rpm > max(baseline.idleRPM * 0.45, 250)

  -- Detect fresh engine startup transition!
  if running and not state.wasRunning then
    state.timeSinceStart = 0
  end
  state.wasRunning = running
  if running then
    state.timeSinceStart = state.timeSinceStart + dtSafe
  end

  -- Coldness factor: 0.0 at >= 68C oil/coolant, 1.0 at <= -5C
  local refTemp = min(coolantT, oilT)
  local coldFactor = clampVal((68.0 - refTemp) / 73.0, 0.0, 1.0)
  state.coldFactor = round1(coldFactor * 100) * 0.01

  -- Keep starter cranking time dynamically matched to actual block temperature & fuel volatility
  local blockCold = clampVal((20.0 - (thermals.engineBlockTemperature or 20)) / 35.0, 0, 1.2)
  local fuelPen = (fuelProfile and fuelProfile.coldCrankPenalty) or 0
  local dieselMult = baseline.isDiesel and 1.35 or 1.0
  device.starterThrottleKillTime = clampVal(state.baseStarterKillTime * (1.0 + blockCold * 1.5 + max(fuelPen, 0) * blockCold * 1.2) * dieselMult, 0.4, 3.0)

  -- Warm engine: zero intervention!
  if coldFactor <= 0.02 then
    state.phase = "warm"
    state.barkFrac = 0.0
    state.coldFrictionMult = 1.0
    state.coldRoughnessMult = 1.0
    state.coldFuelMult = 1.0
    state.coldBoostDerateFrac = 0.0
    state.coldRevLimitRPM = nil
    state.coldStumbleChance = 0.0
    state.targetIdleRPM = baseline.idleRPM
    device.idleAVOverwrite = 0
    device.maxIdleThrottleOverwrite = 0
    return
  end

  -- Engine currently off or cranking while cold
  if not running then
    state.phase = cranking and "cranking" or "off_cold"
    state.barkFrac = 0.0
    state.coldFrictionMult = 1.0 + coldFactor * 0.28
    state.coldRoughnessMult = 1.0 + coldFactor * 1.4
    state.coldFuelMult = 1.0 + coldFactor * 0.18
    state.coldBoostDerateFrac = 0.0
    state.coldRevLimitRPM = nil
    state.coldStumbleChance = 0.0
    state.targetIdleRPM = baseline.idleRPM
    device.idleAVOverwrite = 0
    device.maxIdleThrottleOverwrite = 0
    return
  end

  -- Running cold engine: determine active warm-up phase
  local baseIdle = baseline.idleRPM or 800
  local idleBoostRatio = 0.0
  local barkFrac = 0.0

  if state.timeSinceStart <= 2.4 and coldFactor > 0.22 then
    -- Phase 1: Authentic startup RPM flare (e.g., 1350-1600 RPM on petrol, 1050-1200 on diesel)
    state.phase = "flare"
    local flareDecay = 1.0 - clampVal((state.timeSinceStart - 0.8) / 1.6, 0, 1)
    local peakFlare = baseline.isDiesel and (0.28 + coldFactor * 0.14) or (0.42 + coldFactor * 0.22)
    idleBoostRatio = peakFlare * (0.55 + 0.45 * flareDecay)
    barkFrac = cfg.loudCatWarmup and clampVal(coldFactor * 1.15, 0, 1) or 0
  elseif state.timeSinceStart <= 24.0 and coolantT < 54.0 and coldFactor > 0.18 then
    -- Phase 2: Catalyst light-off high idle + loud retarded-timing exhaust bark that settles down!
    state.phase = "cat_warmup"
    local catProgress = clampVal((state.timeSinceStart - 2.4) / 21.6, 0, 1)
    local catWeight = 1.0 - catProgress * 0.65
    idleBoostRatio = (baseline.isDiesel and 0.18 or 0.30) * coldFactor * catWeight
    barkFrac = cfg.loudCatWarmup and clampVal(coldFactor * (1.0 - catProgress * 0.85), 0, 1) or 0
  else
    -- Phase 3: Normal warm-up (gentle elevated idle until coolant/oil reach operating temp)
    state.phase = "warming"
    idleBoostRatio = (baseline.isDiesel and 0.10 or 0.16) * coldFactor
    barkFrac = 0.0
  end

  local desiredIdleRPM = floor(baseIdle * (1.0 + idleBoostRatio) + 0.5)
  state.targetIdleRPM = desiredIdleRPM
  state.barkFrac = round1(barkFrac * 100) * 0.01

  -- Drive BeamNG's REAL native idle controller (combustionEngine.lua:712-713)!
  device.idleAVOverwrite = desiredIdleRPM * RPM_TO_AV
  device.maxIdleThrottleOverwrite = clampVal(max(baseline.maxIdleThrottle or 0.15, 0.20 + idleBoostRatio * 0.45), 0.15, 0.55)

  -- Real cold physics: oil viscosity friction, cold idle lopey roughness, rich cold fuel trim
  state.coldFrictionMult = 1.0 + coldFactor * coldFactor * 0.26 + coldFactor * 0.06
  state.coldRoughnessMult = 1.0 + coldFactor * 1.55 + (state.phase == "flare" and 0.45 or 0)
  state.coldFuelMult = 1.0 + coldFactor * 0.18 + (state.phase == "cat_warmup" and 0.06 or 0)

  -- Freezing-cold initial combustion stumble (below 5C & cylinder wall < 30C, magnified on E85!)
  if cylT < 30.0 and refTemp < 5.0 and state.timeSinceStart < 14.0 then
    local stumbleSev = clampVal((30.0 - cylT) / 40.0, 0, 1) * (1.0 + max(fuelPen, 0))
    state.coldStumbleChance = clampVal(stumbleSev * 0.045, 0, 0.09)
  else
    state.coldStumbleChance = 0.0
  end

  -- Cold condensation exhaust steam vapor particles at tailpipes when exhaust is still cool
  if obj and obj.addParticleByNodesRelative and exhT < 135.0 and thermals.exhaustEndNodes then
    local airspeed = (electrics and electrics.values and electrics.values.airspeed) or 0
    state.condensationTick = state.condensationTick + dtSafe * (2.5 + coldFactor * 5.0)
    if state.condensationTick >= 1.0 then
      state.condensationTick = 0
      local pType = airspeed < 10 and 46 or 47
      for _, n in ipairs(thermals.exhaustEndNodes) do
        if not (obj.inWater and obj:inWater(n.finish)) then
          obj:addParticleByNodesRelative(n.finish, n.start, -1.5, pType, 0, 1)
        end
      end
    end
  end

  -- Optional Cold Engine Protection (dynamic soft redline & boost limit while oil < 58C)
  if cfg.coldProtection and oilT < 58.0 then
    local oilColdFrac = clampVal((58.0 - oilT) / 48.0, 0, 1)
    state.coldBoostDerateFrac = clampVal(oilColdFrac * 0.50, 0, 0.50)
    -- Soft RPM guard scales smoothly from ~66% redline when freezing up to 100% by 58C oil
    local safeRpmFrac = 1.0 - oilColdFrac * 0.34
    state.coldRevLimitRPM = max(baseIdle + 1400, floor((device.maxRPM or baseline.maxRPM) * safeRpmFrac))
  else
    state.coldBoostDerateFrac = 0.0
    state.coldRevLimitRPM = nil
  end
end

return M
