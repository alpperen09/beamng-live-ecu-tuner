-- Universal ECU Tuning System - Vehicle Auto-Loaded Extension
-- Placed in lua/vehicle/extensions/auto/ so BeamNG.drive v0.40+ loads it automatically
-- on every spawned vehicle (stock and modded) without touching any original game files.

local M = {}

local analyzer = require("universalEcu/engineAnalyzer")
local calibrator = require("universalEcu/stageCalibrator")
local runtime = require("universalEcu/ecuRuntime")
local wearThermals = require("universalEcu/wearAndThermals")
local telemetry = require("universalEcu/telemetry")

local max = math.max
local min = math.min
local floor = math.floor

local enginesList = {}
local engineContexts = {} -- engineName -> { device, baseline, suite, activeConfig, customConfig, currentDyno, wearState, telemetryState }
local selectedEngineName = nil

local isInitialized = false
local isSupported = false
local pendingReapplyAfterReset = false
local hasRegisteredQuickAccess = false

local telemetrySendTimer = 0
local TELEMETRY_INTERVAL = 1 / 16 -- ~16 Hz crisp smooth gauges with minimal overhead
local profileWearSaveTimer = 0
local PROFILE_WEAR_SAVE_INTERVAL = 15.0 -- Auto-persist accumulated wear every 15s when driving

local function safeDeepCopy(orig)
  if deepcopy then return deepcopy(orig) end
  if type(orig) ~= "table" then return orig end
  local c = {}
  for k, v in pairs(orig) do c[safeDeepCopy(k)] = safeDeepCopy(v) end
  return c
end

local function getActiveContext()
  if selectedEngineName and engineContexts[selectedEngineName] then
    return engineContexts[selectedEngineName]
  end
  return nil
end

-- Build full UI state snapshot (sent on init, stage change, engine switch, or explicit UI request)
local function buildFullStatePayload()
  local ctx = getActiveContext()
  local engineNames = {}
  for _, eng in ipairs(enginesList) do
    engineNames[#engineNames + 1] = {
      name = eng.name,
      uiName = eng.uiName or eng.name
    }
  end

  if not ctx then
    return {
      supported = false,
      vehicleId = obj and obj:getId() or -1,
      reason = "no_combustion_engine",
      engines = engineNames
    }
  end

  local b = ctx.baseline
  local comparison = telemetry.buildComparison(b, ctx.currentDyno, ctx.activeConfig)

  return {
    supported = true,
    vehicleId = obj and obj:getId() or -1,
    engineName = b.engineName,
    engines = engineNames,
    vehicleInfo = {
      model = b.vehicleModel,
      enginePart = b.enginePartTag,
      profileKey = b.profileKey,
      uiName = b.uiName,
      fuelType = b.fuelType,
      isDiesel = b.isDiesel,
      hasTurbo = b.hasTurbo,
      hasSupercharger = b.hasSupercharger,
      hasNitrous = b.hasNitrous,
      inductionType = b.inductionType,
      scType = b.supercharger and b.supercharger.scType or nil,
      blockMaterial = b.engineBlockMaterial,
      thermalsEnabled = b.thermalsEnabled,
      gearboxType = b.gearboxType,
      maxGearIndex = b.maxGearIndex,
      maxTorqueRating = b.maxTorqueRating,
      hasTorqueRating = b.hasTorqueRating,
      maxPhysicalRPM = b.maxPhysicalRPM,
      stockBoostPSI = b.stockBoostPSI,
      turboMaxMapPSI = b.turbo and b.turbo.maxMapPSI or 0,
      turboHeadroomPSI = b.turbo and floor(b.turbo.headroomPSI * 10 + 0.5) * 0.1 or 0
    },
    calibration = {
      factors = ctx.suite.factors,
      limits = ctx.suite.limits,
      presets = ctx.suite.presets
    },
    activeConfig = ctx.activeConfig,
    customConfig = ctx.customConfig,
    comparison = comparison,
    benchmarks = ctx.telemetryState.stageBenchmarks,
    wear = {
      wearPercent = floor(ctx.wearState.wearPercent * 10 + 0.5) * 0.1,
      healthPercent = floor((100 - ctx.wearState.wearPercent) * 10 + 0.5) * 0.1,
      stressRate = ctx.wearState.stressRate,
      knockRisk = ctx.wearState.knockRisk,
      powerCoef = floor(ctx.wearState.powerCoef * 1000 + 0.5) * 0.1,
      protectionStatus = ctx.wearState.protectionStatus,
      protectionReason = ctx.wearState.protectionReason
    }
  }
