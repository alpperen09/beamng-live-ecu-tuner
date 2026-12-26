-- Universal ECU Tuning System v1.0 - Aftermarket Exhaust Valve Controller
-- Controls REAL BeamNG v0.40 FMOD exhaust audio parameters (muffling, gain, 5-band EQ),
-- modulates overrun/afterfire acoustic openness, and simulates realistic subtle exhaust
-- backpressure impact across Quiet / Comfort / Smart Auto / Sport / Straight-Pipe Open modes.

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

-- Tone EQ profiles applied cleanly on top of factory soundConfigExhaust EQ baselines
M.TONE_PRESETS = {
  oem = { lowShelf = 0.0, highShelf = 0.0, eqLow = 0.0, eqHigh = 0.0, eqFund = 0.0 },
  deep = { lowShelf = 3.2, highShelf = -1.2, eqLow = 2.4, eqHigh = -0.8, eqFund = 2.6 },
  raspy = { lowShelf = -0.8, highShelf = 2.8, eqLow = 0.5, eqHigh = 3.2, eqFund = 1.4 },
  straight = { lowShelf = 2.5, highShelf = 3.4, eqLow = 2.0, eqHigh = 3.6, eqFund = 3.2 }
}

M.MODES = {
  closed = true,
  comfort = true,
  auto = true,
  sport = true,
  open = true,
  manual = true
}

function M.defaultConfig()
  return {
    mode = "comfort",     -- closed | comfort | auto | sport | open | manual
    tone = "oem",         -- oem | deep | raspy | straight
    manualPct = 50,       -- 0..100 when mode == "manual"
    autoOpenRPM = 3400,   -- RPM threshold where Smart Auto snaps valve open
    autoOpenThrottlePct = 62 -- Throttle % threshold where Smart Auto opens valve
  }
end

function M.sanitizeConfig(raw)
  local def = M.defaultConfig()
  if type(raw) ~= "table" then return def end
  return {
    mode = M.MODES[raw.mode] and raw.mode or def.mode,
    tone = M.TONE_PRESETS[raw.tone] and raw.tone or def.tone,
    manualPct = floor(clampVal(tonumber(raw.manualPct) or def.manualPct, 0, 100) + 0.5),
    autoOpenRPM = floor(clampVal(tonumber(raw.autoOpenRPM) or def.autoOpenRPM, 1500, 7500) + 0.5),
    autoOpenThrottlePct = floor(clampVal(tonumber(raw.autoOpenThrottlePct) or def.autoOpenThrottlePct, 20, 95) + 0.5)
  }
end

function M.newState(device)
  local baseEq = {
    eq_a_gain = 0,
    eq_b_gain = 0,
    eq_c_gain = 0,
    eq_d_gain = 0,
    eq_e_gain = 0
  }
  if device and device.soundConfiguration and device.soundConfiguration.exhaust and device.soundConfiguration.exhaust.params then
    local p = device.soundConfiguration.exhaust.params
    baseEq.eq_a_gain = p.eq_a_gain or 0
    baseEq.eq_b_gain = p.eq_b_gain or 0
    baseEq.eq_c_gain = p.eq_c_gain or 0
    baseEq.eq_d_gain = p.eq_d_gain or 0
    baseEq.eq_e_gain = p.eq_e_gain or 0
  end

  return {
    valveOpenFrac = 0.25,     -- smoothed actual butterfly valve opening (0.0 closed .. 1.0 straight pipe)
    targetOpenFrac = 0.25,
    lastAppliedMuffling = nil,
    lastAppliedGain = nil,
    lastAppliedTone = nil,
    baseEq = baseEq,
    afterfireMult = 1.0,
    flowBonusPct = 0.0,       -- real exhaust backpressure delta (-1.5% closed .. +2.2% open)
    soundSupported = (device and device.engineSoundIDExhaust ~= nil) or false
  }
end

