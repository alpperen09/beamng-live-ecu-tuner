-- Universal ECU Tuning System v1.0 - Vehicle Auto-Loaded Extension
-- Placed in lua/vehicle/extensions/auto/ so BeamNG.drive v0.40+ loads it automatically
-- on every spawned vehicle (stock and modded) without touching any original game files.

local M = {}

local analyzer = require("universalEcu/engineAnalyzer")
local calibrator = require("universalEcu/stageCalibrator")
local runtime = require("universalEcu/ecuRuntime")
local wearThermals = require("universalEcu/wearAndThermals")
local telemetry = require("universalEcu/telemetry")
local advancedRevLimiter = require("universalEcu/advancedRevLimiter")
local exhaustValve = require("universalEcu/exhaustValve")
local coldStart = require("universalEcu/coldStart")
local raceFuel = require("universalEcu/raceFuel")
local antiLag = require("universalEcu/antiLag")

local max = math.max
local min = math.min
local floor = math.floor

local enginesList = {}
local engineContexts = {}
local selectedEngineName = nil

local isInitialized = false
local isSupported = false
local pendingReapplyAfterReset = false
local hasRegisteredQuickAccess = false
local warnedStandaloneAlsConflict = false

local telemetrySendTimer = 0
local TELEMETRY_INTERVAL = 1 / 16
local profileWearSaveTimer = 0
local PROFILE_WEAR_SAVE_INTERVAL = 15.0
local uiLang = "en"

local function isTr()
  return uiLang == "tr"
end

local function notify(msg, category, icon, ttl)
  if type(msg) ~= "string" or msg == "" then return end
  if guihooks and guihooks.message then
    guihooks.message(msg, ttl or 3, category or "vehicle.universalEcu.info", icon or "powerGauge05")
  end
end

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

local function getContextExtras(ctx)
  local fuelProfile = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
  return {
    fuelProfile = fuelProfile,
    valveCfg = ctx.valveCfg,
    revCfg = ctx.revCfg,
    revState = ctx.revState,
    durabilityCfg = ctx.durabilityCfg
  }
end

-- Build full UI state snapshot (including v1.0 Rev Limiter, Exhaust Valve, Cold Start & Race Fuel)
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
  local fuelProfile = raceFuel.getFuelProfile(ctx.fuelId, b, ctx.fuelQuality)
  local comparison = telemetry.buildComparison(b, ctx.currentDyno, ctx.activeConfig, fuelProfile)

  return {
    supported = true,
    version = "1.2.0",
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
      hasClutch = b.hasClutch == true,
      clutchType = b.clutchType or "none",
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
      ringWearPct = floor((ctx.wearState.ringWearPct or 0) * 10 + 0.5) * 0.1,
      bearingWearPct = floor((ctx.wearState.bearingWearPct or 0) * 10 + 0.5) * 0.1,
      ignitionWearPct = floor((ctx.wearState.ignitionWearPct or 0) * 10 + 0.5) * 0.1,
      fiWearPct = floor((ctx.wearState.fiWearPct or 0) * 10 + 0.5) * 0.1,
      oilLevelPct = floor((ctx.wearState.oilLevelPct or 100) * 10 + 0.5) * 0.1,
      oilQualityPct = floor((ctx.wearState.oilQualityPct or 100) * 10 + 0.5) * 0.1,
      oilGrade = ctx.wearState.oilGrade or "5w40",
      oilBurnLPer1000Km = ctx.wearState.oilBurnLPer1000Km or 0,
      oilBurnSeverity = ctx.wearState.oilBurnSeverity or 0,
      oilStarvationSeverity = ctx.wearState.oilStarvationSeverity or 0,
      wearRateMode = ctx.wearState.wearRateMode or "realistic",
      fiBoostLossPct = floor((ctx.wearState.fiBoostLossFrac or 0) * 1000 + 0.5) * 0.1,
      activeFaults = ctx.wearState.activeFaults or {},
      stressRate = ctx.wearState.stressRate,
      knockRisk = ctx.wearState.knockRisk,
      powerCoef = floor(ctx.wearState.powerCoef * 1000 + 0.5) * 0.1,
      protectionStatus = ctx.wearState.protectionStatus,
      protectionReason = ctx.wearState.protectionReason
    },
    -- v1.0 New Feature Suites
    revLimiter = {
      config = ctx.revCfg,
      activeStyle = ctx.revState.activeStyle,
      activeSample = ctx.revState.activeSample
    },
    exhaustValve = {
      config = ctx.valveCfg,
      openPct = floor(ctx.valveState.valveOpenFrac * 100 + 0.5),
      flowBonusPct = ctx.valveState.flowBonusPct,
      soundSupported = ctx.valveState.soundSupported
    },
    coldStart = {
      config = ctx.coldCfg,
      phase = ctx.coldState.phase,
      coldFactor = ctx.coldState.coldFactor,
      targetIdleRPM = ctx.coldState.targetIdleRPM,
      ambientTempC = floor(ctx.coldState.ambientTempC * 10 + 0.5) * 0.1
    },
    raceFuel = {
      fuelId = ctx.fuelId,
      qualityId = ctx.fuelQuality or "clean",
      activeSource = (ctx.fuelQuality ~= "clean" or raceFuel.isDegradedFuel(ctx.fuelId, b)) and "wear" or "stage",
      profile = {
        id = fuelProfile.id,
        tier = fuelProfile.tier or "stage",
        label = fuelProfile.label,
        rating = fuelProfile.rating,
        stoichAfr = fuelProfile.stoichAfr,
        boostBonusPSI = fuelProfile.boostBonusPSI,
        burnRatePct = floor((fuelProfile.burnRateMult - 1.0) * 100 + 0.5),
        coolingPct = floor((1.0 - fuelProfile.thermalMult) * 100 + 0.5),
        knockResist = fuelProfile.knockResist
      },
      available = raceFuel.getAvailableFuels(b)
    },
    durability = {
      indestructibleEngine = ctx.durabilityCfg and ctx.durabilityCfg.indestructibleEngine == true or false,
      indestructibleClutch = ctx.durabilityCfg and ctx.durabilityCfg.indestructibleClutch == true or false
    },
    antiLag = antiLag.buildPayload(ctx.alsState, ctx.alsCfg, ctx.device)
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
  local fuelProfile = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)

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
    ringWearPct = floor((w.ringWearPct or 0) * 10 + 0.5) * 0.1,
    bearingWearPct = floor((w.bearingWearPct or 0) * 10 + 0.5) * 0.1,
    ignitionWearPct = floor((w.ignitionWearPct or 0) * 10 + 0.5) * 0.1,
    fiWearPct = floor((w.fiWearPct or 0) * 10 + 0.5) * 0.1,
    oilLevelPct = floor((w.oilLevelPct or 100) * 10 + 0.5) * 0.1,
    oilQualityPct = floor((w.oilQualityPct or 100) * 10 + 0.5) * 0.1,
    oilBurnLPer1000Km = w.oilBurnLPer1000Km or 0,
    oilBurnSeverity = w.oilBurnSeverity or 0,
    oilStarvationSeverity = w.oilStarvationSeverity or 0,
    fiBoostLossPct = floor((w.fiBoostLossFrac or 0) * 1000 + 0.5) * 0.1,
    compRetPct = floor((w.powerCoef or 1.0) * 1000 + 0.5) * 0.1,
    knockRetardPct = floor((1.0 - (w.knockRetardCoef or 1.0)) * 1000 + 0.5) * 0.1,
    misfirePct = floor((w.misfireChance or 0) * 1000 + 0.5) * 0.1,
    activeFaults = w.activeFaults or {},
    stressRate = w.stressRate,
    knockRisk = w.knockRisk,
    protectionStatus = w.protectionStatus,
    protectionReason = w.protectionReason,
    boostDeratePct = floor(max(w.boostDerateFrac, max(ctx.coldState.coldBoostDerateFrac, w.fiBoostLossFrac or 0)) * 100 + 0.5),
    run0to100 = t.run0to100,
    run100to200 = t.run100to200,
    runQuarterET = t.runQuarterET,
    runQuarterTrapKmh = t.runQuarterTrapKmh,
    timerActive = t.timerActive,
    benchmarks = t.stageBenchmarks,
    -- v1.0 live status fields
    revCutting = ctx.revState.isCutting,
    revStyle = ctx.revCfg.style,
    valveMode = ctx.valveCfg.mode,
    valveOpenPct = floor(ctx.valveState.valveOpenFrac * 100 + 0.5),
    valveFlowBonusPct = ctx.valveState.flowBonusPct,
    coldPhase = ctx.coldState.phase,
    coldFactor = ctx.coldState.coldFactor,
    coldTargetIdleRPM = ctx.coldState.targetIdleRPM,
    coldAmbientC = floor(ctx.coldState.ambientTempC * 10 + 0.5) * 0.1,
    fuelId = ctx.fuelId,
    fuelQuality = ctx.fuelQuality or "clean",
    fuelRating = fuelProfile.rating,
    antiLag = antiLag.buildPayload(ctx.alsState, ctx.alsCfg, ctx.device)
  })