end

local function emitFullStateToUI()
  if not guihooks or not guihooks.trigger then return end
  if playerInfo and not playerInfo.firstPlayerSeated then return end
  guihooks.trigger("UniversalEcuState", buildFullStatePayload())
end

local function emitTelemetryToUI()
  if not guihooks or not guihooks.trigger then return end
  if playerInfo and not playerInfo.firstPlayerSeated then return end
  local ctx = getActiveContext()
  if not ctx then return end

  local t = ctx.telemetryState
  local w = ctx.wearState
  guihooks.trigger("UniversalEcuTelemetry", {
    vehicleId = obj and obj:getId() or -1,
    engineName = ctx.baseline.engineName,
    stageId = ctx.activeConfig.stageId,
    hp = t.hp,
    kw = t.kw,
    torqueNm = t.torqueNm,
    rpm = t.rpm,
    maxRPM = ctx.device.maxRPM,
    boostPSI = t.boostPSI,
    boostBar = t.boostBar,
    boostMaxPSI = t.boostMaxPSI,
    gearIndex = t.gearIndex,
    gearName = t.gearName,
    speedKmh = t.speedKmh,
    throttlePct = t.throttlePct,
    engineLoadPct = t.engineLoadPct,
    fuelRateLph = t.fuelRateLph,
    fuelRateL100 = t.fuelRateL100,
    fuelRemainingPct = t.fuelRemainingPct,
    estimatedAfr = t.estimatedAfr,
    peakObservedHP = t.peakObservedHP,
    peakObservedNm = t.peakObservedNm,
    peakObservedPSI = t.peakObservedPSI,
    coolantTemp = w.coolantTemp,
    oilTemp = w.oilTemp,
    exhaustTemp = w.exhaustTemp,
    cylWallTemp = w.cylWallTemp,
    turboTemp = w.turboTemp,
    coolantLimit = w.coolantLimit,
    oilLimit = w.oilLimit,
    extraHeatWatts = w.extraHeatWatts,
    wearPercent = floor(w.wearPercent * 10 + 0.5) * 0.1,
    healthPercent = floor((100 - w.wearPercent) * 10 + 0.5) * 0.1,
    stressRate = w.stressRate,
    knockRisk = w.knockRisk,
    protectionStatus = w.protectionStatus,
    protectionReason = w.protectionReason,
    boostDeratePct = floor(w.boostDerateFrac * 100 + 0.5),
    run0to100 = t.run0to100,
    run100to200 = t.run100to200,
    runQuarterET = t.runQuarterET,
    runQuarterTrapKmh = t.runQuarterTrapKmh,
    timerActive = t.timerActive,
    benchmarks = t.stageBenchmarks
  })
end

-- Request GE manager to persist this vehicle's profile to disk
local function notifyGESaveProfile(ctx, silent)
  if not obj or not obj.queueGameEngineLua or not ctx then return end
  local profileData = {
    profileKey = ctx.baseline.profileKey,
    vehicleModel = ctx.baseline.vehicleModel,
    enginePart = ctx.baseline.enginePartTag,
    engineName = ctx.baseline.engineName,
    activeStageId = ctx.activeConfig.stageId,
    activeConfig = ctx.activeConfig,
    customConfig = ctx.customConfig,
    wearPercent = floor(ctx.wearState.wearPercent * 100 + 0.5) * 0.01,
    stageBenchmarks = ctx.telemetryState.stageBenchmarks
  }
  local encoded = serialize(profileData)
  obj:queueGameEngineLua(string.format(
    "if extensions.universalEcuManager then extensions.universalEcuManager.onVehicleSaveProfile(%d, %s, %s) end",
    obj:getId(),
    encoded,
    silent and "true" or "false"
  ))