-- Compute realistic flow bonus (exhaust backpressure reduction) for torque curve / turbo spool
function M.getFlowMultiplier(valveCfg)
  local cfg = M.sanitizeConfig(valveCfg)
  if cfg.mode == "closed" then
    return 0.985 -- slight closed-valve backpressure
  elseif cfg.mode == "comfort" then
    return 1.000
  elseif cfg.mode == "sport" then
    return 1.012
  elseif cfg.mode == "open" then
    return 1.022 -- free-flowing straight-pipe cutout
  elseif cfg.mode == "manual" then
    return 0.985 + (cfg.manualPct * 0.01) * 0.037
  else -- auto opens under load/RPM, so peak WOT dyno enjoys open flow!
    return 1.018
  end
end

-- Apply real FMOD exhaust parameters cleanly (throttled on meaningful change to protect GE queue)
local function pushExhaustAudio(device, state, mufflingOffset, gainOffset, toneId, openFrac)
  if not device then return end
  local cfgExh = device.soundConfiguration and device.soundConfiguration.exhaust
  if not cfgExh or not cfgExh.params then
    -- Fallback to public method if soundConfiguration table isn't populated yet
    if device.setExhaustGainMufflingOffset then
      device:setExhaustGainMufflingOffset(mufflingOffset, gainOffset)
    end
    return
  end

  -- Clamp mufflingOffset so final muffled parameter stays within valid FMOD [0.0, 1.0] range
  local baseMuf = cfgExh.params.base_muffled or 0.4
  local safeMufOffset = clampVal(mufflingOffset, -baseMuf, 1.0 - baseMuf)
  local safeGainOffset = clampVal(gainOffset, -6.0, 4.5)

  local changed = (state.lastAppliedMuffling == nil)
    or abs(safeMufOffset - state.lastAppliedMuffling) >= 0.018
    or abs(safeGainOffset - state.lastAppliedGain) >= 0.14
    or (toneId ~= state.lastAppliedTone)

  if not changed then
    return
  end

  state.lastAppliedMuffling = safeMufOffset
  state.lastAppliedGain = safeGainOffset
  state.lastAppliedTone = toneId

  -- Apply 5-band exhaust EQ scaled by valve openness + tone profile
  local tone = M.TONE_PRESETS[toneId] or M.TONE_PRESETS.oem
  local eqScale = clampVal(0.25 + openFrac * 0.75, 0.25, 1.0)
  local params = cfgExh.params
  params.mufflingOffset = safeMufOffset
  params.gainOffset = safeGainOffset
  params.eq_a_gain = state.baseEq.eq_a_gain + tone.lowShelf * eqScale
  params.eq_b_gain = state.baseEq.eq_b_gain + tone.highShelf * eqScale
  params.eq_c_gain = state.baseEq.eq_c_gain + tone.eqLow * eqScale
  params.eq_d_gain = state.baseEq.eq_d_gain + tone.eqHigh * eqScale
  params.eq_e_gain = state.baseEq.eq_e_gain + tone.eqFund * eqScale

  if device.setEngineSoundParameterList and device.engineSoundIDExhaust then
    device:setEngineSoundParameterList(device.engineSoundIDExhaust, params, "exhaust")
  elseif device.setExhaustGainMufflingOffset then
    device:setExhaustGainMufflingOffset(safeMufOffset, safeGainOffset)
  end
end

