-- Universal ECU Tuning System - Game Engine (GE) Manager Extension
-- Handles persistent per-vehicle profiles on disk, UI preference storage,
-- vehicle focus synchronization, and safe Lua hot-reload recovery.

local M = {}

local PROFILE_DIR = "settings/universalEcuTuner"
local PROFILES_FILE = PROFILE_DIR .. "/profiles.json"
local PREFS_FILE = PROFILE_DIR .. "/prefs.json"

local profilesDb = {
  version = 1,
  profiles = {}
}

local uiPrefs = {
  lang = "en",
  unitPressure = "psi",
  unitPower = "hp",
  unitTemp = "c",
  gaugesHidden = false
}

local uiHidden = false
local loaded = false

function M.notify(msg, category, icon, ttl)
  if type(msg) ~= "string" or msg == "" then return end
  if guihooks and guihooks.message then
    guihooks.message(msg, ttl or 3, category or "vehicle.universalEcu.info", icon or "cogs")
  end
end

local function pushLangToVehicle(veh)
  if not veh or not veh.queueLuaCommand then return end
  veh:queueLuaCommand(string.format(
    "if extensions.universalEcu and extensions.universalEcu.setUiLang then extensions.universalEcu.setUiLang(%q) end",
    uiPrefs.lang or "en"
  ))
end

local function ensureDir()
  if FS and FS.directoryExists and not FS:directoryExists(PROFILE_DIR) then
    FS:directoryCreate(PROFILE_DIR, true)
  end
end

local function loadFromDisk()
  if loaded then return end
  loaded = true

  if jsonReadFile then
    local data = jsonReadFile(PROFILES_FILE)
    if type(data) == "table" and type(data.profiles) == "table" then
      profilesDb = data
    end
    local prefs = jsonReadFile(PREFS_FILE)
    if type(prefs) == "table" then
      if prefs.lang == "en" or prefs.lang == "tr" then uiPrefs.lang = prefs.lang end
      if prefs.unitPressure == "psi" or prefs.unitPressure == "bar" then uiPrefs.unitPressure = prefs.unitPressure end
      if prefs.unitPower == "hp" or prefs.unitPower == "kw" then uiPrefs.unitPower = prefs.unitPower end
      if prefs.unitTemp == "c" or prefs.unitTemp == "f" then uiPrefs.unitTemp = prefs.unitTemp end
      if type(prefs.gaugesHidden) == "boolean" then uiPrefs.gaugesHidden = prefs.gaugesHidden end
    end
  end
end

local function saveProfilesToDisk()
  ensureDir()
  if jsonWriteFile then
    local ok = jsonWriteFile(PROFILES_FILE, profilesDb, true, nil, true)
    if not ok then
      -- Fallback without atomic rename if filesystem blocks rename
      jsonWriteFile(PROFILES_FILE, profilesDb, true)
    end
  end
end

local function savePrefsToDisk()
  ensureDir()
  if jsonWriteFile then
    local ok = jsonWriteFile(PREFS_FILE, uiPrefs, true, nil, true)
    if not ok then
      jsonWriteFile(PREFS_FILE, uiPrefs, true)
    end
  end
end

local function buildProfilesSummary()
  loadFromDisk()
  local list = {}
  for key, p in pairs(profilesDb.profiles) do
    if type(p) == "table" then
      list[#list + 1] = {
        profileKey = key,
        vehicleModel = p.vehicleModel or "unknown",
        enginePart = p.enginePart or p.engineName or "mainEngine",
        activeStageId = p.activeStageId or "stock",
        wearPercent = p.wearPercent or 0,
        updatedAt = p.updatedAt or 0
      }
    end
  end
  table.sort(list, function(a, b)
    return (a.updatedAt or 0) > (b.updatedAt or 0)
  end)
  return list
end

local function emitPrefsAndProfilesToUI()
  if not guihooks or not guihooks.trigger then return end
  guihooks.trigger("UniversalEcuPrefs", uiPrefs)
  guihooks.trigger("UniversalEcuUiVisibility", { hidden = uiHidden })
  guihooks.trigger("UniversalEcuProfiles", {
    count = #buildProfilesSummary(),
    profiles = buildProfilesSummary()
  })
end

function M.toggleUiVisibility()
  loadFromDisk()
  uiHidden = not uiHidden
  if guihooks and guihooks.trigger then
    guihooks.trigger("UniversalEcuUiVisibility", { hidden = uiHidden })
  end
  local isTr = (uiPrefs.lang == "tr")
  local msg
  if uiHidden then
    msg = isTr
      and "Universal ECU arayüzü gizlendi — geri açmak için [action=universalEcu_toggleUi] tuşuna basın"
      or "Universal ECU UI hidden — press [action=universalEcu_toggleUi] to restore"
  else
    msg = isTr
      and "Universal ECU arayüzü açıldı ([action=universalEcu_toggleUi])"
      or "Universal ECU UI restored ([action=universalEcu_toggleUi])"
  end
  M.notify(msg, "vehicle.universalEcu.ui", "cogs", 3.5)
  return uiHidden
end

function M.getUiHidden()
  return uiHidden
end

-- Called by Vehicle Lua when a vehicle spawns and initializes universalEcu
function M.onVehicleRequestProfile(vehId, profileKey, engineName)
  loadFromDisk()
  if not vehId or not profileKey then return end
  local saved = profilesDb.profiles[profileKey]
  if not saved then return end

  local veh = scenetree and scenetree.findObjectById and scenetree.findObjectById(vehId)
  if not veh then
    veh = be and be:getObjectByID(vehId)
  end
  if not veh or not veh.queueLuaCommand then return end

  local serialized = serialize(saved)
  veh:queueLuaCommand(string.format(
    "if extensions.universalEcu then extensions.universalEcu.applySavedProfile(%q, %s) end",
    engineName or "mainEngine",
    serialized
  ))