end

-- Request GE manager to look up any saved persistent profile for this vehicle
local function requestGEProfileLoad(ctx)
  if not obj or not obj.queueGameEngineLua or not ctx then return end
  obj:queueGameEngineLua(string.format(
    "if extensions.universalEcuManager then extensions.universalEcuManager.onVehicleRequestProfile(%d, %q, %q) end",
    obj:getId(),
    ctx.baseline.profileKey,
    ctx.baseline.engineName
  ))
end

-- Apply a config to a specific context and refresh dyno & UI
local function applyContextConfig(ctx, rawCfg, saveToDisk, showToast)
  if not ctx then return false end
  local cleanCfg = calibrator.sanitizeConfig(rawCfg, ctx.suite, ctx.baseline)
  ctx.activeConfig = cleanCfg
  if cleanCfg.stageId == "custom" then
    ctx.customConfig = safeDeepCopy(cleanCfg)
  end

  local ok = runtime.applyConfiguration(ctx.device, ctx.baseline, cleanCfg)
  if ok then
    ctx.currentDyno = analyzer.extractDynoSummary(ctx.device) or ctx.baseline.stockDyno
    telemetry.resetSessionPeaks(ctx.telemetryState)
    if saveToDisk then
      notifyGESaveProfile(ctx, true)
    end
    if showToast and guihooks and guihooks.message then
      local comp = telemetry.buildComparison(ctx.baseline, ctx.currentDyno, cleanCfg)
      local msg = string.format("ECU: %s (%.0f HP / %.0f Nm)", cleanCfg.label or cleanCfg.stageId, comp.current.maxPowerHP, comp.current.maxTorqueNm)
      guihooks.message(msg, 3, "vehicle.universalEcu.stage")
    end
    emitFullStateToUI()
  end
  return ok
end

-- Register BeamNG QuickAccess Radial Menu entries for instant stage cycling
local function registerQuickAccessMenu()
  if hasRegisteredQuickAccess or not core_quickAccess or not core_quickAccess.addEntry then
    return
  end
  hasRegisteredQuickAccess = true

  core_quickAccess.addEntry({
    level = "/root/playerVehicle/",
    generator = function(entries)
      if not isSupported then return end
      local ctx = getActiveContext()
      local stageLabel = ctx and ctx.activeConfig and ctx.activeConfig.label or "Stock"
      table.insert(entries, {
        title = "ECU Tuning (" .. stageLabel .. ")",
        icon = "powertrain_engine",
        ["goto"] = "/root/playerVehicle/universalEcu/",
        uniqueID = "universalEcuRoot"
      })
    end
  })

  core_quickAccess.addEntry({
    level = "/root/playerVehicle/universalEcu/",
    uniqueID = "universalEcuRoot",
    generator = function(entries)
      if not isSupported then return end
      local ctx = getActiveContext()
      if not ctx then return end
      local stages = {
        {id = "stock", title = "Stock (Factory)"},
        {id = "stage1", title = "Stage 1 (Daily)"},
        {id = "stage2", title = "Stage 2 (Street/Sport)"},
        {id = "stage3", title = "Stage 3 (Race)"},
        {id = "custom", title = "Custom Map"}
      }
      for _, st in ipairs(stages) do
        local isCur = (ctx.activeConfig.stageId == st.id)
        table.insert(entries, {
          title = st.title,
          icon = "powertrain_engine",
          color = isCur and "#ff6600" or nil,
          uniqueID = "universalEcu_" .. st.id,
          onSelect = function()
            M.setStage(st.id, true)
            return {"reload"}
          end
        })
      end
    end
  })
end