end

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
    wearData = wearThermals.exportPersistData(ctx.wearState),
    stageBenchmarks = ctx.telemetryState.stageBenchmarks,
    -- v1.0 persisted features
    revLimiterConfig = ctx.revCfg,
    exhaustValveConfig = ctx.valveCfg,
    coldStartConfig = ctx.coldCfg,
    fuelId = ctx.fuelId,
    fuelQuality = ctx.fuelQuality or "clean",
    durabilityConfig = ctx.durabilityCfg,
    alsConfig = ctx.alsCfg
  }
  local encoded = serialize(profileData)
  obj:queueGameEngineLua(string.format(
    "if extensions.universalEcuManager then extensions.universalEcuManager.onVehicleSaveProfile(%d, %s, %s) end",
    obj:getId(),
    encoded,
    silent and "true" or "false"
  ))
end

local function requestGEProfileLoad(ctx)
  if not obj or not obj.queueGameEngineLua or not ctx then return end
  obj:queueGameEngineLua(string.format(
    "if extensions.universalEcuManager then extensions.universalEcuManager.onVehicleRequestProfile(%d, %q, %q) end",
    obj:getId(),
    ctx.baseline.profileKey,
    ctx.baseline.engineName
  ))
end

local function applyContextConfig(ctx, rawCfg, saveToDisk, showToast, customToastMsg, toastCategory, toastIcon)
  if not ctx then return false end
  local cleanCfg = calibrator.sanitizeConfig(rawCfg, ctx.suite, ctx.baseline)
  ctx.activeConfig = cleanCfg
  if cleanCfg.stageId == "custom" then
    ctx.customConfig = safeDeepCopy(cleanCfg)
  end

  local extras = getContextExtras(ctx)
  local ok = runtime.applyConfiguration(ctx.device, ctx.baseline, cleanCfg, extras)
  if ok then
    antiLag.syncAfterTune(ctx.alsState, ctx.alsCfg, ctx.device, ctx.baseline)
    ctx.currentDyno = analyzer.extractDynoSummary(ctx.device) or ctx.baseline.stockDyno
    telemetry.resetSessionPeaks(ctx.telemetryState)
    exhaustValve.forceRefresh(ctx.valveState)
    if saveToDisk then
      notifyGESaveProfile(ctx, true)
    end
    if showToast then
      local msg = customToastMsg
      if not msg then
        local comp = telemetry.buildComparison(ctx.baseline, ctx.currentDyno, cleanCfg, extras.fuelProfile)
        msg = string.format("ECU: %s (%.0f HP / %.0f Nm)", cleanCfg.label or cleanCfg.stageId, comp.current.maxPowerHP, comp.current.maxTorqueNm)
      end
      notify(msg, toastCategory or "vehicle.universalEcu.stage", toastIcon or "powerGauge05", 3)
    end
    emitFullStateToUI()
  end
  return ok
end