-- Called every GFX tick; composes cleanly with cold-start bark offset!
function M.updateGFX(state, device, baseline, valveCfg, stageId, coldStartBarkFrac, dt)
  if not state or not device then return end
  local cfg = M.sanitizeConfig(valveCfg)
  local rpm = abs((device.outputAV1 or 0) * AV_TO_RPM)
  local throttle = (electrics and electrics.values and electrics.values.throttle) or 0
  local bark = clampVal(coldStartBarkFrac or 0, 0, 1)

  -- Refresh baseline EQ once sounds finish initializing (initSounds runs before onVehicleLoaded)
  if not state.soundSupported and device.engineSoundIDExhaust then
    state.soundSupported = true
    if device.soundConfiguration and device.soundConfiguration.exhaust and device.soundConfiguration.exhaust.params then
      local p = device.soundConfiguration.exhaust.params
      state.baseEq.eq_a_gain = p.eq_a_gain or 0
      state.baseEq.eq_b_gain = p.eq_b_gain or 0
      state.baseEq.eq_c_gain = p.eq_c_gain or 0
      state.baseEq.eq_d_gain = p.eq_d_gain or 0
      state.baseEq.eq_e_gain = p.eq_e_gain or 0
    end
  end

  local targetOpen = 0.25
  if cfg.mode == "closed" then
    targetOpen = 0.0
  elseif cfg.mode == "comfort" then
    targetOpen = 0.25
  elseif cfg.mode == "sport" then
    targetOpen = 0.72
  elseif cfg.mode == "open" then
    targetOpen = 1.0
  elseif cfg.mode == "manual" then
    targetOpen = cfg.manualPct * 0.01
  elseif cfg.mode == "auto" then
    -- Smart Active Valve: opens on RPM threshold, heavy throttle, or Stage 3 race map
    local rpmTrigger = rpm >= cfg.autoOpenRPM
    local throttleTrigger = (throttle * 100) >= cfg.autoOpenThrottlePct
    local stageRace = (stageId == "stage3")
    if rpmTrigger or throttleTrigger or stageRace then
      targetOpen = 1.0
    elseif rpm >= (cfg.autoOpenRPM * 0.78) or (throttle * 100) >= (cfg.autoOpenThrottlePct * 0.65) then
      targetOpen = 0.55
    else
      targetOpen = 0.15
    end
  end

  -- Cold start catalyst warm-up partially opens valves for authentic cold-start bark!
  if bark > 0.05 and cfg.mode ~= "closed" then
    targetOpen = max(targetOpen, 0.25 + bark * 0.55)
  end

  state.targetOpenFrac = clampVal(targetOpen, 0, 1)
  local slew = min((dt or 0.016) * 6.5, 1.0)
  state.valveOpenFrac = state.valveOpenFrac + (state.targetOpenFrac - state.valveOpenFrac) * slew

  -- Map valve openness (0.0 .. 1.0) to real FMOD muffling & gain offsets
  -- 0.25 (Comfort/OEM) -> 0.0 muffling, 0.0 dB gain
  -- 0.00 (Closed/Quiet) -> +0.24 muffling, -3.0 dB gain
  -- 1.00 (Straight Pipe) -> -0.45 muffling, +3.2 dB gain
  local mufOffset, gainOffset
  if state.valveOpenFrac < 0.25 then
    local t = (0.25 - state.valveOpenFrac) / 0.25
    mufOffset = 0.24 * t
    gainOffset = -3.0 * t
  else
    local t = (state.valveOpenFrac - 0.25) / 0.75
    mufOffset = -0.45 * t
    gainOffset = 3.2 * t
  end

  -- Cold start adds extra resonant low-end bark while catalyst heating is active
  if bark > 0.05 then
    mufOffset = mufOffset - 0.08 * bark
    gainOffset = gainOffset + 1.0 * bark
  end

  pushExhaustAudio(device, state, mufOffset, gainOffset, cfg.tone, state.valveOpenFrac)

  -- Acoustic overrun/afterfire multiplier (closed valve mutes pops; straight-pipe amplifies!)
  state.afterfireMult = 0.15 + state.valveOpenFrac * 1.35
  state.flowBonusPct = floor(((0.985 + state.valveOpenFrac * 0.037) - 1.0) * 1000 + 0.5) * 0.1
end

function M.forceRefresh(state)
  if not state then return end
  state.lastAppliedMuffling = nil
  state.lastAppliedGain = nil
  state.lastAppliedTone = nil
end

return M