-- Initialize all combustion engines on this vehicle
local function initVehicleEngines()
  enginesList = analyzer.findCombustionEngines()
  engineContexts = {}
  selectedEngineName = nil
  runtime.resetCachedShiftPoints()

  if #enginesList == 0 then
    isSupported = false
    isInitialized = true
    return
  end

  for _, engDevice in ipairs(enginesList) do
    local baseline = analyzer.analyzeEngine(engDevice, v)
    if baseline then
      local suite = calibrator.buildCalibrationSuite(baseline)
      local stockCfg = safeDeepCopy(suite.presets.stock)
      local initialCustom = safeDeepCopy(suite.presets.stage1)
      initialCustom.stageId = "custom"
      initialCustom.label = "Custom"
      initialCustom.stressTier = "custom"

      engineContexts[baseline.engineName] = {
        device = engDevice,
        baseline = baseline,
        suite = suite,
        activeConfig = stockCfg,
        customConfig = initialCustom,
        currentDyno = baseline.stockDyno,
        wearState = wearThermals.newState(0),
        telemetryState = telemetry.newState()
      }
      if not selectedEngineName then
        selectedEngineName = baseline.engineName
      end
    end
  end

  isSupported = (selectedEngineName ~= nil)
  isInitialized = true

  if isSupported then
    registerQuickAccessMenu()
    for _, ctx in pairs(engineContexts) do
      requestGEProfileLoad(ctx)
    end
  end
end

-- ============================================================================
-- Public API (called by UI App via bngApi.activeObjectLua, Hotkeys, or GE Lua)
-- ============================================================================

function M.requestState()
  if not isInitialized then
    initVehicleEngines()
  end
  emitFullStateToUI()
  emitTelemetryToUI()
end

function M.selectEngine(engineName)
  if engineContexts[engineName] then
    selectedEngineName = engineName
    emitFullStateToUI()
    emitTelemetryToUI()
  end
end

function M.setStage(stageId, showToast)
  local ctx = getActiveContext()
  if not ctx then return false end

  local targetCfg
  if stageId == "custom" then
    targetCfg = safeDeepCopy(ctx.customConfig)
    targetCfg.stageId = "custom"
  elseif ctx.suite.presets[stageId] then
    targetCfg = safeDeepCopy(ctx.suite.presets[stageId])
    -- Carry over user's thermal protection preference across stage switches
    if ctx.activeConfig and ctx.activeConfig.thermalProtectionMode then
      targetCfg.thermalProtectionMode = ctx.activeConfig.thermalProtectionMode
    end
  else
    return false
  end

  return applyContextConfig(ctx, targetCfg, true, showToast ~= false)
end