end

-- Called by Vehicle Lua whenever a tune, custom map, wear milestone, or benchmark changes
function M.onVehicleSaveProfile(vehId, profileData, silent)
  loadFromDisk()
  if type(profileData) ~= "table" or type(profileData.profileKey) ~= "string" or profileData.profileKey == "" then
    return
  end

  local key = profileData.profileKey
  profileData.updatedAt = os.time()
  profilesDb.profiles[key] = profileData
  saveProfilesToDisk()
  emitPrefsAndProfilesToUI()

  if not silent then
    log("I", "universalEcuManager", "Saved persistent ECU profile: " .. tostring(key))
  end
end

function M.deleteProfile(profileKey, silent)
  loadFromDisk()
  if type(profileKey) ~= "string" then return end
  if profilesDb.profiles[profileKey] then
    local model = profilesDb.profiles[profileKey].vehicleModel or profileKey
    profilesDb.profiles[profileKey] = nil
    saveProfilesToDisk()
    emitPrefsAndProfilesToUI()
    if not silent then
      local isTr = (uiPrefs.lang == "tr")
      M.notify(
        isTr and ("ECU Profili silindi: " .. string.upper(tostring(model))) or ("ECU Profile deleted: " .. string.upper(tostring(model))),
        "vehicle.universalEcu.profile",
        "cogs",
        3
      )
    end
  end
end

function M.setUiPrefs(newPrefs, notifyText, notifyIcon)
  loadFromDisk()
  if type(newPrefs) ~= "table" then return end
  if newPrefs.lang == "en" or newPrefs.lang == "tr" then uiPrefs.lang = newPrefs.lang end
  if newPrefs.unitPressure == "psi" or newPrefs.unitPressure == "bar" then uiPrefs.unitPressure = newPrefs.unitPressure end
  if newPrefs.unitPower == "hp" or newPrefs.unitPower == "kw" then uiPrefs.unitPower = newPrefs.unitPower end
  if newPrefs.unitTemp == "c" or newPrefs.unitTemp == "f" then uiPrefs.unitTemp = newPrefs.unitTemp end
  if type(newPrefs.gaugesHidden) == "boolean" then uiPrefs.gaugesHidden = newPrefs.gaugesHidden end
  savePrefsToDisk()
  emitPrefsAndProfilesToUI()
  if be and be.getPlayerVehicle then
    pushLangToVehicle(be:getPlayerVehicle(0))
  end
  if type(notifyText) == "string" and notifyText ~= "" then
    M.notify(notifyText, "vehicle.universalEcu.prefs", notifyIcon or "cogs", 2.5)
  end
end

function M.requestManagerData()
  loadFromDisk()
  emitPrefsAndProfilesToUI()
  M.requestActiveVehicleSync()
end

function M.requestActiveVehicleSync()
  if not be or not be.getPlayerVehicle then return end
  local veh = be:getPlayerVehicle(0)
  if veh and veh.queueLuaCommand then
    veh:queueLuaCommand(string.format(
      "if not extensions.universalEcu then extensions.loadAtRoot('extensions/auto/universalEcu', '') end; if extensions.universalEcu then if extensions.universalEcu.setUiLang then extensions.universalEcu.setUiLang(%q) end; extensions.universalEcu.requestState() end",
      uiPrefs.lang or "en"
    ))
  end
end

-- ============================================================================
-- GE Lifecycle Hooks
-- ============================================================================

function M.onExtensionLoaded()
  loadFromDisk()
  if core_input_actions and core_input_actions.onFileChanged then
    core_input_actions.onFileChanged("/lua/ge/extensions/core/input/actions/universalEcu.json")
  end
  if core_input_bindings and core_input_bindings.forceRefresh then
    core_input_bindings.forceRefresh(0.1)
  end
  log("I", "universalEcuManager", "Universal ECU Tuning System GE manager loaded.")
end

function M.onVehicleSpawned(vehId)
  loadFromDisk()
  if not vehId then return end
  local veh = be and be:getObjectByID(vehId)
  if veh and veh.queueLuaCommand then
    -- Safety net: auto/universalEcu loads automatically on spawn, but this ensures
    -- hot-activation of the mod on already-running sessions works seamlessly too.
    veh:queueLuaCommand("if not extensions.universalEcu then extensions.loadAtRoot('extensions/auto/universalEcu', '') end")
  end
end

function M.onVehicleSwitched(oldId, newId, player)
  if player and player ~= 0 then return end
  if newId and newId >= 0 then
    local veh = be and be:getObjectByID(newId)
    if veh and veh.queueLuaCommand then
      pushLangToVehicle(veh)
      veh:queueLuaCommand("if extensions.universalEcu then extensions.universalEcu.requestState() end")
    end
  end
  emitPrefsAndProfilesToUI()
end

function M.onSerialize()
  return {
    profilesDb = profilesDb,
    uiPrefs = uiPrefs,
    uiHidden = uiHidden
  }
end

function M.onDeserialized(data)
  if type(data) == "table" then
    if type(data.profilesDb) == "table" then profilesDb = data.profilesDb end
    if type(data.uiPrefs) == "table" then uiPrefs = data.uiPrefs end
    if type(data.uiHidden) == "boolean" then uiHidden = data.uiHidden end
    loaded = true
  end
end

return M
