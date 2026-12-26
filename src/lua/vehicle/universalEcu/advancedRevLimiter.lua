-- Universal ECU Tuning System v1.0 - Advanced Rev Limiter (Customizable Cut & Sound)
-- Replaces combustionEngine.applyRevLimiter with real 2000Hz physics cut profiles
-- and drives real BeamNG FMOD exhaust tailpipe acoustics, limiter EQ/muffling,
-- ignition-cut bangs, and exhaust flame bursts.

local M = {}

local max = math.max
local min = math.min
local abs = math.abs
local floor = math.floor
local random = math.random

local RPM_TO_AV = 0.104719755
local AV_TO_RPM = 9.549296596425384

local function clampVal(x, lo, hi)
  if x < lo then return lo end
  if x > hi then return hi end
  return x
end

-- Real built-in BeamNG v0.40 FMOD Afterfire sound banks (verified against content/vehicles/*.zip)
M.SOUND_BANKS = {
  auto = nil, -- auto-selected from engine character
  motorsport_i4 = {
    single = "event:>Vehicle>Afterfire>i4_motorsport_01>single",
    multi = "event:>Vehicle>Afterfire>i4_motorsport_01>multi"
  },
  inline5 = {
    single = "event:>Vehicle>Afterfire>i5_01>single",
    multi = "event:>Vehicle>Afterfire>i5_01>multi"
  },
  inline6 = {
    single = "event:>Vehicle>Afterfire>i6_01>single",
    multi = "event:>Vehicle>Afterfire>i6_01>multi"
  },
  boxer = {
    single = "event:>Vehicle>Afterfire>box4_01>single",
    multi = "event:>Vehicle>Afterfire>box4_01>multi"
  },
  deep_v8 = {
    single = "event:>Vehicle>Afterfire>v8_crossflow_03>single",
    multi = "event:>Vehicle>Afterfire>v8_crossflow_03>multi"
  },
  gunshot_race = {
    single = "event:>Vehicle>Afterfire>v8_crossflow_02>muffled>race_single",
    multi = "event:>Vehicle>Afterfire>v8_crossflow_02>muffled>race_multi"
  },
  popcorn_crackle = {
    single = "event:>Vehicle>Afterfire>01_Single_EQ1",
    multi = "event:>Vehicle>Afterfire>01_Multi_EQ1"
  }
}

-- 7 distinct real-world rev limiter styles
M.STYLES = {
  oem_soft = {
    id = "oem_soft",
    cutRateHz = 0,
    rpmDrop = 60,
    cutDuty = 0.0,
    mufflingDelta = 0.0,
    gainDelta = 0.0,
    bangChance = 0.0,
    flameChance = 0.0,
    preCutBandRPM = 0,
    useMultiSample = false,
    pitch = 1.0
  },
  oem_fuel = {
    id = "oem_fuel",
    cutRateHz = 9,
    rpmDrop = 200,
    cutDuty = 0.55,
    mufflingDelta = -0.05,
    gainDelta = 0.6,
    bangChance = 0.12,
    flameChance = 0.0,
    preCutBandRPM = 0,
    useMultiSample = false,
    pitch = 1.0
  },
  fast_rally = {
    id = "fast_rally",
    cutRateHz = 18,
    rpmDrop = 110,
    cutDuty = 0.62,
    mufflingDelta = -0.16,
    gainDelta = 2.0,
    bangChance = 0.55,
    flameChance = 0.35,
    preCutBandRPM = 0,
    useMultiSample = false,
    pitch = 1.12
  },
  slow_chop = {
    id = "slow_chop",
    cutRateHz = 6,
    rpmDrop = 360,
    cutDuty = 0.68,
    mufflingDelta = -0.18,
    gainDelta = 2.4,
    bangChance = 0.65,
    flameChance = 0.45,
    preCutBandRPM = 0,
    useMultiSample = false,
    pitch = 0.88
  },
  gunshot_flames = {
    id = "gunshot_flames",
    cutRateHz = 13,
    rpmDrop = 180,
    cutDuty = 0.72,
    mufflingDelta = -0.24,
    gainDelta = 3.0,
    bangChance = 0.92,
    flameChance = 0.88,
    preCutBandRPM = 0,
    useMultiSample = false,
    pitch = 0.95
  },
  popcorn_diesel = {
    id = "popcorn_diesel",
    cutRateHz = 15,
    rpmDrop = 85,
    cutDuty = 0.58,
    mufflingDelta = -0.15,
    gainDelta = 1.8,
    bangChance = 0.82,
    flameChance = 0.15,
    preCutBandRPM = 0,
    useMultiSample = true,
    pitch = 1.06
  },
  bee_r_stutter = {
    id = "bee_r_stutter",
    cutRateHz = 22,
    rpmDrop = 95,
    cutDuty = 0.75,
    mufflingDelta = -0.22,
    gainDelta = 2.8,
    bangChance = 0.88,
    flameChance = 0.78,
    preCutBandRPM = 220, -- dual-stage stutter starts 220 RPM below redline
    useMultiSample = false,
    pitch = 1.04
  },
  limiter_delete = {
    id = "limiter_delete",
    cutRateHz = 0,
    rpmDrop = 0,
    cutDuty = 0.0,
    mufflingDelta = 0.0,
    gainDelta = 0.0,
    bangChance = 0.0,
    flameChance = 0.0,
    preCutBandRPM = 0,
    useMultiSample = false,
    pitch = 1.0
  }
}

function M.defaultConfig(baseline)
  local isDiesel = baseline and baseline.isDiesel
  return {
    style = isDiesel and "oem_soft" or "oem_fuel",
    soundBank = "auto",
    cutRateHz = isDiesel and 14 or 16,
    rpmDrop = isDiesel and 120 or 180,
    flameIntensityPct = isDiesel and 0 or 45,
    soundVolumePct = 85
  }
end

function M.sanitizeConfig(raw, baseline)
  local def = M.defaultConfig(baseline)
  if type(raw) ~= "table" then return def end
  local styleId = M.STYLES[raw.style] and raw.style or def.style
  local bankId = (raw.soundBank == "auto" or M.SOUND_BANKS[raw.soundBank]) and raw.soundBank or "auto"
  return {
    style = styleId,
    soundBank = bankId,
    cutRateHz = floor(clampVal(tonumber(raw.cutRateHz) or M.STYLES[styleId].cutRateHz or def.cutRateHz, 4, 28) + 0.5),
    rpmDrop = floor(clampVal(tonumber(raw.rpmDrop) or M.STYLES[styleId].rpmDrop or def.rpmDrop, 40, 500) + 0.5),
    flameIntensityPct = baseline and baseline.isDiesel and 0 or floor(clampVal(tonumber(raw.flameIntensityPct) or def.flameIntensityPct, 0, 100) + 0.5),
    soundVolumePct = floor(clampVal(tonumber(raw.soundVolumePct) or def.soundVolumePct, 0, 100) + 0.5)
  }
end

function M.newState()
  return {
    isCutting = false,
    cutCycleTimer = 0,
    cutPhaseOn = false,
    pendingBang = false,
    pendingFlame = false,
    pendingDieselPuff = false,
    sfxCooldown = 0,
    cutRecentTimer = 999,
    limiterOffsetActive = false,
    cutEventsCount = 0,
    activeStyle = "oem_fuel",
    activeSample = ""
  }
end

local function pickAutoSoundBank(baseline, styleId)
  if styleId == "gunshot_flames" then
    return M.SOUND_BANKS.gunshot_race
  elseif styleId == "popcorn_diesel" then
    return M.SOUND_BANKS.popcorn_crackle
  elseif styleId == "slow_chop" then
    return M.SOUND_BANKS.deep_v8
  end
  local stockNm = baseline and baseline.stockDyno and baseline.stockDyno.maxTorqueNm or 200
  if baseline and baseline.isDiesel then
    return M.SOUND_BANKS.popcorn_crackle
  elseif stockNm >= 400 then
    return M.SOUND_BANKS.deep_v8
  elseif stockNm >= 280 then
    return M.SOUND_BANKS.inline6
  else
    return M.SOUND_BANKS.motorsport_i4
  end
end

-- Install our real 2000Hz physics rev limiter callback on combustionEngine
function M.install(device, baseline, revCfg, state)
  if not device or not state then return end
  local cfg = M.sanitizeConfig(revCfg, baseline)
  local style = M.STYLES[cfg.style] or M.STYLES.oem_fuel
  state.activeStyle = style.id
  state.isCutting = false
  state.cutCycleTimer = 0
  state.cutPhaseOn = false

  local bank = (cfg.soundBank ~= "auto" and M.SOUND_BANKS[cfg.soundBank]) or pickAutoSoundBank(baseline, style.id)
  state.activeSample = style.useMultiSample and bank.multi or bank.single

  if style.id == "limiter_delete" then
    device.hasRevLimiter = false
    device.revLimiterType = "none"
    device.revLimiterActive = false
    state.isCutting = false
    device.applyRevLimiter = function(dev, engineAV, throttle, dt)
      if dev.isTempRevLimiterActive and dev.tempRevLimiterAV and engineAV > dev.tempRevLimiterAV then
        local overshoot = max(engineAV - dev.tempRevLimiterAV, 0)
        local range = max(dev.revLimiterMaxAVOvershoot or (150 * RPM_TO_AV), 1.0)
        state.isCutting = (overshoot > 0.1 and throttle > 0.05)
        return max(throttle * (1 - min(overshoot / range, 1)), 0)
      end
      dev.revLimiterActive = false
      state.isCutting = false
      return throttle
    end
    return
  end

  device.hasRevLimiter = true

  if style.id == "oem_soft" then
    device.revLimiterType = "soft"
    device.revLimiterMaxAVOvershoot = max(cfg.rpmDrop * 0.5, 45) * RPM_TO_AV
    device.revLimiterMaxAV = device.revLimiterAV + device.revLimiterMaxAVOvershoot
    device.invRevLimiterRange = 1 / max(device.revLimiterMaxAVOvershoot, 0.1)
    device.applyRevLimiter = function(dev, engineAV, throttle, dt)
      local limiterAV = min(dev.revLimiterAV, dev.tempRevLimiterAV)
      local overshoot = max(engineAV - limiterAV, 0)
      local corrected = -throttle * min(overshoot, dev.revLimiterMaxAVOvershoot) * dev.invRevLimiterRange + throttle
      state.isCutting = (overshoot > 0.1 and throttle > 0.05)
      if state.isCutting then
        dev.revLimiterWasActiveTimer = 0
        state.cutRecentTimer = 0
      end
      return corrected
    end
    return
  end

  if style.id == "oem_fuel" then
    device.revLimiterType = "rpmDrop"
    device.revLimiterAVDrop = max(cfg.rpmDrop, 80) * RPM_TO_AV
    device.applyRevLimiter = function(dev, engineAV, throttle, dt)
      local limiterAV = min(dev.revLimiterAV, dev.tempRevLimiterAV)
      if dev.revLimiterActive or engineAV > limiterAV then
        local thresh = min(limiterAV - dev.revLimiterAVDrop, limiterAV)
        local wasActive = dev.revLimiterActive
        dev.revLimiterActive = engineAV > thresh
        dev.revLimiterWasActiveTimer = 0
        state.isCutting = dev.revLimiterActive
        if state.isCutting then state.cutRecentTimer = 0 end
        if (not wasActive) and dev.revLimiterActive and throttle > 0.35 then
          state.cutEventsCount = state.cutEventsCount + 1
          if random() < style.bangChance then
            state.pendingBang = true
          end
        end
        return 0
      end
      state.isCutting = false
      return throttle
    end
    return
  end

  -- Advanced rhythmic / hard-cut / popcorn / gunshot / Bee*R stutter limiter
  local period = 1 / clampVal(cfg.cutRateHz, 4, 28)
  local cutDuration = period * clampVal(style.cutDuty, 0.35, 0.85)
  local dropAV = clampVal(cfg.rpmDrop, 40, 500) * RPM_TO_AV
  local preCutAV = (style.preCutBandRPM or 0) * RPM_TO_AV
  local flameProb = style.flameChance * (cfg.flameIntensityPct * 0.01)
  local isDiesel = baseline and baseline.isDiesel

  device.revLimiterType = "timeBased"
  device.revLimiterCutTime = cutDuration
  device.revLimiterMaxAVDrop = dropAV

  device.applyRevLimiter = function(dev, engineAV, throttle, dt)
    local limiterAV = min(dev.revLimiterAV, dev.tempRevLimiterAV)
    local inMainBand = engineAV >= limiterAV
    local inPreBand = (preCutAV > 0) and (engineAV >= (limiterAV - preCutAV)) and (not inMainBand) and (throttle > 0.5)

    if not inMainBand and not inPreBand and not state.cutPhaseOn then
      dev.revLimiterActive = false
      state.isCutting = false
      state.cutCycleTimer = 0
      return throttle
    end

    -- Dual-stage Bee*R pre-cut rumble band (alternates partial spark drops before hard wall)
    if inPreBand and not state.cutPhaseOn then
      state.cutCycleTimer = state.cutCycleTimer + dt
      local prePeriod = period * 1.45
      if state.cutCycleTimer >= prePeriod then
        state.cutCycleTimer = state.cutCycleTimer - prePeriod
        state.cutEventsCount = state.cutEventsCount + 1
        if random() < style.bangChance * 0.45 then
          state.pendingBang = true
        end
      end
      local preCutOn = state.cutCycleTimer < (prePeriod * 0.38)
      state.isCutting = preCutOn
      dev.revLimiterActive = preCutOn
      if preCutOn then
        dev.revLimiterWasActiveTimer = 0
        state.cutRecentTimer = 0
        return throttle * 0.15
      end
      return throttle
    end

    -- Active main rev limiter cycle
    if inMainBand and not state.cutPhaseOn then
      state.cutPhaseOn = true
      state.cutCycleTimer = 0
      dev.revLimiterActive = true
      dev.revLimiterWasActiveTimer = 0
      state.cutRecentTimer = 0
      state.isCutting = true
      state.cutEventsCount = state.cutEventsCount + 1
      if throttle > 0.25 then
        if random() < style.bangChance then
          state.pendingBang = true
        end
        if not isDiesel and random() < flameProb then
          state.pendingFlame = true
        elseif isDiesel and style.id == "popcorn_diesel" then
          state.pendingDieselPuff = true
        end
      end
      return 0
    end

    if state.cutPhaseOn then
      state.cutCycleTimer = state.cutCycleTimer + dt
      local belowDrop = engineAV < (limiterAV - dropAV)
      local finishedCut = state.cutCycleTimer >= cutDuration
      if finishedCut or belowDrop then
        -- Brief power restore window inside cycle so RPM visibly & audibly bounces!
        if state.cutCycleTimer >= period or belowDrop then
          state.cutPhaseOn = false
          state.cutCycleTimer = 0
          dev.revLimiterActive = false
          state.isCutting = false
          return throttle
        end
        dev.revLimiterActive = false
        state.isCutting = false
        dev.revLimiterWasActiveTimer = 0
        return throttle
      end
      dev.revLimiterActive = true
      dev.revLimiterWasActiveTimer = 0
      state.cutRecentTimer = 0
      state.isCutting = true
      return 0
    end

    return throttle
  end
end

-- Play real BeamNG tailpipe SFX & flames on graphics tick whenever 2000Hz cut triggered
function M.updateGFX(state, device, baseline, revCfg, valveOpenFrac, fuelProfile, dt)
  if not state or not device then return end
  local cfg = M.sanitizeConfig(revCfg, baseline)
  local style = M.STYLES[cfg.style] or M.STYLES.oem_fuel

  state.sfxCooldown = max(state.sfxCooldown - dt, 0)
  state.cutRecentTimer = min((state.cutRecentTimer or 999) + dt, 999)

  -- Dynamic exhaust tone offset specifically during active rev limiter cutting
  -- Uses our own cutRecentTimer (NOT device.revLimiterWasActiveTimer, which ALS mods zero to hold BOV closed!)
  local limiterRecentlyActive = (state.cutRecentTimer < 0.14) or state.isCutting
  if limiterRecentlyActive and (style.mufflingDelta ~= 0 or style.gainDelta ~= 0) then
    if not state.limiterOffsetActive and device.setExhaustGainMufflingOffsetRevLimiter then
      device:setExhaustGainMufflingOffsetRevLimiter(style.mufflingDelta, style.gainDelta)
      state.limiterOffsetActive = true
    end
  elseif state.limiterOffsetActive then
    if device.setExhaustGainMufflingOffsetRevLimiter then
      device:setExhaustGainMufflingOffsetRevLimiter(0, 0)
    end
    state.limiterOffsetActive = false
  end

  local endNodes = (device.thermals and device.thermals.exhaustEndNodes) or {}
  local valveBoost = 0.70 + 0.55 * clampVal(valveOpenFrac or 0.35, 0, 1)
  local volScale = (cfg.soundVolumePct * 0.01) * valveBoost

  -- Real FMOD exhaust tailpipe bang/popcorn SFX
  if state.pendingBang and state.sfxCooldown <= 0 then
    state.pendingBang = false
    local minCooldown = clampVal(0.65 / max(cfg.cutRateHz, 4), 0.032, 0.16)
    state.sfxCooldown = minCooldown

    if obj and obj.playSFXOnceCT and volScale > 0.02 and state.activeSample ~= "" then
      local pitchJitter = (style.pitch or 1.0) * (0.94 + random() * 0.12)
      if #endNodes > 0 then
        for _, n in ipairs(endNodes) do
          if not (obj.inWater and obj:inWater(n.finish)) then
            local nodeVol = clampVal((n.afterFireVolumeCoef or 1) * volScale, 0.05, 1.8)
            local color = clampVal(1 - (n.afterFireMufflingCoef or 0.25) * (1 - clampVal(valveOpenFrac or 0.35, 0, 1) * 0.6), 0.1, 1.0)
            obj:playSFXOnceCT(state.activeSample, n.finish, nodeVol, pitchJitter, color, 0)
          end
        end
      elseif device.engineNodeID then
        obj:playSFXOnceCT(state.activeSample, device.engineNodeID, clampVal(volScale, 0.05, 1.5), pitchJitter, 0.8, 0)
      end
    end
  elseif state.pendingBang then
    state.pendingBang = false
  end

  -- Real tailpipe flames on ignition-cut styles (richer race fuels amplify flame intensity!)
  if state.pendingFlame then
    state.pendingFlame = false
    local fuelFlameBoost = (fuelProfile and fuelProfile.flameBoost) or 1.0
    local flameAmt = (cfg.flameIntensityPct * 0.01) * fuelFlameBoost * valveBoost
    if flameAmt > 0.15 and not (baseline and baseline.isDiesel) then
      -- Native combustionEngineThermals.lua:499 emits real multi-particle flames when continuousAfterFireFuel > 0!
      device.continuousAfterFireFuel = max(device.continuousAfterFireFuel or 0, flameAmt)
    end
  end

  -- Diesel hardcut popcorn black smoke puff at exhaust end nodes
  if state.pendingDieselPuff then
    state.pendingDieselPuff = false
    if obj and obj.addParticleByNodesRelative and #endNodes > 0 then
      local airspeed = (electrics and electrics.values and electrics.values.airspeed) or 0
      local smokeType = airspeed < 10 and 42 or 43
      for _, n in ipairs(endNodes) do
        if not (obj.inWater and obj:inWater(n.finish)) then
          obj:addParticleByNodesRelative(n.finish, n.start, -6, smokeType, 0, 1)
        end
      end
    end
  end
end

return M