-- Register BeamNG QuickAccess Radial Menu entries (Stages + Exhaust Valve + Cold Start)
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
        {id = "stage2", title = "Stage 2 (Sport)"},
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
      table.insert(entries, {
        title = "Exhaust Valve (" .. string.upper(ctx.valveCfg.mode) .. ")",
        icon = "volume",
        uniqueID = "universalEcu_valveCycle",
        onSelect = function()
          M.cycleExhaustValveMode()
          return {"reload"}
        end
      })
      table.insert(entries, {
        title = (ctx.alsState and ctx.alsState.isEnabled)
          and ("Anti-Lag: " .. string.upper(ctx.alsCfg.selectedMode or "sport"))
          or "Anti-Lag: OFF",
        icon = "powertrain_engine",
        color = (ctx.alsState and ctx.alsState.isEnabled) and "#ff5500" or nil,
        uniqueID = "universalEcu_alsToggle",
        onSelect = function()
          M.toggleAls()
          return {"reload"}
        end
      })
      table.insert(entries, {
        title = (ctx.alsState and ctx.alsState.launchEnabled)
          and ("2-Step Launch: " .. tostring(ctx.alsCfg.launchRPM or 4000) .. " RPM")
          or "2-Step Launch: OFF",
        icon = "powertrain_engine",
        color = (ctx.alsState and ctx.alsState.launchEnabled) and "#ffaa00" or nil,
        uniqueID = "universalEcu_alsLaunch",
        onSelect = function()
          M.toggleAlsLaunch()
          return {"reload"}
        end
      })
      table.insert(entries, {
        title = "Trigger Cold Start",
        icon = "thermometer",
        uniqueID = "universalEcu_coldStart",
        onSelect = function()
          M.triggerColdStart(true)
          return {"hide"}
        end
      })
    end
  })
end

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
        telemetryState = telemetry.newState(),
        -- v1.0 modules
        revCfg = advancedRevLimiter.defaultConfig(baseline),
        revState = advancedRevLimiter.newState(),
        valveCfg = exhaustValve.defaultConfig(),
        valveState = exhaustValve.newState(engDevice),
        coldCfg = coldStart.defaultConfig(),
        coldState = coldStart.newState(baseline),
        fuelId = raceFuel.defaultFuelId(baseline),
        fuelQuality = raceFuel.defaultQualityId(),
        durabilityCfg = {
          indestructibleEngine = false,
          indestructibleClutch = false
        },
        alsCfg = antiLag.defaultConfig(baseline),
        alsState = antiLag.newState(engDevice, baseline)
      }
      if not selectedEngineName then
        selectedEngineName = baseline.engineName
      end
    end
  end

  isSupported = (selectedEngineName ~= nil)
  isInitialized = true

  if isSupported then
    if enablePhysicsStepHook then
      enablePhysicsStepHook()
    end
    registerQuickAccessMenu()
    for _, ctx in pairs(engineContexts) do
      requestGEProfileLoad(ctx)
    end
    if not warnedStandaloneAlsConflict and extensions and extensions.isExtensionLoaded and extensions.isExtensionLoaded("antiLagSystem") then
      warnedStandaloneAlsConflict = true
      log("W", "universalEcu", "Standalone universal_antilag_als detected alongside integrated Universal ECU Anti-Lag. Disable universal_antilag_als.zip in Mods Manager to prevent duplicate key triggers.")
      notify(
        isTr()
          and "Uyarı: Anti-Lag artık Universal ECU içinde yerleşik! Çift tuş çakışmasını önlemek için Mods Manager'dan eski universal_antilag_als modunu kapatın."
          or "Notice: Anti-Lag is now built into Universal ECU! Disable the standalone universal_antilag_als mod in Mods Manager to avoid duplicate key triggers.",
        "vehicle.universalEcu.alsConflict",
        "cogs",
        6.0
      )
    end
  end
end

-- ============================================================================
-- Public API (called by UI App via bngApi.activeObjectLua, Hotkeys, or GE Lua)
-- ============================================================================

function M.setUiLang(lang)
  if lang == "tr" or lang == "en" then
    uiLang = lang
  end
end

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
    local ctx = engineContexts[engineName]
    local label = ctx.baseline and ctx.baseline.uiName or engineName
    notify(
      isTr() and ("ECU Motor Seçildi: " .. tostring(label)) or ("ECU Engine Selected: " .. tostring(label)),
      "vehicle.universalEcu.engine",
      "engine",
      3
    )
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

function M.applyCustomMap(rawCfg, saveToDisk, toastMsg)
  local ctx = getActiveContext()
  if not ctx or type(rawCfg) ~= "table" then return false end
  rawCfg.stageId = "custom"
  local shouldNotify = (type(toastMsg) == "string" and toastMsg ~= "") or toastMsg == true
  local msg = (type(toastMsg) == "string" and toastMsg ~= "") and toastMsg or nil
  return applyContextConfig(ctx, rawCfg, saveToDisk ~= false, shouldNotify, msg, "vehicle.universalEcu.map", "powerGauge05")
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
  local msg = isTr()
    and ("MAP: " .. string.upper(tostring(presetId or "stage1")) .. " tabanı kopyalandı")
    or ("MAP: Loaded " .. string.upper(tostring(presetId or "stage1")) .. " base map")
  return applyContextConfig(ctx, customCopy, true, true, msg, "vehicle.universalEcu.map", "powerGauge05")
end

function M.setGearBoost(enabled, gearTable, toastMsg)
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
  local shouldNotify = (toastMsg ~= false)
  local msg
  if type(toastMsg) == "string" and toastMsg ~= "" then
    msg = toastMsg
  elseif shouldNotify then
    msg = isTr()
      and ("Vites Bazlı Boost: " .. (cfg.gearBoostEnabled and "AÇIK" or "KAPALI"))
      or ("Per-Gear Boost: " .. (cfg.gearBoostEnabled and "ON" or "OFF"))
  end
  return applyContextConfig(ctx, cfg, true, shouldNotify, msg, "vehicle.universalEcu.boost", "powerGauge05")
end

-- ==================== v1.0 PUBLIC APIS ====================

function M.setRevLimiterConfig(rawCfg, showToast, toastMsg)
  local ctx = getActiveContext()
  if not ctx then return false end
  local prevStyle = ctx.revCfg and ctx.revCfg.style or nil
  ctx.revCfg = advancedRevLimiter.sanitizeConfig(rawCfg, ctx.baseline)
  local isDeleteChanged = (prevStyle == "limiter_delete") ~= (ctx.revCfg.style == "limiter_delete")
  local msg = nil
  if showToast ~= false then
    if type(toastMsg) == "string" and toastMsg ~= "" then
      msg = toastMsg
    elseif ctx.revCfg.style == "limiter_delete" then
      msg = isTr() and "Devir Kesici: LIMITER DELETE (Kesici İptal)" or "Rev Limiter: LIMITER DELETE (No Cut)"
    else
      msg = isTr()
        and ("Devir Kesici: " .. string.upper(ctx.revCfg.style) .. " (" .. tostring(ctx.revCfg.cutRateHz) .. " Hz)")
        or ("Rev Limiter: " .. string.upper(ctx.revCfg.style) .. " (" .. tostring(ctx.revCfg.cutRateHz) .. " Hz)")
    end
  end
  if isDeleteChanged then
    return applyContextConfig(ctx, ctx.activeConfig, true, showToast ~= false, msg, "vehicle.universalEcu.rev", "exhaustMuffler")
  end
  advancedRevLimiter.install(ctx.device, ctx.baseline, ctx.revCfg, ctx.revState)
  notifyGESaveProfile(ctx, true)
  if showToast ~= false then
    notify(msg, "vehicle.universalEcu.rev", "exhaustMuffler", 3)
  end
  emitFullStateToUI()
  return true