function M.cycleStage()
  local ctx = getActiveContext()
  if not ctx then return end
  local order = {"stock", "stage1", "stage2", "stage3"}
  local cur = ctx.activeConfig.stageId
  local nextIdx = 1
  for i, id in ipairs(order) do
    if id == cur then
      nextIdx = (i % #order) + 1
      break
    end
  end
  M.setStage(order[nextIdx], true)
end

function M.toggleStockTuned()
  local ctx = getActiveContext()
  if not ctx then return end
  if ctx.activeConfig.stageId == "stock" then
    M.setStage(ctx._lastTunedStageId or "stage1", true)
  else
    ctx._lastTunedStageId = ctx.activeConfig.stageId
    M.setStage("stock", true)
  end
end

function M.applyCustomMap(rawCfg, saveToDisk)
  local ctx = getActiveContext()
  if not ctx or type(rawCfg) ~= "table" then return false end
  rawCfg.stageId = "custom"
  return applyContextConfig(ctx, rawCfg, saveToDisk ~= false, false)
end

function M.copyPresetToCustom(presetId)
  local ctx = getActiveContext()
  if not ctx then return false end
  local src = ctx.suite.presets[presetId or "stage1"] or ctx.suite.presets.stage1
  local customCopy = safeDeepCopy(src)
  customCopy.stageId = "custom"
  customCopy.label = "Custom"
  customCopy.stressTier = "custom"
  ctx.customConfig = customCopy
  return applyContextConfig(ctx, customCopy, true, true)
end

function M.setGearBoost(enabled, gearTable)
  local ctx = getActiveContext()
  if not ctx then return false end
  local cfg = safeDeepCopy(ctx.activeConfig)
  cfg.gearBoostEnabled = enabled == true
  if type(gearTable) == "table" then
    cfg.gearBoostPct = cfg.gearBoostPct or {}
    for g = 1, (ctx.baseline.maxGearIndex or 6) do
      local v = tonumber(gearTable[g]) or tonumber(gearTable[tostring(g)])
      if v then
        cfg.gearBoostPct[g] = floor(min(max(v, 35), 115) + 0.5)
      end
    end
  end
  -- If user edits gear boost while on stock, keep stock untouched unless enabled on custom/stage
  if cfg.stageId == "stock" and cfg.gearBoostEnabled then
    cfg = safeDeepCopy(ctx.customConfig)
    cfg.stageId = "custom"
    cfg.gearBoostEnabled = true
    if type(gearTable) == "table" then
      for g = 1, (ctx.baseline.maxGearIndex or 6) do
        local v = tonumber(gearTable[g]) or tonumber(gearTable[tostring(g)])
        if v then cfg.gearBoostPct[g] = floor(min(max(v, 35), 115) + 0.5) end
      end
    end
  end
  return applyContextConfig(ctx, cfg, true, false)
end

function M.setThermalProtectionMode(mode)
  local ctx = getActiveContext()
  if not ctx then return false end
  if mode ~= "strict" and mode ~= "balanced" and mode ~= "off" then
    return false
  end
  ctx.activeConfig.thermalProtectionMode = mode
  ctx.customConfig.thermalProtectionMode = mode
  notifyGESaveProfile(ctx, true)
  emitFullStateToUI()
  return true
end

function M.serviceEngine()
  local ctx = getActiveContext()
  if not ctx then return false end
  wearThermals.serviceEngine(ctx.wearState, ctx.device)
  notifyGESaveProfile(ctx, true)
  if guihooks and guihooks.message then
    guihooks.message("ECU: Engine serviced (Wear reset to 0%)", 3, "vehicle.universalEcu.service")
  end
  emitFullStateToUI()
  emitTelemetryToUI()
  return true
end

function M.resetBenchmarks()
  local ctx = getActiveContext()
  if not ctx then return false end
  ctx.telemetryState.stageBenchmarks = {}
  telemetry.resetSessionPeaks(ctx.telemetryState)
  notifyGESaveProfile(ctx, true)
  emitFullStateToUI()
  return true
end

function M.saveProfileNow()
  local ctx = getActiveContext()
  if not ctx then return false end
  notifyGESaveProfile(ctx, false)
  if guihooks and guihooks.message then
    guihooks.message("ECU Profile saved for " .. ctx.baseline.vehicleModel, 3, "vehicle.universalEcu.profile")
  end
  return true
end

function M.resetProfileToFactory()
  local ctx = getActiveContext()
  if not ctx then return false end
  local freshCustom = safeDeepCopy(ctx.suite.presets.stage1)
  freshCustom.stageId = "custom"
  freshCustom.label = "Custom"
  freshCustom.stressTier = "custom"
  ctx.customConfig = freshCustom
  ctx.telemetryState.stageBenchmarks = {}
  wearThermals.serviceEngine(ctx.wearState, ctx.device)
  applyContextConfig(ctx, ctx.suite.presets.stock, true, true)
  if obj and obj.queueGameEngineLua then
    obj:queueGameEngineLua(string.format(
      "if extensions.universalEcuManager then extensions.universalEcuManager.deleteProfile(%q) end",
      ctx.baseline.profileKey
    ))
  end
  return true
end

-- Called by GE universalEcuManager when a saved profile exists on disk for this vehicle
function M.applySavedProfile(engineName, profileData)
  local ctx = engineContexts[engineName] or getActiveContext()
  if not ctx or type(profileData) ~= "table" then return false end

  if type(profileData.wearPercent) == "number" then
    ctx.wearState.wearPercent = min(max(profileData.wearPercent, 0), 100)
  end
  if type(profileData.stageBenchmarks) == "table" then
    ctx.telemetryState.stageBenchmarks = safeDeepCopy(profileData.stageBenchmarks)
  end
  if type(profileData.customConfig) == "table" then
    local sanitizedCustom = calibrator.sanitizeConfig(profileData.customConfig, ctx.suite, ctx.baseline)
    sanitizedCustom.stageId = "custom"
    sanitizedCustom.label = "Custom"
    ctx.customConfig = sanitizedCustom
  end
  if type(profileData.activeConfig) == "table" then
    applyContextConfig(ctx, profileData.activeConfig, false, false)
  elseif type(profileData.activeStageId) == "string" then
    M.setStage(profileData.activeStageId, false)
  end
  return true
end

-- Expose internal context getter for automated test harness
function M.getDebugState()
  return {
    isInitialized = isInitialized,
    isSupported = isSupported,
    selectedEngineName = selectedEngineName,
    activeContext = getActiveContext(),
    payload = buildFullStatePayload()
  }
end

-- ============================================================================
-- BeamNG Vehicle Lifecycle Hooks
-- ============================================================================

local function onVehicleLoaded()
  initVehicleEngines()
  if isSupported then
    emitFullStateToUI()
  end
end

-- NOTE: In lua/vehicle/main.lua:454, extensions.hook("onReset") runs BEFORE powertrain.reset()!
-- Therefore we set pendingReapplyAfterReset = true and re-apply cleanly on the first updateGFX
-- right AFTER powertrain.reset() and controller.reset() have completed!
local function onReset()
  pendingReapplyAfterReset = true
  runtime.resetCachedShiftPoints()
  for _, ctx in pairs(engineContexts) do
    telemetry.resetSessionPeaks(ctx.telemetryState)
    ctx.wearState.boostDerateFrac = 0
    ctx.wearState.torqueLimitCoef = 1.0
    ctx.wearState.limpRevLimitRPM = nil
    ctx.wearState.limpLatched = false
  end
end

local function onPlayersChanged(anyPlayerSeated)
  if anyPlayerSeated and isInitialized then
    emitFullStateToUI()
    emitTelemetryToUI()
  end
end

local function updateGFX(dt)
  if not isInitialized then
    initVehicleEngines()
  end
  if not isSupported then
    return
  end

  -- Re-apply active ECU tunes cleanly after vehicle reset (after powertrain.reset finished!)
  if pendingReapplyAfterReset then
    pendingReapplyAfterReset = false
    for _, ctx in pairs(engineContexts) do
      runtime.applyConfiguration(ctx.device, ctx.baseline, ctx.activeConfig)
      ctx.currentDyno = analyzer.extractDynoSummary(ctx.device) or ctx.baseline.stockDyno
    end
    emitFullStateToUI()
  end

  -- Update all engines (telemetry BEFORE powertrain.updateGFX so spentEnergy is captured cleanly!)
  for _, ctx in pairs(engineContexts) do
    telemetry.updateGFX(ctx.telemetryState, ctx.device, ctx.baseline, ctx.activeConfig, dt)
    wearThermals.updateGFX(ctx.wearState, ctx.device, ctx.baseline, ctx.activeConfig, dt)
    runtime.updateRuntimeGFX(ctx.device, ctx.baseline, ctx.activeConfig, ctx.wearState, ctx.wearState, dt)
  end

  -- Throttled UI telemetry push (~16 Hz)
  telemetrySendTimer = telemetrySendTimer + dt
  if telemetrySendTimer >= TELEMETRY_INTERVAL then
    telemetrySendTimer = 0
    emitTelemetryToUI()
  end

  -- Periodic wear persistence (only if measurable wear occurred)
  profileWearSaveTimer = profileWearSaveTimer + dt
  if profileWearSaveTimer >= PROFILE_WEAR_SAVE_INTERVAL then
    profileWearSaveTimer = 0
    local ctx = getActiveContext()
    if ctx and ctx.wearState.sessionWearAdded >= 0.25 then
      ctx.wearState.sessionWearAdded = 0
      notifyGESaveProfile(ctx, true)
    end
  end
end

M.onVehicleLoaded = onVehicleLoaded
M.onReset = onReset
M.onPlayersChanged = onPlayersChanged
M.updateGFX = updateGFX

return M