end

function M.cycleRevLimiterStyle()
  local ctx = getActiveContext()
  if not ctx then return end
  local order = {"oem_soft", "oem_fuel", "fast_rally", "slow_chop", "gunshot_flames", "popcorn_diesel", "bee_r_stutter", "limiter_delete"}
  local nextIdx = 1
  for i, id in ipairs(order) do
    if id == ctx.revCfg.style then
      nextIdx = (i % #order) + 1
      break
    end
  end
  local nextStyleId = order[nextIdx]
  local st = advancedRevLimiter.STYLES[nextStyleId]
  local newCfg = safeDeepCopy(ctx.revCfg)
  newCfg.style = nextStyleId
  if st and st.cutRateHz and st.cutRateHz > 0 then newCfg.cutRateHz = st.cutRateHz end
  if st and st.rpmDrop then newCfg.rpmDrop = st.rpmDrop end
  M.setRevLimiterConfig(newCfg, true)
end

function M.setExhaustValveConfig(rawCfg, showToast, toastMsg)
  local ctx = getActiveContext()
  if not ctx then return false end
  ctx.valveCfg = exhaustValve.sanitizeConfig(rawCfg)
  exhaustValve.forceRefresh(ctx.valveState)
  local shouldNotify = (showToast ~= false)
  local msg = nil
  if shouldNotify then
    msg = (type(toastMsg) == "string" and toastMsg ~= "") and toastMsg or (
      isTr()
        and ("Egzoz Valfi: " .. string.upper(ctx.valveCfg.mode) .. " (" .. string.upper(ctx.valveCfg.tone) .. ")")
        or ("Exhaust Valve: " .. string.upper(ctx.valveCfg.mode) .. " (" .. string.upper(ctx.valveCfg.tone) .. ")")
    )
  end
  return applyContextConfig(ctx, ctx.activeConfig, true, shouldNotify, msg, "vehicle.universalEcu.valve", "exhaustMuffler")
end

function M.cycleExhaustValveMode()
  local ctx = getActiveContext()
  if not ctx then return end
  local order = {"closed", "comfort", "auto", "sport", "open"}
  local nextIdx = 1
  for i, id in ipairs(order) do
    if id == ctx.valveCfg.mode then
      nextIdx = (i % #order) + 1
      break
    end
  end
  local newCfg = safeDeepCopy(ctx.valveCfg)
  newCfg.mode = order[nextIdx]
  M.setExhaustValveConfig(newCfg, true)
end

function M.setColdStartConfig(rawCfg, toastMsg)
  local ctx = getActiveContext()
  if not ctx then return false end
  ctx.coldCfg = coldStart.sanitizeConfig(rawCfg)
  notifyGESaveProfile(ctx, true)
  local msg = (type(toastMsg) == "string" and toastMsg ~= "") and toastMsg or (
    isTr()
      and ("Cold Start: " .. (ctx.coldCfg.enabled and "AKTİF" or "KAPALI") .. " (" .. string.upper(ctx.coldCfg.ambientMode) .. ")")
      or ("Cold Start: " .. (ctx.coldCfg.enabled and "ON" or "OFF") .. " (" .. string.upper(ctx.coldCfg.ambientMode) .. ")")
  )
  notify(msg, "vehicle.universalEcu.cold", "coolantTemp", 3)
  emitFullStateToUI()
  return true
end

function M.triggerColdStart(stopEngine)
  local ctx = getActiveContext()
  if not ctx then return false end
  ctx.coldCfg.enabled = true
  local fuelProfile = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
  coldStart.triggerColdSoak(ctx.coldState, ctx.device, ctx.baseline, ctx.coldCfg, fuelProfile, stopEngine == true)
  local msg = isTr()
    and string.format("Cold Start Hazır (%.0f°C ortam%s)", ctx.coldState.ambientTempC, stopEngine and ", motor durduruldu" or "")
    or string.format("Cold Start Armed (%.0f°C ambient%s)", ctx.coldState.ambientTempC, stopEngine and ", engine stopped" or "")
  notify(msg, "vehicle.universalEcu.cold", "coolantTemp", 3.5)
  emitFullStateToUI()
  emitTelemetryToUI()
  return true
end

function M.setRaceFuel(fuelId, showToast)
  local ctx = getActiveContext()
  if not ctx then return false end
  ctx.fuelId = raceFuel.sanitizeFuelId(fuelId, ctx.baseline)
  if raceFuel.isStageFuel(ctx.fuelId, ctx.baseline) then
    ctx.fuelQuality = "clean"
  end
  local fp = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
  wearThermals.setWearConfig(ctx.wearState, {}, ctx.device, ctx.baseline, fp)
  local msg = isTr()
    and string.format("Yakıt: %s (%s)", fp.label, fp.rating)
    or string.format("Fuel: %s (%s)", fp.label, fp.rating)
  return applyContextConfig(ctx, ctx.activeConfig, true, showToast ~= false, msg, "vehicle.universalEcu.fuel", "fuelPumpFilling")
end

function M.setFuelQuality(qualityId, showToast)
  local ctx = getActiveContext()
  if not ctx then return false end
  ctx.fuelQuality = raceFuel.sanitizeQualityId(qualityId)
  if ctx.fuelQuality ~= "clean" and raceFuel.isStageFuel(ctx.fuelId, ctx.baseline) then
    ctx.fuelId = raceFuel.defaultFuelId(ctx.baseline)
  end
  local fp = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
  wearThermals.setWearConfig(ctx.wearState, {}, ctx.device, ctx.baseline, fp)
  local qLabelsTr = { clean = "TEMİZ", aged = "BAYAT", contaminated = "KİRLİ / TORTULU", water_mixed = "SULU YAKIT" }
  local msg = nil
  if showToast ~= false then
    msg = isTr()
      and ("Yakıt Saflığı: " .. (qLabelsTr[ctx.fuelQuality] or string.upper(ctx.fuelQuality)))
      or ("Fuel Purity: " .. string.upper(ctx.fuelQuality))
  end
  return applyContextConfig(ctx, ctx.activeConfig, true, showToast ~= false, msg, "vehicle.universalEcu.fuel", "fuelPumpFilling")
end

function M.clearDegradedFuel()
  local ctx = getActiveContext()
  if not ctx then return false end
  ctx.fuelId = raceFuel.defaultFuelId(ctx.baseline)
  ctx.fuelQuality = "clean"
  local fp = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
  wearThermals.setWearConfig(ctx.wearState, {}, ctx.device, ctx.baseline, fp)
  local msg = isTr()
    and ("Yakıt Temizlendi: " .. fp.rating .. " (TEMİZ)")
    or ("Fuel Reset: Clean " .. fp.rating)
  return applyContextConfig(ctx, ctx.activeConfig, true, true, msg, "vehicle.universalEcu.fuel", "fuelPumpFilling")
end

function M.setWearConfig(rawCfg, toastMsg)
  local ctx = getActiveContext()
  if not ctx then return false end
  local fp = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
  wearThermals.setWearConfig(ctx.wearState, rawCfg, ctx.device, ctx.baseline, fp)
  notifyGESaveProfile(ctx, true)
  local msg = (type(toastMsg) == "string" and toastMsg ~= "") and toastMsg or nil
  if not msg and type(rawCfg) == "table" then
    if rawCfg.wearRateMode then
      local wrTr = { off = "KAPALI", realistic = "GERÇEK 1x", fast = "HIZLI 5x", extreme = "DEMO 20x" }
      local modeKey = tostring(ctx.wearState.wearRateMode)
      msg = isTr()
        and ("Yıpranma Hızı: " .. (wrTr[modeKey] or string.upper(modeKey)))
        or ("Wear Simulation: " .. string.upper(modeKey))
    elseif rawCfg.oilGrade then
      msg = isTr()
        and ("Motor Yağı: " .. string.upper(tostring(ctx.wearState.oilGrade)))
        or ("Engine Oil Grade: " .. string.upper(tostring(ctx.wearState.oilGrade)))
    end
  end
  notify(msg, "vehicle.universalEcu.wear", "engine", 3)
  emitFullStateToUI()
  emitTelemetryToUI()
  return true
end

function M.changeOil()
  local ctx = getActiveContext()
  if not ctx then return false end
  local fp = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
  wearThermals.changeOil(ctx.wearState, ctx.device, ctx.baseline, fp)
  notifyGESaveProfile(ctx, true)
  notify(
    isTr() and "Bakım: Motor Yağı & Filtre Yenilendi (%100)" or "Engine Service: Fresh Oil & Filter (100%)",
    "vehicle.universalEcu.wear",
    "engine",
    3
  )
  emitFullStateToUI()
  emitTelemetryToUI()
  return true
end

function M.serviceIgnition()
  local ctx = getActiveContext()
  if not ctx then return false end
  local fp = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
  wearThermals.serviceIgnition(ctx.wearState, ctx.device, ctx.baseline, fp)
  notifyGESaveProfile(ctx, true)
  notify(
    isTr() and "Bakım: Bujiler & Enjektörler Temizlendi" or "Engine Service: Spark Plugs & Injectors Cleaned",
    "vehicle.universalEcu.wear",
    "engine",
    3
  )
  emitFullStateToUI()
  emitTelemetryToUI()
  return true
end

function M.serviceRingsAndSeals()
  local ctx = getActiveContext()
  if not ctx then return false end
  local fp = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
  wearThermals.serviceRingsAndSeals(ctx.wearState, ctx.device, ctx.baseline, fp)
  notifyGESaveProfile(ctx, true)
  notify(
    isTr() and "Bakım: Segmanlar & Turbo Keçeleri Yenilendi" or "Engine Service: Piston Rings & Seals Overhauled",
    "vehicle.universalEcu.wear",
    "engine",
    3
  )
  emitFullStateToUI()
  emitTelemetryToUI()
  return true
end

function M.applyWearPreset(presetId)
  local ctx = getActiveContext()
  if not ctx then return false end
  if presetId == "bad_fuel_knock" then
    ctx.fuelId = ctx.baseline.isDiesel and "diesel_low" or "pump_87"
    ctx.fuelQuality = "contaminated"
    local fp = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
    wearThermals.applyConditionPreset(ctx.wearState, ctx.device, ctx.baseline, "high_mileage", fp)
    local msg = isTr() and "Simülasyon: Düşük Oktan + Kirli Yakıt" or "Simulated: Low-Octane & Dirty Fuel"
    applyContextConfig(ctx, ctx.activeConfig, true, true, msg, "vehicle.universalEcu.wear", "engine")
    return true
  end
  if presetId == "fresh" then
    ctx.fuelQuality = "clean"
  end
  local fp = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
  local ok = wearThermals.applyConditionPreset(ctx.wearState, ctx.device, ctx.baseline, presetId, fp)
  if ok then
    if presetId == "fresh" then
      local msg = isTr() and "Motor Sıfırlandı (%100 Sağlıklı)" or "Engine Restored to Brand New (100%)"
      applyContextConfig(ctx, ctx.activeConfig, true, true, msg, "vehicle.universalEcu.wear", "engine")
    else
      notifyGESaveProfile(ctx, true)
      local wpTr = { high_mileage = "180 Bin km Eskimiş", oil_burner = "Yağ Yakan", neglected = "Yağsız + Yatak Vuruntusu" }
      notify(
        isTr() and ("Motor Durumu: " .. (wpTr[presetId] or string.upper(presetId))) or ("Wear Condition Applied: " .. string.upper(presetId)),
        "vehicle.universalEcu.wear",
        "engine",
        3
      )
      emitFullStateToUI()
      emitTelemetryToUI()
    end
  end
  return ok
end

-- ==================== HEALTH / PROFILES APIS ====================

function M.setThermalProtectionMode(mode)
  local ctx = getActiveContext()
  if not ctx then return false end
  if mode ~= "strict" and mode ~= "balanced" and mode ~= "off" then
    return false
  end
  ctx.activeConfig.thermalProtectionMode = mode
  ctx.customConfig.thermalProtectionMode = mode
  notifyGESaveProfile(ctx, true)
  local labelsTr = { strict = "SIKI", balanced = "DENGELİ", off = "KAPALI (YARIŞ)" }
  notify(
    isTr() and ("Termal Koruma: " .. (labelsTr[mode] or string.upper(mode))) or ("Thermal Protection: " .. string.upper(mode)),
    "vehicle.universalEcu.thermal",
    "coolantTemp",
    3
  )
  emitFullStateToUI()
  return true
end

function M.setDurabilityConfig(rawCfg, showToast)
  local ctx = getActiveContext()
  if not ctx or type(rawCfg) ~= "table" then return false end
  ctx.durabilityCfg = ctx.durabilityCfg or { indestructibleEngine = false, indestructibleClutch = false }

  local changedEngine = (rawCfg.indestructibleEngine ~= nil)
  local changedClutch = (rawCfg.indestructibleClutch ~= nil)
  if changedEngine then
    ctx.durabilityCfg.indestructibleEngine = (rawCfg.indestructibleEngine == true)
  end
  if changedClutch then
    ctx.durabilityCfg.indestructibleClutch = (rawCfg.indestructibleClutch == true)
  end

  local msg = nil
  local icon = "engine"
  if showToast ~= false then
    if changedEngine and not changedClutch then
      local on = ctx.durabilityCfg.indestructibleEngine
      msg = isTr()
        and ("Indestructible Engine: " .. (on and "AÇIK (Yüksek Tork & Devir Koruması)" or "KAPALI"))
        or ("Indestructible Engine: " .. (on and "ON (No Over-Torque / Over-Rev Blowup)" or "OFF"))
      icon = "engine"
    elseif changedClutch and not changedEngine then
      local on = ctx.durabilityCfg.indestructibleClutch
      msg = isTr()
        and ("Indestructible Clutch: " .. (on and "AÇIK (Sıyırma & Yanma Engelli)" or "KAPALI"))
        or ("Indestructible Clutch: " .. (on and "ON (No Slip / Burn)" or "OFF"))
      icon = "transmissionM"
    else
      msg = isTr()
        and string.format("Koruma: Motor %s | Debriyaj %s",
          ctx.durabilityCfg.indestructibleEngine and "AÇIK" or "KAPALI",
          ctx.durabilityCfg.indestructibleClutch and "AÇIK" or "KAPALI")
        or string.format("Shields: Engine %s | Clutch %s",
          ctx.durabilityCfg.indestructibleEngine and "ON" or "OFF",
          ctx.durabilityCfg.indestructibleClutch and "ON" or "OFF")
      icon = "engine"
    end
  end

  return applyContextConfig(ctx, ctx.activeConfig, true, showToast ~= false, msg, "vehicle.universalEcu.durability", icon)
end

function M.serviceEngine()
  local ctx = getActiveContext()
  if not ctx then return false end
  ctx.fuelQuality = "clean"
  local fp = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
  wearThermals.serviceEngine(ctx.wearState, ctx.device, ctx.baseline, fp)
  local msg = isTr()
    and "ECU: Tam Motor Rektefiye (%100 Sağlık, Temiz Yağ & Yakıt)"
    or "ECU: Full Engine Rebuild (Health 100%, Clean Oil & Fuel)"
  applyContextConfig(ctx, ctx.activeConfig, true, true, msg, "vehicle.universalEcu.wear", "engine")
  return true
end

function M.resetBenchmarks()
  local ctx = getActiveContext()
  if not ctx then return false end
  ctx.telemetryState.stageBenchmarks = {}
  telemetry.resetSessionPeaks(ctx.telemetryState)
  notifyGESaveProfile(ctx, true)
  notify(
    isTr() and "Dyno: Yol performans süreleri temizlendi" or "Dyno: Road performance benchmarks cleared",
    "vehicle.universalEcu.dyno",
    "powerGauge05",
    3
  )
  emitFullStateToUI()
  return true
end

function M.saveProfileNow()
  local ctx = getActiveContext()
  if not ctx then return false end
  notifyGESaveProfile(ctx, false)
  notify(
    isTr() and ("ECU Profili kaydedildi: " .. string.upper(ctx.baseline.vehicleModel)) or ("ECU Profile saved: " .. string.upper(ctx.baseline.vehicleModel)),
    "vehicle.universalEcu.profile",
    "cogs",
    3
  )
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
  ctx.revCfg = advancedRevLimiter.defaultConfig(ctx.baseline)
  ctx.valveCfg = exhaustValve.defaultConfig()
  ctx.coldCfg = coldStart.defaultConfig()
  ctx.fuelId = raceFuel.defaultFuelId(ctx.baseline)
  ctx.fuelQuality = raceFuel.defaultQualityId()
  ctx.durabilityCfg = {
    indestructibleEngine = false,
    indestructibleClutch = false
  }
  ctx.alsCfg = antiLag.defaultConfig(ctx.baseline)
  antiLag.setEnabled(ctx.alsState, ctx.alsCfg, ctx.device, false, isTr())
  antiLag.setLaunchControl(ctx.alsState, ctx.alsCfg, ctx.device, false, isTr())
  wearThermals.serviceEngine(ctx.wearState, ctx.device, ctx.baseline, raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality))
  local msg = isTr()
    and ("ECU: Fabrika ayarlarına sıfırlandı (" .. string.upper(ctx.baseline.vehicleModel) .. ")")
    or ("ECU: Factory reset complete (" .. string.upper(ctx.baseline.vehicleModel) .. ")")
  applyContextConfig(ctx, ctx.suite.presets.stock, true, true, msg, "vehicle.universalEcu.profile", "cogs")
  if obj and obj.queueGameEngineLua then
    obj:queueGameEngineLua(string.format(
      "if extensions.universalEcuManager then extensions.universalEcuManager.deleteProfile(%q, true) end",
      ctx.baseline.profileKey
    ))
  end
  return true
end

function M.applySavedProfile(engineName, profileData)
  local ctx = engineContexts[engineName] or getActiveContext()
  if not ctx or type(profileData) ~= "table" then return false end

  if type(profileData.fuelId) == "string" then
    ctx.fuelId = raceFuel.sanitizeFuelId(profileData.fuelId, ctx.baseline)
  end
  if type(profileData.fuelQuality) == "string" then
    ctx.fuelQuality = raceFuel.sanitizeQualityId(profileData.fuelQuality)
  end
  local fp = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
  if type(profileData.wearData) == "table" then
    wearThermals.importPersistData(ctx.wearState, profileData.wearData, ctx.baseline, fp)
  elseif type(profileData.wearPercent) == "number" then
    wearThermals.importPersistData(ctx.wearState, { wearPercent = profileData.wearPercent }, ctx.baseline, fp)
  end
  if type(profileData.stageBenchmarks) == "table" then
    ctx.telemetryState.stageBenchmarks = safeDeepCopy(profileData.stageBenchmarks)
  end
  if type(profileData.revLimiterConfig) == "table" then
    ctx.revCfg = advancedRevLimiter.sanitizeConfig(profileData.revLimiterConfig, ctx.baseline)
  end
  if type(profileData.exhaustValveConfig) == "table" then
    ctx.valveCfg = exhaustValve.sanitizeConfig(profileData.exhaustValveConfig)
  end
  if type(profileData.coldStartConfig) == "table" then
    ctx.coldCfg = coldStart.sanitizeConfig(profileData.coldStartConfig)
  end
  if type(profileData.durabilityConfig) == "table" then
    ctx.durabilityCfg = {
      indestructibleEngine = profileData.durabilityConfig.indestructibleEngine == true,
      indestructibleClutch = profileData.durabilityConfig.indestructibleClutch == true
    }
  end
  if type(profileData.alsConfig) == "table" then
    ctx.alsCfg = antiLag.sanitizeConfig(profileData.alsConfig, ctx.baseline, ctx.device.maxRPM)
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
  else
    applyContextConfig(ctx, ctx.activeConfig, false, false)
  end

  -- Apply automatic cold soak on spawn if user enabled startColdOnSpawn!
  if ctx.coldCfg.enabled and ctx.coldCfg.startColdOnSpawn then
    coldStart.triggerColdSoak(ctx.coldState, ctx.device, ctx.baseline, ctx.coldCfg, fp, false)
  end
  return true
end

-- ==================== NATIVE ANTI-LAG (ALS) & 2-STEP APIS ====================

function M.setAlsEnabled(enabled, silent)
  if not isInitialized then initVehicleEngines() end
  local activeCtx = getActiveContext()
  if not activeCtx then
    if not silent then
      notify(
        isTr() and "Anti-Lag: Bu araçta içten yanmalı motor yok" or "Anti-Lag: No combustion engine detected",
        "vehicle.universalEcu.als",
        "exhaustMuffler",
        3
      )
    end
    return false
  end
  local lastOk, msg, icon = false, nil, nil
  for _, ctx in pairs(engineContexts) do
    local ok, m, ic = antiLag.setEnabled(ctx.alsState, ctx.alsCfg, ctx.device, enabled == true, isTr())
    if ctx == activeCtx then
      lastOk, msg, icon = ok, m, ic
    end
  end
  if not silent and msg then
    notify(msg, "vehicle.universalEcu.als", icon or "exhaustMuffler", 2.8)
  end
  antiLag.exportElectrics(activeCtx.alsState, activeCtx.alsCfg)
  emitFullStateToUI()
  emitTelemetryToUI()
  return lastOk
end

function M.toggleAls(silent)
  if not isInitialized then initVehicleEngines() end
  local ctx = getActiveContext()
  if not ctx then return M.setAlsEnabled(true, silent) end
  return M.setAlsEnabled(not ctx.alsState.isEnabled, silent)
end

function M.setAlsMode(modeId, silent)
  if not isInitialized then initVehicleEngines() end
  local activeCtx = getActiveContext()
  if not activeCtx then return false end
  local lastOk, msg, icon = false, nil, nil
  for _, ctx in pairs(engineContexts) do
    local ok, m, ic = antiLag.setMode(ctx.alsState, ctx.alsCfg, ctx.device, modeId, isTr())
    if ctx == activeCtx then
      lastOk, msg, icon = ok, m, ic
    end
  end
  notifyGESaveProfile(activeCtx, true)
  if not silent and msg then
    notify(msg, "vehicle.universalEcu.als", icon or "exhaustMuffler", 2.8)
  end
  antiLag.exportElectrics(activeCtx.alsState, activeCtx.alsCfg)
  emitFullStateToUI()
  emitTelemetryToUI()
  return lastOk
end

function M.cycleAlsMode(silent)
  if not isInitialized then initVehicleEngines() end
  local activeCtx = getActiveContext()
  if not activeCtx then return false end
  local lastOk, msg, icon = false, nil, nil
  for _, ctx in pairs(engineContexts) do
    local ok, m, ic = antiLag.cycleMode(ctx.alsState, ctx.alsCfg, ctx.device, isTr())
    if ctx == activeCtx then
      lastOk, msg, icon = ok, m, ic
    end
  end
  notifyGESaveProfile(activeCtx, true)
  if not silent and msg then
    notify(msg, "vehicle.universalEcu.als", icon or "exhaustMuffler", 2.8)
  end
  antiLag.exportElectrics(activeCtx.alsState, activeCtx.alsCfg)
  emitFullStateToUI()
  emitTelemetryToUI()
  return lastOk
end

function M.setAlsLaunch(enabled, silent)
  if not isInitialized then initVehicleEngines() end
  local activeCtx = getActiveContext()
  if not activeCtx then
    if not silent then
      notify(
        isTr() and "2-Step Launch: Bu araçta içten yanmalı motor yok" or "2-Step Launch: No combustion engine detected",
        "vehicle.universalEcu.alsLaunch",
        "powerGauge05",
        2.5
      )
    end
    return false
  end
  local lastOk, msg, icon = false, nil, nil
  for _, ctx in pairs(engineContexts) do
    local ok, m, ic = antiLag.setLaunchControl(ctx.alsState, ctx.alsCfg, ctx.device, enabled == true, isTr())
    if ctx == activeCtx then
      lastOk, msg, icon = ok, m, ic
    end
  end
  if not silent and msg then
    notify(msg, "vehicle.universalEcu.alsLaunch", icon or "powerGauge05", 3.0)
  end
  antiLag.exportElectrics(activeCtx.alsState, activeCtx.alsCfg)
  emitFullStateToUI()
  emitTelemetryToUI()
  return lastOk
end

function M.toggleAlsLaunch(silent)
  if not isInitialized then initVehicleEngines() end
  local ctx = getActiveContext()
  if not ctx then return M.setAlsLaunch(true, silent) end
  return M.setAlsLaunch(not ctx.alsState.launchEnabled, silent)
end

function M.changeAlsLaunchRPM(delta, silent)
  if not isInitialized then initVehicleEngines() end
  local activeCtx = getActiveContext()
  if not activeCtx then return false end
  local lastOk, msg, icon = false, nil, nil
  for _, ctx in pairs(engineContexts) do
    local ok, m, ic = antiLag.changeLaunchRPM(ctx.alsState, ctx.alsCfg, delta, isTr())
    if ctx == activeCtx then
      lastOk, msg, icon = ok, m, ic
    end
  end
  notifyGESaveProfile(activeCtx, true)
  if not silent and msg then
    notify(msg, "vehicle.universalEcu.alsRpm", icon or "powerGauge05", 2.0)
  end
  emitFullStateToUI()
  emitTelemetryToUI()
  return lastOk
end

function M.setAlsLaunchRPM(rpm, silent)
  if not isInitialized then initVehicleEngines() end
  local activeCtx = getActiveContext()
  if not activeCtx or type(rpm) ~= "number" then return false end
  local lastOk, msg, icon = false, nil, nil
  for _, ctx in pairs(engineContexts) do
    local ok, m, ic = antiLag.setLaunchRPM(ctx.alsState, ctx.alsCfg, rpm, isTr())
    if ctx == activeCtx then
      lastOk, msg, icon = ok, m, ic
    end
  end
  if not silent then
    notifyGESaveProfile(activeCtx, true)
    if msg then
      notify(msg, "vehicle.universalEcu.alsRpm", icon or "powerGauge05", 2.0)
    end
  end
  emitFullStateToUI()
  emitTelemetryToUI()
  return lastOk
end

function M.setAlsManualHold(held)
  if not isInitialized then initVehicleEngines() end
  local activeCtx = getActiveContext()
  if not activeCtx then
    if held then
      notify(
        isTr() and "Rolling Anti-Lag: Bu araçta içten yanmalı motor yok" or "Rolling Anti-Lag: No combustion engine detected",
        "vehicle.universalEcu.als",
        "exhaustMuffler",
        2.0
      )
    end
    return false
  end
  for _, ctx in pairs(engineContexts) do
    antiLag.setManualHold(ctx.alsState, ctx.device, held == true)
  end
  antiLag.exportElectrics(activeCtx.alsState, activeCtx.alsCfg)
  emitFullStateToUI()
  emitTelemetryToUI()
  return true
end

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

local function onExtensionLoaded()
  if not isInitialized then
    initVehicleEngines()
  end
  if isSupported and enablePhysicsStepHook then
    enablePhysicsStepHook()
  end
end

local function onVehicleLoaded()
  initVehicleEngines()
  if isSupported then
    if enablePhysicsStepHook then
      enablePhysicsStepHook()
    end
    emitFullStateToUI()
  end
end

local function onPhysicsStep(dtPhys)
  if not isSupported then return end
  for _, ctx in pairs(engineContexts) do
    if ctx.alsState and (ctx.alsState.sparkCutArmed or ctx.alsState.sparkCutLatched) then
      antiLag.onPhysicsStep(ctx.alsState, ctx.device, dtPhys)
    end
  end
end

local function onReset()
  pendingReapplyAfterReset = true
  runtime.resetCachedShiftPoints()
  for _, ctx in pairs(engineContexts) do
    telemetry.resetSessionPeaks(ctx.telemetryState)
    ctx.wearState.boostDerateFrac = 0
    ctx.wearState.torqueLimitCoef = 1.0
    ctx.wearState.limpRevLimitRPM = nil
    ctx.wearState.limpLatched = false
    exhaustValve.forceRefresh(ctx.valveState)
    antiLag.onReset(ctx.alsState, ctx.alsCfg, ctx.device)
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

  if pendingReapplyAfterReset then
    pendingReapplyAfterReset = false
    for _, ctx in pairs(engineContexts) do
      local extras = getContextExtras(ctx)
      runtime.applyConfiguration(ctx.device, ctx.baseline, ctx.activeConfig, extras)
      antiLag.syncAfterTune(ctx.alsState, ctx.alsCfg, ctx.device, ctx.baseline)
      ctx.currentDyno = analyzer.extractDynoSummary(ctx.device) or ctx.baseline.stockDyno
      if ctx.coldCfg.enabled and ctx.coldCfg.startColdOnSpawn then
        coldStart.triggerColdSoak(ctx.coldState, ctx.device, ctx.baseline, ctx.coldCfg, extras.fuelProfile, false)
      end
    end
    emitFullStateToUI()
  end

  local trLang = isTr()
  for _, ctx in pairs(engineContexts) do
    local fuelProfile = raceFuel.getFuelProfile(ctx.fuelId, ctx.baseline, ctx.fuelQuality)
    telemetry.updateGFX(ctx.telemetryState, ctx.device, ctx.baseline, ctx.activeConfig, dt, fuelProfile, ctx.coldState)
    coldStart.updateGFX(ctx.coldState, ctx.device, ctx.baseline, ctx.coldCfg, fuelProfile, dt)
    exhaustValve.updateGFX(ctx.valveState, ctx.device, ctx.baseline, ctx.valveCfg, ctx.activeConfig.stageId, ctx.coldState.barkFrac, dt)
    advancedRevLimiter.updateGFX(ctx.revState, ctx.device, ctx.baseline, ctx.revCfg, ctx.valveState.valveOpenFrac, fuelProfile, dt)
    wearThermals.updateGFX(ctx.wearState, ctx.device, ctx.baseline, ctx.activeConfig, dt, fuelProfile, ctx.durabilityCfg)
    runtime.updateRuntimeGFX(ctx.device, ctx.baseline, ctx.activeConfig, ctx.wearState, ctx.wearState, ctx.coldState, ctx.valveState, fuelProfile, dt, ctx.durabilityCfg)
    antiLag.updateGFX(ctx.alsState, ctx.alsCfg, ctx.device, ctx.baseline, dt, trLang, notify)
  end

  local activeCtx = getActiveContext()
  if activeCtx then
    antiLag.exportElectrics(activeCtx.alsState, activeCtx.alsCfg)
  end

  telemetrySendTimer = telemetrySendTimer + dt
  if telemetrySendTimer >= TELEMETRY_INTERVAL then
    telemetrySendTimer = 0
    emitTelemetryToUI()
  end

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

M.onExtensionLoaded = onExtensionLoaded
M.onVehicleLoaded = onVehicleLoaded
M.onPhysicsStep = onPhysicsStep
M.onReset = onReset
M.onPlayersChanged = onPlayersChanged
M.updateGFX = updateGFX

return M
