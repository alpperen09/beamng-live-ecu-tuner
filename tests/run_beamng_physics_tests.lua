-- Universal ECU Tuning System - Real BeamNG.drive v0.40 Physics & Integration Test Suite
-- Executed by tests/run_tests.py inside BeamNG's REAL Bin64/console.x64.exe LuaJIT 5.1 VM
-- against BeamNG's ACTUAL combustionEngine.lua, turbocharger.lua, supercharger.lua,
-- and combustionEngineThermals.lua!

-- BeamNG console VFS resolves relative paths like "lua/vehicle/?.lua"
package.path = "lua/vehicle/?.lua;lua/common/?.lua;lua/ge/?.lua;" .. package.path

-- Register our mod's verbatim source files from MOD_SOURCES (injected by run_tests.py)
assert(type(MOD_SOURCES) == "table", "MOD_SOURCES must be injected by tests/run_tests.py")
table.insert(package.loaders, 1, function(modname)
  local rel = modname:gsub("%.", "/")
  local keys = {
    "lua/vehicle/" .. rel .. ".lua",
    "lua/vehicle/extensions/auto/" .. rel .. ".lua",
    "lua/ge/extensions/" .. rel .. ".lua"
  }
  for _, k in ipairs(keys) do
    if MOD_SOURCES[k] then
      local chunk, err = loadstring(MOD_SOURCES[k], "@" .. k)
      if not chunk then error(err) end
      return chunk
    end
  end
  return nil
end)

-- Minimal BeamNG Vehicle VM globals required by real combustionEngine / turbocharger / supercharger / thermals
ffi = require("ffi")
bit = require("bit")
settings = { getValue = function(_, defaultVal) return defaultVal end }

function nop() end
function log(level, tag, msg)
  if level == "E" then
    io.write(string.format("[LUA-ERR][%s] %s\n", tostring(tag), tostring(msg)))
  end
end

-- Load BeamNG's real common + vehicle utilities!
require("mathlib")
require("filters")
require("controlSystems")
require("utils")
require("ve_utils")

-- Re-require helper (same as BeamNG vehicle VM)
function rerequire(moduleName)
  package.loaded[moduleName] = nil
  return require(moduleName)
end

-- Mock thin C++ obj/gui/damageTracker/electrics/powertrain/energyStorage/fire/sensors bridge
local triggeredEvents = {}
local geQueuedCommands = {}
local activePowertrainDevices = {}
local playedSfxCalls = {}
local spawnedParticles = {}
local playedFollowSounds = {}
local physicsStepHookEnabled = false

function enablePhysicsStepHook()
  physicsStepHookEnabled = true
end

objectId = 101
playerInfo = { firstPlayerSeated = true, anyPlayerSeated = true }

input = { throttle = 0, brake = 0, clutch = 0, parkingbrake = 0 }

obj = {
  getId = function() return objectId end,
  getRelativeAirDensity = function() return 1.0 end,
  getEnvTemperature = function() return 293.15 end, -- 20 C
  getEnvPressure = function() return 101325 end,
  getGravity = function() return -9.81 end,
  getFrontAirflowSpeed = function() return 18.0 end,
  getGroundSpeed = function() return electrics and electrics.values and electrics.values.airspeed or 20.0 end,
  getVelocity = function()
    local spd = electrics and electrics.values and electrics.values.airspeed or 20.0
    return { length = function() return spd end }
  end,
  inWater = function() return false end,
  applyTorqueAxisCouple = nop,
  addParticleByNodesRelative = function(_, n1, n2, vel, pType, w, cnt)
    table.insert(spawnedParticles, { n1 = n1, n2 = n2, pType = pType })
  end,
  createSFXSource = function() return 1 end,
  createSFXSource2 = function() return 1 end,
  setVolume = nop,
  setVolumePitch = nop,
  setVolumePitchCT = nop,
  playSFX = nop,
  playSFXOnceCT = function(_, sample, node, vol, pitch, color, delay)
    table.insert(playedSfxCalls, { sample = sample, node = node, vol = vol, pitch = pitch, color = color })
  end,
  stopSFX = nop,
  cutSFX = nop,
  queueGameEngineLua = function(_, cmd)
    table.insert(geQueuedCommands, cmd)
  end
}

local sentMessages = {}
guihooks = {
  trigger = function(name, data)
    triggeredEvents[name] = data
  end,
  message = function(msg, ttl, category, icon)
    table.insert(sentMessages, { msg = msg, ttl = ttl, category = category, icon = icon })
  end,
  messageForSeatedPlayers = nop,
  send = nop
}
gui = guihooks
streams = { willSend = function() return false end, drawGraph = nop }
sounds = {
  usesOldCustomSounds = false,
  hzToFMODHz = function(x) return x end,
  createSoundObj = function() return { setVolumePitch = nop } end,
  playSoundOnceFollowNode = function(event, node, vol)
    table.insert(playedFollowSounds, { event = event, node = node, vol = vol })
  end,
  disableOldEngineSounds = nop
}
bdebug = { clearTypeNodeDebugText = nop, setNodeDebugText = nop }
fire = { getClosestHotNodeTempDistance = function() return 20, 100 end }
sensors = { gx2 = 0, gy2 = 0, gz2 = -9.81 }
beamstate = { deformGroupDamage = {} }
controller = { mainController = nil }
core_quickAccess = { addEntry = nop }

local damageState = {}
damageTracker = {
  setDamage = function(group, name, val)
    damageState[group .. "." .. name] = val
  end,
  getDamage = function(group, name)
    return damageState[group .. "." .. name]
  end
}

electrics = {
  setIgnitionLevel = function(lvl)
    electrics.values.ignitionLevel = lvl
  end,
  values = {
    ignitionLevel = 2,
    throttle = 0,
    throttleFactor = 1,
    brake = 0,
    gearIndex = 1,
    gear = "1",
    wheelspeed = 20,
    airspeed = 20,
    boost = 0,
    boostMax = 0,
    turboBoost = 0,
    turboBoostMax = 0,
    superchargerBoost = 0,
    superchargerBoostMax = 0,
    fuel = 1.0,
    isShifting = false
  }
}

energyStorage = {
  getStorage = function(name)
    return {
      name = name,
      type = "fuelTank",
      energyType = "gasoline",
      storedEnergy = 1.5e9,
      remainingRatio = 1.0
    }
  end
}

powertrain = {
  currentGravity = -9.81,
  stabilityCoef = 250,
  engineData = {},
  calculateTreeInertia = nop,
  dumpsDeviceData = function() return "" end,
  getDevice = function(name) return activePowertrainDevices[name] end,
  getDevicesByCategory = function(cat)
    local out = {}
    for _, d in pairs(activePowertrainDevices) do
      if d.deviceCategories and d.deviceCategories[cat] then
        table.insert(out, d)
      end
    end
    return out
  end,
  getEngineSoundID = function() return 1 end
}

-- Load real BeamNG combustionEngine factory!
local combustionEngineFactory = require("powertrain/combustionEngine")

-- Test assertion helpers
local passed = 0
local failed = 0
local function check(cond, msg)
  if cond then
    passed = passed + 1
    print(string.format("  [PASS] %s", msg))
  else
    failed = failed + 1
    print(string.format("  [FAIL] %s", msg))
  end
end

local function makeEngineVehicle(spec)
  activePowertrainDevices = {}
  powertrain.engineData = {}
  damageState = {}
  triggeredEvents = {}
  geQueuedCommands = {}
  playedSfxCalls = {}
  spawnedParticles = {}
  playedFollowSounds = {}
  physicsStepHookEnabled = false

  input.throttle = 0
  input.brake = 0
  input.clutch = 0
  input.parkingbrake = 0

  electrics.values.ignitionLevel = 2
  electrics.values.throttle = 0
  electrics.values.throttleOverride = nil
  electrics.values.throttleFactor = 1
  electrics.values.brake = 0
  electrics.values.parkingbrake = 0
  electrics.values.clutchRatio = 1
  electrics.values.gearIndex = 1
  electrics.values.gear = "1"
  electrics.values.boost = 0
  electrics.values.boostMax = 0
  electrics.values.turboBoost = 0
  electrics.values.turboBoostMax = 0
  electrics.values.superchargerBoost = 0
  electrics.values.superchargerBoostMax = 0
  electrics.values.wheelspeed = 15
  electrics.values.airspeed = 15
  electrics.values.isShifting = false

  local engineJbeam = deepcopy(spec.mainEngine)
  engineJbeam.name = engineJbeam.name or "mainEngine"
  engineJbeam.type = "combustionEngine"
  engineJbeam.inputName = ""
  engineJbeam.inputIndex = 1
  engineJbeam.torqueReactionNodes_nodes = {0, 1, 2}
  engineJbeam.engineBlock = { _engineGroup_nodes = {0, 1} }

  v = {
    vehicleDirectory = "vehicles/" .. spec.model .. "/",
    config = {
      partConfigFilename = spec.config or (spec.model .. "_base.pc"),
      parts = { [spec.model .. "_engine"] = spec.enginePart }
    },
    data = {
      vehicleDirectory = "vehicles/" .. spec.model .. "/",
      refNodes = { [0] = { ref = 0 } },
      nodes = {
        [0] = { cid = 0, pos = {x=0,y=0,z=0}, nodeWeight = 10, isExhaust = true },
        [1] = { cid = 1, pos = {x=0,y=1,z=0}, nodeWeight = 10 },
        [2] = { cid = 2, pos = {x=1,y=0,z=0}, nodeWeight = 10 }
      },
      beams = {
        [0] = { cid = 0, id1 = 0, id2 = 1, isExhaust = true }
      },
      mainEngine = engineJbeam
    }
  }

  if spec.turbocharger then
    v.data.turbocharger = deepcopy(spec.turbocharger)
    engineJbeam.turbocharger = "turbocharger"
  end
  if spec.supercharger then
    v.data.supercharger = deepcopy(spec.supercharger)
    engineJbeam.supercharger = "supercharger"
  end

  local dev = nil
  if not spec.isElectricOnly then
    dev = combustionEngineFactory.new(engineJbeam)
    dev:validate()
    dev.outputAV1 = (dev.idleRPM or 800) * 0.104719755
    activePowertrainDevices.mainEngine = dev
  else
    activePowertrainDevices.mainMotor = {
      name = "mainMotor",
      type = "electricMotor",
      deviceCategories = { engine = true }
    }
  end

  activePowertrainDevices.gearbox = {
    name = "gearbox",
    type = spec.gearboxType or "manualGearbox",
    minGearIndex = -1,
    maxGearIndex = spec.maxGearIndex or 6,
    gearRatios = spec.gearRatios or { [-1] = -3.2, [0] = 0, [1] = 3.5, [2] = 2.1, [3] = 1.45, [4] = 1.05, [5] = 0.82, [6] = 0.68 }
  }

  -- Freshly load universalEcu extension for this vehicle
  package.loaded["universalEcu"] = nil
  package.loaded["universalEcu/ecuRuntime"] = nil
  local ecu = require("universalEcu")
  ecu.onVehicleLoaded()
  return ecu, dev, engineJbeam
end

-- Helper: simulate N physics + GFX steps at given RPM, gear, throttle
local function simulateSteadyState(ecu, dev, targetRPM, gearIndex, throttleVal, seconds)
  local dtGfx = 1 / 60
  local subSteps = 10
  local dtPhys = dtGfx / subSteps
  local targetAV = targetRPM * 0.104719755
  local frames = math.floor(seconds / dtGfx)

  for _ = 1, frames do
    electrics.values.gearIndex = gearIndex
    electrics.values.gear = tostring(gearIndex)
    electrics.values.throttle = throttleVal
    electrics.values.boost = (electrics.values.turboBoost or 0) + (electrics.values.superchargerBoost or 0)
    electrics.values.boostMax = math.max(electrics.values.turboBoostMax or 0, electrics.values.superchargerBoostMax or 0)

    ecu.updateGFX(dtGfx)
    dev:updateGFX(dtGfx)

    for _ = 1, subSteps do
      dev.outputAV1 = targetAV
      dev.outputRPM = targetRPM
      dev:torqueUpdate(dtPhys)
    end
    dev.outputAV1 = targetAV
    dev.outputRPM = targetRPM
  end
  electrics.values.boost = (electrics.values.turboBoost or 0) + (electrics.values.superchargerBoost or 0)
  return dev.combustionTorque, electrics.values.boost
end

-- ============================================================================
-- TEST 1: COMPILE & SYNTAX CHECK OF ALL MOD LUA FILES + GLOBAL LEAK GUARD
-- ============================================================================
print("\n=== TEST 1: LUA SYNTAX & MODULE COMPILE CHECK ===")
for fpath, content in pairs(MOD_SOURCES) do
  local chunk, err = loadstring(content, "@" .. fpath)
  check(chunk ~= nil, "Syntax OK: " .. fpath .. (err and (" -> " .. tostring(err)) or ""))
end

-- ============================================================================
-- REALISTIC VEHICLE ARCHETYPES (modeled from real BeamNG v0.40 stock JBEAMs)
-- ============================================================================
local vehicles = {
  na_covet = {
    model = "covet", enginePart = "covet_engine_1.5",
    mainEngine = {
      torque = { {"rpm","torque"}, {0,0}, {500,75}, {1000,105}, {2000,122}, {3500,136}, {5000,142}, {6000,138}, {7000,126}, {8000,90} },
      idleRPM = 800, maxRPM = 7000, maxPhysicalRPM = 7700, hasRevLimiter = true, revLimiterType = "rpmDrop",
      inertia = 0.08, friction = 10, dynamicFriction = 0.022, engineBrakeTorque = 30,
      burnEfficiency = { {0, 0.12}, {0.05, 0.32}, {0.4, 0.44}, {0.7, 0.51}, {1, 0.38} },
      requiredEnergyType = "gasoline", thermalsEnabled = true, engineBlockMaterial = "aluminum",
      cylinderWallTemperatureDamageThreshold = 130, maxTorqueRating = 190, maxOverTorqueDamage = 300,
      instantAfterFireCoef = 0.3, sustainedAfterFireCoef = 0.3
    }
  },
  turbo_vivace = {
    model = "vivace", enginePart = "vivace_engine_i5_2.5_petrol",
    mainEngine = {
      torque = { {"rpm","torque"}, {0,0}, {600,120}, {1000,175}, {2000,210}, {3500,235}, {5000,245}, {6500,228}, {7200,205}, {8000,160} },
      idleRPM = 800, maxRPM = 7000, maxPhysicalRPM = 7800, hasRevLimiter = true, revLimiterType = "timeBased",
      inertia = 0.11, friction = 13, dynamicFriction = 0.024, engineBrakeTorque = 36,
      burnEfficiency = { {0, 0.14}, {0.05, 0.33}, {0.4, 0.43}, {0.7, 0.47}, {1, 0.35} },
      requiredEnergyType = "gasoline", thermalsEnabled = true, engineBlockMaterial = "aluminum",
      cylinderWallTemperatureDamageThreshold = 145, maxTorqueRating = 620, maxOverTorqueDamage = 500,
      instantAfterFireCoef = 0.5, sustainedAfterFireCoef = 0.4
    },
    turbocharger = {
      wastegateStart = 12.0, wastegateLimit = 13.0,
      maxExhaustPower = 1500, backPressureCoef = 0.0000005, frictionCoef = 20.5, inertia = 0.4,
      pressureRatePSI = 25, damageThresholdTemperature = 700,
      pressurePSI = { {0,-2}, {30000,0}, {60000,14}, {90000,19}, {150000,24}, {200000,29}, {250000,34} },
      engineDef = { {0,0,0}, {1000,0.70,0.3}, {2000,0.70,0.45}, {3500,0.68,0.65}, {5000,0.70,0.85}, {6500,0.62,1.0}, {8000,0.45,1.0} }
    }
  },
  turbo_race_stressed = {
    model = "scintilla_mod", enginePart = "race_tt_v8",
    mainEngine = {
      torque = { {"rpm","torque"}, {0,0}, {1000,260}, {2500,350}, {4500,410}, {6500,425}, {8000,395}, {8800,350} },
      idleRPM = 950, maxRPM = 8500, maxPhysicalRPM = 9100, hasRevLimiter = true, revLimiterType = "timeBased",
      inertia = 0.12, friction = 18, dynamicFriction = 0.025, engineBrakeTorque = 50,
      burnEfficiency = { {0, 0.12}, {0.4, 0.36}, {0.7, 0.39}, {1, 0.30} },
      requiredEnergyType = "gasoline", thermalsEnabled = true, engineBlockMaterial = "aluminum",
      cylinderWallTemperatureDamageThreshold = 150, maxTorqueRating = 1050, maxOverTorqueDamage = 600
    },
    turbocharger = {
      wastegateStart = 28.0, wastegateLimit = 29.0,
      maxExhaustPower = 2600, backPressureCoef = 0.0000004, frictionCoef = 22, inertia = 0.45,
      pressureRatePSI = 30, damageThresholdTemperature = 800,
      pressurePSI = { {0,-2}, {40000,4}, {100000,18}, {180000,28}, {240000,33} },
      engineDef = { {0,0,0}, {1500,0.55,0.35}, {3500,0.72,0.7}, {6000,0.75,1.0}, {8500,0.65,1.0}, {9500,0.45,1.0} }
    }
  },
  diesel_vivace = {
    model = "vivace", enginePart = "vivace_engine_i4_2.0_diesel",
    mainEngine = {
      torque = { {"rpm","torque"}, {0,0}, {600,169}, {1000,177}, {2000,195}, {2500,202}, {3000,201}, {4000,195}, {4800,180}, {6000,150} },
      idleRPM = 800, maxRPM = 4800, maxPhysicalRPM = 5300, hasRevLimiter = true, revLimiterType = "soft",
      inertia = 0.2, friction = 14, dynamicFriction = 0.025, engineBrakeTorque = 34,
      burnEfficiency = { {0, 0.20}, {0.05, 0.38}, {0.4, 0.46}, {0.7, 0.49}, {1, 0.30} },
      requiredEnergyType = "diesel", thermalsEnabled = true, engineBlockMaterial = "aluminum",
      cylinderWallTemperatureDamageThreshold = 150, maxTorqueRating = 430, maxOverTorqueDamage = 500,
      instantAfterFireCoef = 0, sustainedAfterFireCoef = 0
    },
    turbocharger = {
      wastegateStart = 18.0, wastegateLimit = 19.0,
      maxExhaustPower = 1100, backPressureCoef = 0.0000006, frictionCoef = 16, inertia = 0.35,
      pressureRatePSI = 22, damageThresholdTemperature = 700,
      pressurePSI = { {0,-1}, {40000,6}, {90000,16}, {160000,26}, {230000,34} },
      engineDef = { {0,0,0}, {800,0.55,0.4}, {1750,0.78,0.85}, {2500,0.76,0.95}, {4000,0.65,1.0}, {5500,0.45,1.0} }
    }
  },
  sc_barstow = {
    model = "barstow", enginePart = "barstow_engine_v8_423_sc", maxGearIndex = 5,
    mainEngine = {
      torque = { {"rpm","torque"}, {0,0}, {600,260}, {1500,360}, {2500,420}, {3500,435}, {4500,410}, {5250,375}, {6500,270} },
      idleRPM = 650, maxRPM = 5250, maxPhysicalRPM = 6400, hasRevLimiter = false, revLimiterType = "rpmDrop",
      inertia = 0.35, friction = 25, dynamicFriction = 0.025, engineBrakeTorque = 90,
      burnEfficiency = { {0, 0.10}, {0.4, 0.28}, {0.7, 0.34}, {1, 0.25} },
      requiredEnergyType = "gasoline", thermalsEnabled = true, engineBlockMaterial = "iron",
      cylinderWallTemperatureDamageThreshold = 150, maxTorqueRating = 750, maxOverTorqueDamage = 400
    },
    supercharger = {
      type = "roots", gearRatio = 1.2, maxRPM = 9600, clutchEngageRPM = 0,
      pressureRatePSI = 250, pressurePSIPer1kRPM = 1.5, crankLossPer1kRPM = 0.035,
      lobes = 2, twistedLobes = false,
      boostController = { {0, 0.2}, {100, 1.0} }
    }
  },
  twincharged_mod = {
    model = "mod_rally_proto", enginePart = "rally_2.0_twincharged",
    mainEngine = {
      torque = { {"rpm","torque"}, {0,0}, {1000,130}, {2500,180}, {4500,205}, {6500,200}, {7500,180} },
      idleRPM = 900, maxRPM = 7500, maxPhysicalRPM = 8300, hasRevLimiter = true, revLimiterType = "timeBased",
      inertia = 0.10, friction = 12, dynamicFriction = 0.022, engineBrakeTorque = 32,
      burnEfficiency = { {0, 0.12}, {0.4, 0.40}, {0.7, 0.44}, {1, 0.33} },
      requiredEnergyType = "gasoline", thermalsEnabled = true, engineBlockMaterial = "iron",
      cylinderWallTemperatureDamageThreshold = 150, maxTorqueRating = 650, maxOverTorqueDamage = 500
    },
    turbocharger = {
      wastegateStart = 14.0, wastegateLimit = 15.0,
      maxExhaustPower = 1400, backPressureCoef = 0.0000005, frictionCoef = 18, inertia = 0.35,
      pressureRatePSI = 25, damageThresholdTemperature = 750,
      pressurePSI = { {0,-1}, {50000,10}, {120000,22}, {200000,32} },
      engineDef = { {0,0,0}, {1500,0.45,0.3}, {3500,0.70,0.75}, {6000,0.72,1.0}, {8000,0.55,1.0} }
    },
    supercharger = {
      type = "screws", gearRatio = 1.3, maxRPM = 12000, clutchEngageRPM = 800, clutchDisengageRPM = 4500,
      pressureRatePSI = 200, pressurePSIPer1kRPM = 1.2, crankLossPer1kRPM = 0.025,
      lobes = 3, boostController = { {0, 0.1}, {100, 1.0} }
    }
  },
  ev_car = {
    model = "vivace_e", enginePart = "ev_motor", isElectricOnly = true, mainEngine = {}
  }
}

-- ============================================================================
-- TEST 2: AUTO-CALIBRATION UNIQUENESS ACROSS ALL 6 ENGINE ARCHETYPES + EV
-- ============================================================================
print("\n=== TEST 2: PER-VEHICLE AUTO-CALIBRATION & NON-UNIFORM SCALING ===")
local stageGains = {}
for name, spec in pairs(vehicles) do
  local ecu, dev = makeEngineVehicle(spec)
  local dbg = ecu.getDebugState()
  if spec.isElectricOnly then
    check(dbg.isSupported == false and dbg.payload.reason == "no_combustion_engine",
      "Electric-only vehicle cleanly reports unsupported without error")
  else
    check(dbg.isSupported == true, name .. ": detected combustion engine (" .. dbg.payload.vehicleInfo.inductionType .. ")")
    local stockHP = dbg.payload.comparison.stock.maxPowerHP
    local stockNm = dbg.payload.comparison.stock.maxTorqueNm
    local stockRPM = dbg.payload.comparison.stock.maxRPM

    ecu.setStage("stage1", false)
    local s1 = ecu.getDebugState().payload.comparison
    ecu.setStage("stage2", false)
    local s2 = ecu.getDebugState().payload.comparison
    ecu.setStage("stage3", false)
    local s3 = ecu.getDebugState().payload.comparison

    print(string.format("    [%s | %s] Stock: %.1f HP / %.1f Nm @ %d RPM -> S1: +%.1f%% | S2: +%.1f%% | S3: +%.1f%% (S3 RPM: %d)",
      name, dbg.payload.vehicleInfo.inductionType, stockHP, stockNm, stockRPM,
      s1.delta.powerPct, s2.delta.powerPct, s3.delta.powerPct, s3.current.maxRPM))

    check(s1.current.maxPowerHP > stockHP and s2.current.maxPowerHP > s1.current.maxPowerHP and s3.current.maxPowerHP > s2.current.maxPowerHP,
      name .. ": monotonic real dyno HP progression (Stock < S1 < S2 < S3)")
    check(s1.current.maxTorqueNm > stockNm and s2.current.maxTorqueNm > s1.current.maxTorqueNm and s3.current.maxTorqueNm > s2.current.maxTorqueNm,
      name .. ": monotonic real dyno Torque progression (Stock < S1 < S2 < S3)")

    stageGains[name] = {
      s1 = s1.delta.powerPct, s2 = s2.delta.powerPct, s3 = s3.delta.powerPct,
      s3RpmAdd = s3.current.maxRPM - stockRPM
    }

    -- Diesel specific checks
    if spec.mainEngine.requiredEnergyType == "diesel" then
      check(dev.instantAfterFireCoef == 0 and dev.sustainedAfterFireCoef == 0,
        name .. ": diesel keeps afterfire disabled even at Stage 3")
      check(s3.current.maxRPM - stockRPM <= 450,
        name .. ": diesel RPM extension stays realistic (+" .. tostring(s3.current.maxRPM - stockRPM) .. " RPM)")
    end

    -- Verify clean restoration back to exact Stock
    ecu.setStage("stock", false)
    local back = ecu.getDebugState().payload.comparison
    check(math.abs(back.current.maxPowerHP - stockHP) < 0.2 and back.current.maxRPM == stockRPM,
      name .. ": Stock restoration returns exact factory HP & redline")
  end
end

-- Verify NO uniform multiplier across archetypes!
check(stageGains.turbo_vivace.s2 > stageGains.na_covet.s2 + 8,
  "Turbo petrol Stage 2 % gain (" .. stageGains.turbo_vivace.s2 .. "%) exceeds NA petrol (" .. stageGains.na_covet.s2 .. "%)")
check(stageGains.turbo_vivace.s3 > stageGains.turbo_race_stressed.s3 + 5,
  "Conservative OEM turbo (" .. stageGains.turbo_vivace.s3 .. "%) scales higher % than already-stressed 600HP race turbo (" .. stageGains.turbo_race_stressed.s3 .. "%)")
check(stageGains.diesel_vivace.s3RpmAdd < stageGains.turbo_vivace.s3RpmAdd,
  "Diesel RPM extension (+" .. stageGains.diesel_vivace.s3RpmAdd .. ") < Petrol RPM extension (+" .. stageGains.turbo_vivace.s3RpmAdd .. ")")

-- ============================================================================
-- TEST 3: REAL PHYSICS EXECUTION (TORQUE, BOOST, PER-GEAR BOOST, REDLINE EXT)
-- ============================================================================
print("\n=== TEST 3: REAL BEAMNG PHYSICS LOOP (BOOST, PER-GEAR, REDLINE, THROTTLE, FUEL) ===")
do
  local ecu, dev = makeEngineVehicle(vehicles.turbo_vivace)

  -- Stock WOT steady state at 4500 RPM Gear 4
  local stockTq, stockBoost = simulateSteadyState(ecu, dev, 4500, 4, 1.0, 1.5)
  local stockFuelAtWot = dev.spentEnergy

  -- Stage 3 WOT steady state at 4500 RPM Gear 4
  ecu.setStage("stage3", false)
  local s3TqG4, s3BoostG4 = simulateSteadyState(ecu, dev, 4500, 4, 1.0, 1.8)
  local s3FuelAtWot = dev.spentEnergy

  print(string.format("    [Turbo Physics @ 4500 RPM G4] Stock: %.1f Nm @ %.1f PSI | Stage 3: %.1f Nm @ %.1f PSI",
    stockTq, stockBoost, s3TqG4, s3BoostG4))

  check(s3BoostG4 > stockBoost + 3.0, "Real BeamNG turbocharger boost rises significantly on Stage 3")
  check(s3TqG4 > stockTq * 1.15, "Real BeamNG combustionTorque increases genuinely on Stage 3")
  check(s3FuelAtWot > stockFuelAtWot * 1.25, "Real BeamNG fuel consumption (spentEnergy) rises on Stage 3 WOT")

  -- Per-gear boost control check: Gear 1 (72%) vs Gear 4 (100%) on Stage 3!
  local _, s3BoostG1 = simulateSteadyState(ecu, dev, 4500, 1, 1.0, 1.8)
  print(string.format("    [Per-Gear Boost] Gear 1: %.1f PSI vs Gear 4: %.1f PSI", s3BoostG1, s3BoostG4))
  check(s3BoostG1 < s3BoostG4 - 2.0, "Per-gear turbo wastegate limits Gear 1 boost below Gear 4 boost")

  -- Redline extension check: Stock vs Stage 3 at 7350 RPM (350 RPM above stock 7000 redline!)
  ecu.setStage("stock", false)
  local stockOverRedlineTq = dev.torqueCurve[7350] or 0
  ecu.setStage("stage3", false)
  local s3OverRedlineTq = dev.torqueCurve[7350] or 0
  check(s3OverRedlineTq > stockOverRedlineTq + 40 and dev.revLimiterRPM >= 7500,
    string.format("Extended redline torque curve produces real torque at 7350 RPM (Stock %.1f vs S3 %.1f Nm)", stockOverRedlineTq, s3OverRedlineTq))

  -- Drive-by-wire throttle response check at 35% pedal
  electrics.values.throttle = 0.35
  electrics.values.isShifting = false
  ecu.updateGFX(1/60)
  check(electrics.values.throttle > 0.45,
    string.format("Stage 3 drive-by-wire throttle sharpens 35%% pedal -> %.1f%%", electrics.values.throttle * 100))

  ecu.setStage("stock", false)
  electrics.values.throttle = 0.35
  ecu.updateGFX(1/60)
  check(math.abs(electrics.values.throttle - 0.35) < 0.001, "Stock throttle map stays strictly linear (35.0%)")
end

-- Supercharged Per-Gear Bypass Physics Check
do
  local ecu, dev = makeEngineVehicle(vehicles.sc_barstow)
  local stockTq, stockScBoost = simulateSteadyState(ecu, dev, 4200, 4, 1.0, 0.8)
  ecu.setStage("stage3", false)
  local s3TqG4, s3ScBoostG4 = simulateSteadyState(ecu, dev, 4200, 4, 1.0, 0.8)
  local _, s3ScBoostG1 = simulateSteadyState(ecu, dev, 4200, 1, 1.0, 0.8)
  print(string.format("    [Supercharger Physics @ 4200 RPM] Stock: %.1f Nm @ %.1f PSI | S3 G4: %.1f Nm @ %.1f PSI | S3 G1: %.1f PSI",
    stockTq, stockScBoost, s3TqG4, s3ScBoostG4, s3ScBoostG1))
  check(s3ScBoostG4 > stockScBoost + 1.0 and s3TqG4 > stockTq * 1.10, "Supercharger pulley overdrive produces real extra boost & torque")
  check(s3ScBoostG1 < s3ScBoostG4 - 0.8, "Supercharger per-gear electronic bypass limits Gear 1 boost below Gear 4")
end

-- ============================================================================
-- TEST 4: THERMAL PROTECTION (WARNING -> LIMP MODE -> HYSTERESIS RECOVERY)
-- ============================================================================
print("\n=== TEST 4: THERMAL PROTECTION & LIMP MODE ===")
do
  local ecu, dev = makeEngineVehicle(vehicles.turbo_vivace)
  ecu.setStage("stage3", false)
  ecu.setThermalProtectionMode("balanced")

  -- Inject overheating coolant = 114 C (warning zone: 110..118)
  dev.thermals.coolantTemperature = 114
  dev.thermals.oilTemperature = 115
  for _ = 1, 40 do ecu.updateGFX(1/30) end
  local wWarn = ecu.getDebugState().activeContext.wearState
  check(wWarn.protectionStatus == "warning" and wWarn.boostDerateFrac > 0.15,
    string.format("Coolant 114C triggers thermal warning & partial derate (%.0f%%)", wWarn.boostDerateFrac * 100))

  -- Inject severe overheat = 122 C (limp mode >= 118)
  dev.thermals.coolantTemperature = 122
  for _ = 1, 40 do ecu.updateGFX(1/30) end
  local wLimp = ecu.getDebugState().activeContext.wearState
  check(wLimp.protectionStatus == "limp" and dev.maxTorqueLimit < 500 and dev.isTempRevLimiterActive == true,
    string.format("Coolant 122C engages LIMP MODE (maxTorqueLimit=%.0f Nm, tempRevLimiter=%s)", dev.maxTorqueLimit, tostring(dev.isTempRevLimiterActive)))

  -- Cool down back to 95 C -> recovers smoothly
  dev.thermals.coolantTemperature = 95
  dev.thermals.oilTemperature = 95
  for _ = 1, 60 do ecu.updateGFX(1/30) end
  local wRec = ecu.getDebugState().activeContext.wearState
  check(wRec.protectionStatus == "normal" and dev.maxTorqueLimit == math.huge and dev.isTempRevLimiterActive == false,
    "Cooling back to 95C cleanly exits Limp Mode & restores full torque/redline")
end

-- ============================================================================
-- TEST 5: ENGINE WEAR ACCUMULATION, PHYSICAL EFFECTS & SERVICE REBUILD
-- ============================================================================
print("\n=== TEST 5: REALISTIC ENGINE WEAR & SERVICE REBUILD ===")
do
  local ecu, dev = makeEngineVehicle(vehicles.turbo_vivace)
  ecu.setStage("stage3", false)
  ecu.setThermalProtectionMode("off") -- track abuse test
  dev.thermals.oilTemperature = 142
  dev.thermals.coolantTemperature = 118

  -- Run sustained hard abusive WOT while heat-soaked (low airflow, oil ~142C, coolant ~118C)
  local origAirflow = obj.getFrontAirflowSpeed
  obj.getFrontAirflowSpeed = function() return 1.0 end
  for _ = 1, 10 do
    dev.thermals.oilTemperature = 142
    dev.thermals.coolantTemperature = 118
    simulateSteadyState(ecu, dev, 6800, 4, 1.0, 0.8)
  end
  obj.getFrontAirflowSpeed = origAirflow
  local wState = ecu.getDebugState().activeContext.wearState
  print(string.format("    [Wear After Hard Hot Stage 3 Abuse] wear=%.2f%%, wearFrictionCoef=%.4f, idleRoughness=%.3f",
    wState.wearPercent, dev.wearFrictionCoef, dev.wearIdleAVReadErrorRangeCoef))
  check(wState.wearPercent > 0.5 and dev.wearFrictionCoef > 1.0005 and dev.wearIdleAVReadErrorRangeCoef > 1.005,
    "Sustained high-load hot Stage 3 driving accumulates real wear & increases physical friction")

  ecu.serviceEngine()
  check(wState.wearPercent == 0 and dev.wearFrictionCoef == 1.0 and dev.wearIdleAVReadErrorRangeCoef == 1.0,
    "Service / Rebuild Engine cleanly resets wear and physical friction back to factory 1.0")
end

-- ============================================================================
-- TEST 6: VEHICLE RESET RECOVERY (EXACT BEAMNG main.lua RESET ORDER)
-- ============================================================================
print("\n=== TEST 6: VEHICLE RESET ORDER RECOVERY (onReset -> powertrain.reset -> updateGFX) ===")
do
  local ecu, dev, engJbeam = makeEngineVehicle(vehicles.turbo_vivace)
  ecu.setStage("stage2", false)
  local s2HP = ecu.getDebugState().payload.comparison.current.maxPowerHP
  local s2RPM = dev.maxRPM

  -- Exact BeamNG main.lua:454-464 order: onReset runs BEFORE device:reset()!
  ecu.onReset()
  dev:reset(engJbeam)
  -- Next frame updateGFX must re-apply Stage 2 cleanly!
  ecu.updateGFX(1/60)
  local afterResetHP = ecu.getDebugState().payload.comparison.current.maxPowerHP
  check(math.abs(afterResetHP - s2HP) < 0.2 and dev.maxRPM == s2RPM,
    string.format("Stage 2 survives BeamNG vehicle reset intact (%.1f HP @ %d RPM)", afterResetHP, dev.maxRPM))
end

-- ============================================================================
-- TEST 7: PERSISTENT PROFILE SAVE/LOAD ROUND-TRIP (GE MANAGER)
-- ============================================================================
print("\n=== TEST 7: GE PERSISTENT PROFILE SAVE & LOAD ROUND-TRIP ===")
do
  -- Minimal GE environment for universalEcuManager
  local memFiles = {}
  FS = {
    directoryExists = function() return true end,
    directoryCreate = function() return true end
  }
  jsonWriteFile = function(path, tbl)
    memFiles[path] = deepcopy(tbl)
    return true
  end
  jsonReadFile = function(path)
    return memFiles[path] and deepcopy(memFiles[path]) or nil
  end

  local ecu, dev = makeEngineVehicle(vehicles.turbo_vivace)
  local customPayload = {
    stageId = "custom",
    torqueLowPct = 108, torqueMidPct = 114, torqueHighPct = 118, globalTorquePct = 100,
    turboTargetPSI = 20.5, turboSpoolGainPct = 135,
    revLimiterRPM = 7550, revLimiterType = "timeBased",
    throttleResponsePct = 160, fuelEnrichmentPct = 18, afterfireLevel = 2,
    gearBoostEnabled = true, gearBoostPct = { [1]=70, [2]=85, [3]=95, [4]=100, [5]=100, [6]=100 },
    thermalProtectionMode = "strict"
  }
  ecu.applyCustomMap(customPayload, true)
  ecu.setRevLimiterConfig({ style = "bee_r_stutter", soundBank = "inline5", cutRateHz = 22, rpmDrop = 95, flameIntensityPct = 80, soundVolumePct = 90 }, false)
  ecu.setExhaustValveConfig({ mode = "auto", tone = "raspy", manualPct = 40, autoOpenRPM = 3200, autoOpenThrottlePct = 55 }, false)
  ecu.setColdStartConfig({ enabled = true, startColdOnSpawn = false, ambientMode = "chilly", coldProtection = true, loudCatWarmup = true })
  ecu.setRaceFuel("pump_87", false)
  ecu.setFuelQuality("aged", false)
  ecu.setWearConfig({ wearRateMode = "fast", oilGrade = "10w60" })
  ecu.applyWearPreset("high_mileage")

  -- Execute the queued GE save command on real universalEcuManager!
  local mgr = require("universalEcuManager")
  extensions = { universalEcuManager = mgr, universalEcu = ecu }
  be = {
    getObjectByID = function()
      return {
        queueLuaCommand = function(_, code)
          local fn, err = loadstring(code)
          if not fn then error("Queued command compile failed: " .. tostring(err)) end
          fn()
        end
      }
    end
  }
  scenetree = { findObjectById = be.getObjectByID }

  local allCmdsValid = true
  for _, cmd in ipairs(geQueuedCommands) do
    local fn, err = loadstring(cmd)
    if not fn then
      allCmdsValid = false
      print("    [ERR] Invalid GE cmd: " .. tostring(err))
    else
      fn()
    end
  end
  check(allCmdsValid and #geQueuedCommands >= 5, "All queued GE save commands compile & execute cleanly")

  -- Now spawn a brand-new instance of the same vehicle and simulate GE profile load!
  local ecu2, dev2 = makeEngineVehicle(vehicles.turbo_vivace)
  extensions.universalEcu = ecu2
  local pKey = ecu2.getDebugState().payload.vehicleInfo.profileKey
  mgr.onVehicleRequestProfile(objectId, pKey, "mainEngine")

  local restoredPayload = ecu2.getDebugState().payload
  local restored = restoredPayload.activeConfig
  check(restored.stageId == "custom" and restored.revLimiterRPM == 7550 and restored.turboTargetPSI == 20.5 and restored.thermalProtectionMode == "strict",
    string.format("Saved Custom profile auto-restored on fresh vehicle spawn (stage=%s, boost=%.1f PSI, rev=%d RPM, prot=%s)",
      restored.stageId, restored.turboTargetPSI, restored.revLimiterRPM, restored.thermalProtectionMode))
  check(restoredPayload.revLimiter.config.style == "bee_r_stutter"
    and restoredPayload.revLimiter.config.soundBank == "inline5"
    and restoredPayload.exhaustValve.config.mode == "auto"
    and restoredPayload.exhaustValve.config.tone == "raspy"
    and restoredPayload.coldStart.config.ambientMode == "chilly"
    and restoredPayload.raceFuel.fuelId == "pump_87"
    and restoredPayload.raceFuel.qualityId == "aged"
    and restoredPayload.raceFuel.activeSource == "wear"
    and restoredPayload.wear.oilGrade == "10w60"
    and restoredPayload.wear.wearRateMode == "fast"
    and restoredPayload.wear.ringWearPct >= 35
    and restoredPayload.wear.oilLevelPct <= 70,
    "All v1.0 & Engine Wear settings (Rev Limiter, Valve, Cold Start, Fuel Quality, Oil Grade, Subsystem Wear) persist & auto-restore")
end

-- ============================================================================
-- TEST 8: ZERO ACCIDENTAL GLOBAL WRITES (BeamNG detectGlobalWrites() compliance)
-- ============================================================================
print("\n=== TEST 8: ZERO GLOBAL VARIABLE LEAKS (detectGlobalWrites COMPLIANCE) ===")
do
  local leakedGlobals = {}
  local ecu, dev = makeEngineVehicle(vehicles.turbo_vivace)
  local origMT = getmetatable(_G)
  setmetatable(_G, {
    __newindex = function(t, k, val)
      table.insert(leakedGlobals, tostring(k))
      rawset(t, k, val)
    end
  })
  ecu.setStage("stage1", false)
  ecu.updateGFX(1/60)
  ecu.setStage("stage2", false)
  ecu.updateGFX(1/60)
  ecu.setStage("stage3", false)
  ecu.updateGFX(1/60)
  ecu.setRevLimiterConfig({ style = "gunshot_flames", soundBank = "gunshot_race", cutRateHz = 14, rpmDrop = 180, flameIntensityPct = 90, soundVolumePct = 90 }, false)
  ecu.cycleRevLimiterStyle()
  ecu.setExhaustValveConfig({ mode = "open", tone = "straight", manualPct = 100, autoOpenRPM = 3200, autoOpenThrottlePct = 60 }, false)
  ecu.cycleExhaustValveMode()
  ecu.setRaceFuel("e85", false)
  ecu.setFuelQuality("contaminated", false)
  ecu.setWearConfig({ wearRateMode = "fast", oilGrade = "10w60" })
  ecu.applyWearPreset("oil_burner")
  ecu.updateGFX(1/60)
  ecu.changeOil()
  ecu.serviceIgnition()
  ecu.serviceRingsAndSeals()
  ecu.setColdStartConfig({ enabled = true, startColdOnSpawn = false, ambientMode = "freezing", coldProtection = true, loudCatWarmup = true })
  ecu.triggerColdStart(false)
  ecu.updateGFX(1/60)
  ecu.setThermalProtectionMode("strict")
  ecu.setGearBoost(true, { [1]=70, [2]=85, [3]=95, [4]=100, [5]=100, [6]=100 })
  ecu.serviceEngine()
  ecu.setStage("stock", false)
  ecu.updateGFX(1/60)
  setmetatable(_G, origMT)
  check(#leakedGlobals == 0, "Zero accidental global writes across all core + v1.0 ECU operations" .. (#leakedGlobals > 0 and (" (leaked: " .. table.concat(leakedGlobals, ", ") .. ")") or ""))
end

-- ============================================================================
-- TEST 9: v1.0 ADVANCED REV LIMITER (CUT PHYSICS, FMOD SFX, FLAMES, BEE*R, DIESEL)
-- ============================================================================
print("\n=== TEST 9: v1.0 ADVANCED REV LIMITER (SOUND, CUT STYLES, FLAMES, BEE*R) ===")
do
  local ecu, dev = makeEngineVehicle(vehicles.turbo_vivace)
  -- Spy on setExhaustGainMufflingOffsetRevLimiter
  local limiterOffsetHistory = {}
  dev.setExhaustGainMufflingOffsetRevLimiter = function(_, muf, gain)
    table.insert(limiterOffsetHistory, { muf = muf, gain = gain })
  end

  -- 1) Gunshot & Flames style with Race Gunshot bank
  ecu.setRevLimiterConfig({
    style = "gunshot_flames",
    soundBank = "gunshot_race",
    cutRateHz = 14,
    rpmDrop = 160,
    flameIntensityPct = 100,
    soundVolumePct = 100
  }, false)
  local ctx = ecu.getDebugState().activeContext
  local redlineAV = dev.revLimiterAV
  playedSfxCalls = {}
  dev.continuousAfterFireFuel = 0

  -- Simulate hitting redline repeatedly at WOT (2000Hz physics + 60Hz GFX)
  local sawZeroCut = false
  local sawPowerRestore = false
  for frame = 1, 25 do
    for _ = 1, 33 do
      local outThr = dev:applyRevLimiter(redlineAV + 2.0, 1.0, 1/2000)
      if outThr == 0 then sawZeroCut = true end
      if outThr > 0.9 then sawPowerRestore = true end
    end
    ecu.updateGFX(1/60)
  end

  check(sawZeroCut and sawPowerRestore, "Gunshot rev limiter cycles cleanly between hard ignition cut (0) and bounce restore (>0.9)")
  check(ctx.revState.cutEventsCount >= 3, "Gunshot rev limiter recorded multiple distinct cut pulses (" .. ctx.revState.cutEventsCount .. ")")
  check(#playedSfxCalls >= 1 and playedSfxCalls[1].sample == "event:>Vehicle>Afterfire>v8_crossflow_02>muffled>race_single",
    "Real BeamNG FMOD gunshot SFX fired (" .. (#playedSfxCalls > 0 and playedSfxCalls[1].sample or "none") .. ", count=" .. #playedSfxCalls .. ")")
  check((dev.continuousAfterFireFuel or 0) > 0.5,
    string.format("Gunshot rev limiter triggers real tailpipe flame fuel (continuousAfterFireFuel=%.2f)", dev.continuousAfterFireFuel or 0))
  check(#limiterOffsetHistory >= 1 and limiterOffsetHistory[1].muf < 0 and limiterOffsetHistory[1].gain > 0,
    "Dynamic exhaust limiter tone offset engages during active cut")

  -- Cooldown off redline (~0.2s) -> limiter audio offset resets cleanly back to (0, 0)
  dev.revLimiterWasActiveTimer = 1.0
  dev:applyRevLimiter(redlineAV * 0.5, 0.2, 1/2000)
  for _ = 1, 12 do ecu.updateGFX(1/60) end
  local lastOff = limiterOffsetHistory[#limiterOffsetHistory]
  check(lastOff and lastOff.muf == 0 and lastOff.gain == 0,
    "Exhaust limiter tone offset resets cleanly to (0, 0) when off redline")

  -- 2) Bee*R Dual-Stage Pre-Cut Rumble Band (220 RPM below redline!)
  ecu.setRevLimiterConfig({
    style = "bee_r_stutter",
    soundBank = "motorsport_i4",
    cutRateHz = 22,
    rpmDrop = 95,
    flameIntensityPct = 80,
    soundVolumePct = 90
  }, false)
  local preBandAV = dev.revLimiterAV - (110 * 0.104719755) -- 110 RPM below redline (inside 220 RPM pre-cut window)
  local sawPreStutter = false
  for _ = 1, 200 do
    local tOut = dev:applyRevLimiter(preBandAV, 1.0, 1/2000)
    if tOut < 0.3 then sawPreStutter = true end
  end
  check(sawPreStutter, "Bee*R dual-stage limiter triggers pre-cut stutter 110 RPM below redline")

  -- 3) Diesel Popcorn Hardcut: emits black smoke puff particles and ZERO petrol flames!
  local ecuD, devD = makeEngineVehicle(vehicles.diesel_vivace)
  ecuD.setRevLimiterConfig({
    style = "popcorn_diesel",
    soundBank = "popcorn_crackle",
    cutRateHz = 15,
    rpmDrop = 85,
    flameIntensityPct = 100, -- must be clamped to 0 on diesel!
    soundVolumePct = 95
  }, false)
  playedSfxCalls = {}
  spawnedParticles = {}
  playedFollowSounds = {}
  devD.continuousAfterFireFuel = 0
  for frame = 1, 20 do
    for _ = 1, 33 do
      devD:applyRevLimiter(devD.revLimiterAV + 1.5, 1.0, 1/2000)
    end
    ecuD.updateGFX(1/60)
  end
  local sawDieselSmoke = false
  for _, p in ipairs(spawnedParticles) do
    if p.pType == 42 or p.pType == 43 then sawDieselSmoke = true end
  end
  check((devD.continuousAfterFireFuel or 0) == 0 and sawDieselSmoke and #playedSfxCalls >= 1,
    "Diesel popcorn hardcut fires popcorn SFX & diesel black smoke puffs with zero petrol flames")
end

-- ============================================================================
-- TEST 10: v1.0 AFTERMARKET EXHAUST VALVE CONTROLLER (FMOD AUDIO + BACKPRESSURE)
-- ============================================================================
print("\n=== TEST 10: v1.0 AFTERMARKET EXHAUST VALVE CONTROLLER ===")
do
  local ecu, dev = makeEngineVehicle(vehicles.turbo_vivace)
  -- Attach realistic BeamNG soundConfiguration + spy on setEngineSoundParameterList
  local fmodUpdates = {}
  dev.engineSoundIDExhaust = 2
  dev.soundConfiguration = {
    exhaust = {
      params = {
        base_muffled = 0.55,
        mufflingOffset = 0,
        gainOffset = 0,
        eq_a_gain = 0, eq_b_gain = 0, eq_c_gain = 0, eq_d_gain = 0, eq_e_gain = 0
      }
    }
  }
  dev.setEngineSoundParameterList = function(_, soundId, params, tag)
    table.insert(fmodUpdates, {
      soundId = soundId,
      tag = tag,
      mufflingOffset = params.mufflingOffset,
      gainOffset = params.gainOffset,
      eq_a = params.eq_a_gain,
      eq_d = params.eq_d_gain
    })
  end

  -- 1) Closed (Quiet) valve mode
  ecu.setExhaustValveConfig({ mode = "closed", tone = "oem", manualPct = 0, autoOpenRPM = 3400, autoOpenThrottlePct = 62 }, false)
  for _ = 1, 50 do ecu.updateGFX(1/30) end
  local closedHP = ecu.getDebugState().payload.comparison.current.maxPowerHP
  local closedFmod = fmodUpdates[#fmodUpdates]
  local closedAf = dev.instantAfterFireCoef

  -- 2) Straight-Pipe Open + Straight EQ tone
  ecu.setExhaustValveConfig({ mode = "open", tone = "straight", manualPct = 100, autoOpenRPM = 3400, autoOpenThrottlePct = 62 }, false)
  for _ = 1, 50 do ecu.updateGFX(1/30) end
  local openHP = ecu.getDebugState().payload.comparison.current.maxPowerHP
  local openFmod = fmodUpdates[#fmodUpdates]
  local openAf = dev.instantAfterFireCoef

  print(string.format("    [Exhaust Valve] Closed: muf=%+.2f gain=%+.1fdB HP=%.1f AF=%.2f | Open(Straight): muf=%+.2f gain=%+.1fdB EQ_D=%+.1f HP=%.1f AF=%.2f",
    closedFmod.mufflingOffset, closedFmod.gainOffset, closedHP, closedAf,
    openFmod.mufflingOffset, openFmod.gainOffset, openFmod.eq_d, openHP, openAf))

  check(closedFmod.mufflingOffset > 0.15 and closedFmod.gainOffset < -2.0,
    "Closed valve increases real FMOD muffling & attenuates exhaust gain")
  check(openFmod.mufflingOffset < -0.35 and openFmod.gainOffset > 2.5 and openFmod.eq_d > 2.5,
    "Straight-Pipe Open valve reduces real FMOD muffling, boosts gain & applies 5-band EQ")
  check(openAf > closedAf * 4.0,
    "Open exhaust valve amplifies overrun/afterfire acoustics vs muted Closed valve")
  check(openHP > closedHP + 3.0,
    string.format("Reduced exhaust backpressure yields realistic subtle dyno gain (Closed %.1f -> Open %.1f HP)", closedHP, openHP))

  -- 3) Smart Auto mode: stays quiet at low RPM/cruise, snaps 100% open above threshold RPM!
  ecu.setExhaustValveConfig({ mode = "auto", tone = "deep", manualPct = 50, autoOpenRPM = 3500, autoOpenThrottlePct = 65 }, false)
  dev.outputAV1 = 1800 * 0.104719755
  electrics.values.throttle = 0.15
  for _ = 1, 60 do ecu.updateGFX(1/30) end
  local autoCruisePct = ecu.getDebugState().payload.exhaustValve.openPct

  dev.outputAV1 = 4800 * 0.104719755
  electrics.values.throttle = 0.85
  for _ = 1, 60 do ecu.updateGFX(1/30) end
  local autoWotPct = ecu.getDebugState().payload.exhaustValve.openPct

  check(autoCruisePct <= 20 and autoWotPct >= 95,
    string.format("Smart Auto valve stays quiet cruising (%d%%) and snaps open under load/RPM (%d%%)", autoCruisePct, autoWotPct))
end

-- ============================================================================
-- TEST 11: v1.0 RACE FUEL SELECTOR (OCTANE POWER, BOOST, E85 BURN, COOLING, AFR)
-- ============================================================================
print("\n=== TEST 11: v1.0 RACE FUEL SELECTOR (PETROL & DIESEL REAL PHYSICS) ===")
do
  local ecu, dev = makeEngineVehicle(vehicles.turbo_vivace)
  -- Warm up engine to normal operating temp (matches BeamNG startPreHeated = 80C)
  dev.thermals.oilTemperature = 82
  dev.thermals.coolantTemperature = 84
  dev.thermals.cylinderWallTemperature = 92
  dev.thermals.engineBlockTemperature = 80
  ecu.setStage("stage2", false)

  local function resetWarmDynoTemps()
    dev.thermals.oilTemperature = 82
    dev.thermals.coolantTemperature = 84
    dev.thermals.cylinderWallTemperature = 92
    dev.thermals.engineBlockTemperature = 80
  end

  -- 1) Low-octane 91 RON vs Standard 95 RON vs E85 vs C16/Meth
  resetWarmDynoTemps()
  ecu.setRaceFuel("pump_91", false)
  local hp91 = ecu.getDebugState().payload.comparison.current.maxPowerHP
  simulateSteadyState(ecu, dev, 5200, 4, 1.0, 1.4)
  local burn91 = dev.spentEnergy
  local heat91 = ecu.getDebugState().activeContext.wearState.extraHeatWatts
  local knock91 = ecu.getDebugState().activeContext.wearState.knockRisk
  local afr91 = ecu.getDebugState().activeContext.telemetryState.estimatedAfr

  resetWarmDynoTemps()
  ecu.setRaceFuel("pump_95", false)
  local hp95 = ecu.getDebugState().payload.comparison.current.maxPowerHP
  local invEff95 = dev.invBurnEfficiencyTable[100]
  simulateSteadyState(ecu, dev, 5200, 4, 1.0, 1.4)
  local burn95 = dev.spentEnergy

  resetWarmDynoTemps()
  ecu.setRaceFuel("e85", false)
  local hpE85 = ecu.getDebugState().payload.comparison.current.maxPowerHP
  local invEffE85 = dev.invBurnEfficiencyTable[100]
  local ratingE85 = dev.maxTorqueRating
  simulateSteadyState(ecu, dev, 5200, 4, 1.0, 1.4)
  local burnE85 = dev.spentEnergy
  local heatE85 = ecu.getDebugState().activeContext.wearState.extraHeatWatts
  local knockE85 = ecu.getDebugState().activeContext.wearState.knockRisk
  local afrE85 = ecu.getDebugState().activeContext.telemetryState.estimatedAfr

  ecu.setRaceFuel("c16_meth", false)
  local hpC16 = ecu.getDebugState().payload.comparison.current.maxPowerHP

  print(string.format("    [Petrol Fuel Dyno S2] 91 RON: %.1f HP | 95 RON: %.1f HP | E85: %.1f HP | C16/Meth: %.1f HP",
    hp91, hp95, hpE85, hpC16))
  print(string.format("    [E85 Physics vs 91/95] invEff=%.2fx Burn=%.2fx | Heat 91=%dW vs E85=%dW | Knock 91=%.2f vs E85=%.2f | AFR 91=%.1f vs E85=%.1f",
    invEffE85 / math.max(invEff95, 1e-6), burnE85 / math.max(burn95, 1), heat91, heatE85, knock91, knockE85, afr91, afrE85))

  check(hp91 < hp95 and hpE85 > hp95 * 1.05 and hpC16 > hpE85,
    "Monotonic real dyno power across fuel grades (91 RON < 95 RON < E85 < C16/Meth)")
  check(math.abs((invEffE85 / invEff95) - 1.30) < 0.02 and burnE85 > burn95 * 1.35 and burnE85 < burn95 * 1.75,
    string.format("E85 authentic +30%% invBurnEfficiency (%.2fx) & realistic total WOT burn (%.2fx vs 95 RON)",
      invEffE85 / invEff95, burnE85 / math.max(burn95, 1)))
  check(heatE85 < heat91 - 2000,
    string.format("E85 evaporative charge cooling lowers real combustion heat load (%dW vs %dW on 91 RON)", heatE85, heat91))
  check(knockE85 < knock91,
    string.format("High-octane E85 reduces real knockRisk (%.2f vs %.2f on 91 RON)", knockE85, knock91))
  check(afrE85 >= 6.8 and afrE85 <= 8.5 and afr91 >= 10.5 and afr91 <= 12.2 and afr91 > afrE85 + 3.0,
    string.format("Wideband WOT AFR reflects true fuel stoichiometry (E85 %.1f:1 vs Petrol %.1f:1)", afrE85, afr91))
  -- Also check light-load cruise stoichiometry (~9.8:1 E85 vs ~14.7:1 Petrol)
  ecu.setRaceFuel("e85", false)
  simulateSteadyState(ecu, dev, 2600, 4, 0.015, 1.5)
  local afrE85Cruise = ecu.getDebugState().activeContext.telemetryState.estimatedAfr
  ecu.setRaceFuel("pump_95", false)
  simulateSteadyState(ecu, dev, 2600, 4, 0.015, 0.8)
  local afr95Cruise = ecu.getDebugState().activeContext.telemetryState.estimatedAfr
  check(afrE85Cruise >= 9.3 and afrE85Cruise <= 10.1 and afr95Cruise >= 14.0 and afr95Cruise <= 15.1,
    string.format("Wideband light-cruise AFR tracks true stoichiometry (E85 %.1f:1 vs 95 RON %.1f:1 @ %.0f%% load)",
      afrE85Cruise, afr95Cruise, (dev.engineLoad or 0) * 100))
  check(ratingE85 > vehicles.turbo_vivace.mainEngine.maxTorqueRating * 1.08,
    "High-octane race fuel expands knock-limited mechanical torque margin")

  -- 2) Diesel Fuel Selector: Std Diesel vs Race Diesel + Water-Meth (WMI)
  local ecuD, devD = makeEngineVehicle(vehicles.diesel_vivace)
  ecuD.setStage("stage2", false)
  ecuD.setRaceFuel("diesel_std", false)
  local hpDStd = ecuD.getDebugState().payload.comparison.current.maxPowerHP
  simulateSteadyState(ecuD, devD, 3200, 4, 1.0, 1.2)
  local heatDStd = ecuD.getDebugState().activeContext.wearState.extraHeatWatts

  ecuD.setRaceFuel("diesel_water_meth", false)
  local hpDWmi = ecuD.getDebugState().payload.comparison.current.maxPowerHP
  simulateSteadyState(ecuD, devD, 3200, 4, 1.0, 1.2)
  local heatDWmi = ecuD.getDebugState().activeContext.wearState.extraHeatWatts

  check(hpDWmi > hpDStd * 1.08 and heatDWmi < heatDStd - 1000,
    string.format("Diesel + Water-Meth boosts power (%.1f -> %.1f HP) while dropping heat load (%dW -> %dW)",
      hpDStd, hpDWmi, heatDStd, heatDWmi))
end

-- ============================================================================
-- TEST 12: v1.0 REALISTIC COLD START (SOAK, FLARE, CAT BARK, VISCOSITY, GUARD)
-- ============================================================================
print("\n=== TEST 12: v1.0 REALISTIC COLD START SIMULATION ===")
do
  local ecu, dev = makeEngineVehicle(vehicles.turbo_vivace)
  -- Warm up engine to normal operating temp (matches BeamNG startPreHeated = 80C)
  dev.thermals.oilTemperature = 82
  dev.thermals.coolantTemperature = 84
  dev.thermals.cylinderWallTemperature = 92
  dev.thermals.engineBlockTemperature = 80
  ecu.setStage("stage2", false)
  ecu.setColdStartConfig({
    enabled = true,
    startColdOnSpawn = false,
    ambientMode = "freezing", -- -10 C
    coldProtection = true,
    loudCatWarmup = true
  })

  -- First verify E85 increases freezing crank duration vs 95 RON!
  ecu.setRaceFuel("pump_95", false)
  ecu.triggerColdStart(false)
  local crank95 = dev.starterThrottleKillTime
  ecu.setRaceFuel("e85", false)
  ecu.triggerColdStart(false)
  local crankE85 = dev.starterThrottleKillTime
  check(crankE85 > crank95 + 0.15,
    string.format("Freezing cold soak extends starter crank time further on E85 (%.2fs vs %.2fs on 95 RON)", crankE85, crank95))
  check(dev.thermals.oilTemperature == -10 and dev.thermals.coolantTemperature == -10,
    "triggerColdStart drops real BeamNG thermal oil & coolant temperatures to -10 C")

  -- Simulate fresh startup into FLARE phase (engine fires up from off_cold!)
  spawnedParticles = {}
  dev.outputAV1 = 1100 * 0.104719755
  dev.ignitionCoef = 1.0
  dev.isDisabled = false
  dev.isStalled = false
  for _ = 1, 20 do ecu.updateGFX(1/30) end

  local ctx = ecu.getDebugState().activeContext
  local csFlare = ctx.coldState
  local flareIdleRPM = dev.idleAVOverwrite * 9.549296596425384
  print(string.format("    [Cold Start Flare @ -10C] phase=%s idleOverwrite=%.0f RPM (base %d) friction=%.3f fuelCoef=%.2f guardRPM=%s stumble=%.3f",
    csFlare.phase, flareIdleRPM, ctx.baseline.idleRPM, dev.wearFrictionCoef, dev.invBurnEfficiencyCoef,
    tostring(csFlare.coldRevLimitRPM), dev.slowIgnitionErrorChance or 0))

  check(csFlare.phase == "flare" and flareIdleRPM > ctx.baseline.idleRPM + 350,
    string.format("Cold startup flare raises real idleAVOverwrite (%.0f RPM vs %d base)", flareIdleRPM, ctx.baseline.idleRPM))
  check(dev.wearFrictionCoef > 1.25 and dev.invBurnEfficiencyCoef > 1.15,
    "Cold oil viscosity raises real engine friction & cold fuel enrichment (>1.15x)")
  check(dev.isTempRevLimiterActive == true and csFlare.coldBoostDerateFrac >= 0.45,
    "Cold Engine Guard engages real soft temp rev limiter & boost cap while oil is -10 C")
  check((dev.slowIgnitionErrorChance or 0) > 0.01,
    "Freezing cold cylinder walls + E85 introduce subtle startup combustion stumble")

  -- Advance past 2.4s into Catalyst Warm-Up phase -> loud cat bark opens exhaust valve & emits condensation steam!
  for _ = 1, 120 do ecu.updateGFX(1/30) end
  local csCat = ctx.coldState
  local sawCondensation = false
  for _, p in ipairs(spawnedParticles) do
    if p.pType == 46 or p.pType == 47 then sawCondensation = true end
  end
  check(csCat.phase == "cat_warmup" and csCat.barkFrac > 0.4 and ctx.valveState.valveOpenFrac > 0.50,
    string.format("Catalyst warm-up phase generates exhaust bark (%.2f) opening exhaust valve (%.0f%%)", csCat.barkFrac, ctx.valveState.valveOpenFrac * 100))
  check(sawCondensation, "Cold exhaust emits real condensation steam vapor particles at tailpipe nodes")

  -- Warm engine fully back up to 82 C -> ALL cold interventions & stumble clear cleanly!
  dev.thermals.oilTemperature = 82
  dev.thermals.coolantTemperature = 84
  dev.thermals.cylinderWallTemperature = 92
  dev.thermals.engineBlockTemperature = 80
  dev.thermals.exhaustTemperature = 320
  for _ = 1, 30 do ecu.updateGFX(1/30) end
  check(ctx.coldState.phase == "warm"
    and dev.idleAVOverwrite == 0
    and dev.wearFrictionCoef == 1.0
    and dev.invBurnEfficiencyCoef == 1.0
    and dev.isTempRevLimiterActive == false
    and (dev.slowIgnitionErrorChance or 0) == 0,
    "Warming engine to 82 C cleanly exits cold start, clears idle overwrite, temp rev limiter, friction & stumble")

  -- Verify triggerColdStart(true) cleanly shuts off ignition to Accessory mode (ignitionLevel = 1)
  ecu.triggerColdStart(true)
  check(electrics.values.ignitionLevel == 1 and dev.outputAV1 == 0,
    "triggerColdStart(true) cools engine and sets ignition to Accessory (1) ready for realistic cold cranking")
end

-- ============================================================================
-- TEST 13: ENGINE WEAR MENU (OIL BURNING BLUE SMOKE, KNOCK, POOR FUEL, REPAIRS)
-- ============================================================================
print("\n=== TEST 13: ENGINE WEAR MENU (OIL BURNING, LOW OIL KNOCK, POOR FUEL, REPAIRS) ===")
do
  local ecu, dev = makeEngineVehicle(vehicles.turbo_vivace)
  dev.thermals.oilTemperature = 88
  dev.thermals.coolantTemperature = 88
  dev.thermals.cylinderWallTemperature = 95
  dev.thermals.engineBlockTemperature = 85
  ecu.setStage("stage2", false)

  -- 1) Oil Burner condition: real blue oil smoke (36/38), real oil consumption, viscosity effect, & ring overhaul!
  ecu.setWearConfig({ wearRateMode = "extreme", oilGrade = "5w30" })
  ecu.applyWearPreset("oil_burner")
  local ctx = ecu.getDebugState().activeContext
  local burn5w30 = ctx.wearState.oilBurnLPer1000Km
  ecu.setWearConfig({ oilGrade = "10w60" })
  local burn10w60 = ctx.wearState.oilBurnLPer1000Km
  check(burn5w30 > burn10w60 and burn10w60 > 0.5,
    string.format("Thicker 10W-60 track oil measurably reduces oil burning on worn rings (%.2f -> %.2f L/1000km)", burn5w30, burn10w60))

  local oilBefore = ctx.wearState.oilLevelPct
  spawnedParticles = {}
  simulateSteadyState(ecu, dev, 5200, 4, 0.85, 1.5)
  local oilAfter = ctx.wearState.oilLevelPct
  local sawBlueOilSmoke = false
  for _, p in ipairs(spawnedParticles) do
    if p.pType == 36 or p.pType == 38 then sawBlueOilSmoke = true end
  end
  local hasOilBurnFault = false
  for _, f in ipairs(ctx.wearState.activeFaults) do
    if f == "oil_burning" then hasOilBurnFault = true end
  end
  check(sawBlueOilSmoke and hasOilBurnFault and oilAfter < oilBefore,
    string.format("Worn rings emit real BeamNG blue oil smoke (36/38) & consume real oil level (%.2f%% -> %.2f%%)", oilBefore, oilAfter))

  -- Targeted repair: Rings & Seals Overhaul stops oil burning & restores compression without touching oil level!
  local compWorn = ctx.wearState.powerCoef
  ecu.serviceRingsAndSeals()
  check(ctx.wearState.ringWearPct == 0 and ctx.wearState.fiWearPct == 0 and ctx.wearState.powerCoef > compWorn and ctx.wearState.oilBurnLPer1000Km < 0.35,
    "Targeted Piston Rings & Seals Overhaul clears ring/turbo wear, restores compression & stops oil burning")

  -- 2) Oil Starvation + Rod Bearing Knock -> REAL BeamNG failure_engine_knock sound & elevated friction!
  ecu.applyWearPreset("neglected")
  playedFollowSounds = {}
  simulateSteadyState(ecu, dev, 4200, 3, 0.75, 1.0)
  local sawKnockAudio = false
  for _, s in ipairs(playedFollowSounds) do
    if s.event == "event:>Vehicle>Failures>failure_engine_knock" then sawKnockAudio = true end
  end
  local starveFric = dev.wearFrictionCoef
  check(sawKnockAudio and starveFric > 1.25,
    string.format("Low oil + worn bearings fire real BeamNG engine knock audio & spike friction (%.3fx)", starveFric))

  -- Targeted repair: Oil Change immediately restores 100% oil level & oil quality and reduces friction!
  ecu.changeOil()
  local oilAfterChange = ctx.wearState.oilLevelPct
  local qualAfterChange = ctx.wearState.oilQualityPct
  ecu.updateGFX(1/60)
  check(oilAfterChange == 100 and qualAfterChange == 100 and dev.wearFrictionCoef < starveFric - 0.15,
    string.format("Targeted Oil Change restores 100%% oil level/quality & cuts starvation friction (%.3f -> %.3f)", starveFric, dev.wearFrictionCoef))

  -- 3) Poor Fuel Quality (Contaminated / Water-Mixed) & Low-Octane 87 RON Detonation!
  ecu.serviceEngine()
  ecu.setRaceFuel("pump_95", false)
  ecu.setFuelQuality("clean", false)
  local hpClean95 = ecu.getDebugState().payload.comparison.current.maxPowerHP

  ecu.setRaceFuel("pump_87", false)
  ecu.setFuelQuality("contaminated", false)
  local hpDirty87 = ecu.getDebugState().payload.comparison.current.maxPowerHP
  dev.thermals.oilTemperature = 90
  dev.thermals.coolantTemperature = 90
  dev.thermals.cylinderWallTemperature = 102
  spawnedParticles = {}
  playedFollowSounds = {}
  simulateSteadyState(ecu, dev, 5400, 4, 1.0, 1.2)
  local sawDirtySmoke = false
  for _, p in ipairs(spawnedParticles) do
    if p.pType == 40 or p.pType == 41 then sawDirtySmoke = true end
  end
  local sawDetKnock = false
  for _, s in ipairs(playedFollowSounds) do
    if s.event == "event:>Vehicle>Failures>failure_engine_knock" then sawDetKnock = true end
  end
  check(hpDirty87 < hpClean95 * 0.90 and (dev.slowIgnitionErrorChance or 0) >= 0.05 and sawDirtySmoke,
    string.format("87 RON + Dirty fuel cuts power (%.1f -> %.1f HP), causes real misfires (%.1f%%) & emits dirty exhaust smoke",
      hpClean95, hpDirty87, (dev.slowIgnitionErrorChance or 0) * 100))
  check(ctx.wearState.knockRisk >= 0.55 and ctx.wearState.knockRetardCoef < 0.99 and sawDetKnock,
    string.format("Low-octane 87 RON under Stage 2 boost spikes knockRisk (%.2f), pulls timing (%.3f) & triggers audible ping",
      ctx.wearState.knockRisk, ctx.wearState.knockRetardCoef))

  -- Water-mixed fuel emits white steamy sputter particles (34/39) and heavy misfires
  ecu.setFuelQuality("water_mixed", false)
  spawnedParticles = {}
  simulateSteadyState(ecu, dev, 3400, 3, 0.70, 1.0)
  local sawWaterSputter = false
  for _, p in ipairs(spawnedParticles) do
    if p.pType == 34 or p.pType == 39 then sawWaterSputter = true end
  end
  check(sawWaterSputter and (dev.slowIgnitionErrorChance or 0) >= 0.12,
    "Water-mixed fuel triggers severe sputtering misfires (>=12%) & white steam exhaust puffs (34/39)")

  -- Full rebuild + clean 95 RON fuel restores everything cleanly back to 100% healthy & zero faults!
  ecu.setRaceFuel("pump_95", false)
  ecu.serviceEngine()
  local rebuilt = ecu.getDebugState().payload
  check(rebuilt.wear.healthPercent == 100 and rebuilt.wear.oilLevelPct == 100 and rebuilt.raceFuel.qualityId == "clean" and #rebuilt.wear.activeFaults == 0,
    "Full Engine Rebuild restores 100% health, 100% clean oil/fuel & clears all active faults")

  -- 4) Mutual Exclusion Check between STAGE (Performance/Race) & WEAR (Sub-Normal/Poor) Fuel Selectors!
  ecu.setRaceFuel("e85", false)
  local rf1 = ecu.getDebugState().payload.raceFuel
  check(rf1.fuelId == "e85" and rf1.qualityId == "clean" and rf1.activeSource == "stage",
    "Selecting E85 in Stage activates Stage fuel & clean quality (activeSource=stage)")

  -- Picking poor purity in Wear cancels Stage's E85!
  ecu.setFuelQuality("contaminated", false)
  local rf2 = ecu.getDebugState().payload.raceFuel
  check(rf2.fuelId == "pump_95" and rf2.qualityId == "contaminated" and rf2.activeSource == "wear",
    "Selecting Dirty fuel in Wear automatically cancels Stage E85 back to base petrol (activeSource=wear)")

  -- Picking Race 110 in Stage cancels Wear's Dirty fuel!
  ecu.setRaceFuel("race_110", false)
  local rf3 = ecu.getDebugState().payload.raceFuel
  check(rf3.fuelId == "race_110" and rf3.qualityId == "clean" and rf3.activeSource == "stage",
    "Selecting Race 110 in Stage automatically cancels Wear Dirty fuel back to clean (activeSource=stage)")

  -- Picking 87 RON in Wear cancels Stage's Race 110!
  ecu.setRaceFuel("pump_87", false)
  local rf4 = ecu.getDebugState().payload.raceFuel
  check(rf4.fuelId == "pump_87" and rf4.activeSource == "wear",
    "Selecting 87 RON in Wear automatically cancels Stage Race 110 (activeSource=wear)")

  -- Clearing degraded fuel restores clean standard Stage baseline
  ecu.clearDegradedFuel()
  local rf5 = ecu.getDebugState().payload.raceFuel
  check(rf5.fuelId == "pump_95" and rf5.qualityId == "clean" and rf5.activeSource == "stage",
    "clearDegradedFuel cleanly restores standard 95 RON clean fuel (activeSource=stage)")

  -- Diesel mutual exclusion (Race Diesel + WMI <-> 38 CN Heating Oil)
  local ecuD = makeEngineVehicle(vehicles.diesel_vivace)
  ecuD.setRaceFuel("diesel_water_meth", false)
  check(ecuD.getDebugState().payload.raceFuel.activeSource == "stage", "Diesel WMI registers under Stage fuel tier")
  ecuD.setRaceFuel("diesel_heating", false)
  local rfd = ecuD.getDebugState().payload.raceFuel
  check(rfd.fuelId == "diesel_heating" and rfd.activeSource == "wear",
    "Diesel 38 CN Off-Spec Heating Oil cancels Stage WMI (activeSource=wear)")
end

-- ============================================================================
-- TEST 14: NATIVE BEAMNG NOTIFICATIONS, LIVE MAP/BOOST/EXHAUST & UI TOGGLE HOTKEY
-- ============================================================================
print("\n=== TEST 14: NATIVE NOTIFICATIONS, LIVE CONTROLS & UI TOGGLE HOTKEY ===")
do
  local ecu, dev = makeEngineVehicle(vehicles.turbo_vivace)
  ecu.setUiLang("tr")

  local function lastMsg()
    return sentMessages[#sentMessages]
  end

  local function assertNotified(fn, expectedIcon, label)
    local before = #sentMessages
    fn()
    local after = #sentMessages
    local m = lastMsg()
    local ok = (after > before) and m and type(m.msg) == "string" and #m.msg > 0 and m.icon == expectedIcon
    check(ok, string.format("%s -> icon=%s msg='%s'", label, tostring(m and m.icon), tostring(m and m.msg)))
  end

  -- Vehicle Lua notifications across ALL tabs
  assertNotified(function() ecu.setStage("stage1", true) end, "powerGauge05", "Tuning Stage change notifies")
  assertNotified(function()
    local cfg = deepcopy(ecu.getDebugState().activeContext.activeConfig)
    cfg.turboTargetPSI = (cfg.turboTargetPSI or 12) + 1.5
    ecu.applyCustomMap(cfg, true, "MAP: Turbo Hedef Basınç → 16.5 PSI")
  end, "powerGauge05", "MAP live slider commit notifies")
  assertNotified(function()
    ecu.setGearBoost(true, { [1] = 75, [2] = 88, [3] = 100 }, "Vites Boost G1 → %75")
  end, "powerGauge05", "BOOST live slider commit notifies")
  assertNotified(function() ecu.setRaceFuel("e85", true) end, "fuelPumpFilling", "Fuel selection notifies")
  assertNotified(function() ecu.setFuelQuality("contaminated", true) end, "fuelPumpFilling", "Fuel purity selection notifies")
  assertNotified(function() ecu.clearDegradedFuel() end, "fuelPumpFilling", "Clear degraded fuel notifies")
  assertNotified(function()
    ecu.setRevLimiterConfig({ style = "fast_rally", cutRateHz = 18, rpmDrop = 110 }, true, "Kesme Frekansı: 18 Hz")
  end, "exhaustMuffler", "Exhaust Rev Limiter live update notifies")
  assertNotified(function()
    ecu.setExhaustValveConfig({ mode = "manual", tone = "deep", manualPct = 70 }, true, "Manuel Valf Açıklığı: 70%")
  end, "exhaustMuffler", "Exhaust Valve live update notifies")
  assertNotified(function()
    ecu.setColdStartConfig({ enabled = true, startColdOnSpawn = true, ambientMode = "chilly", coldProtection = true, loudCatWarmup = true }, "Cold Start: Araç Soğuk Doğsun → AÇIK")
  end, "coolantTemp", "Cold Start setting notifies")
  assertNotified(function() ecu.setThermalProtectionMode("strict") end, "coolantTemp", "Thermal Protection mode notifies")
  assertNotified(function() ecu.setWearConfig({ wearRateMode = "fast" }) end, "engine", "Wear Rate change notifies")
  assertNotified(function() ecu.setWearConfig({ oilGrade = "10w60" }) end, "engine", "Oil Grade change notifies")
  assertNotified(function() ecu.changeOil() end, "engine", "Oil Change notifies")
  assertNotified(function() ecu.resetBenchmarks() end, "powerGauge05", "Dyno clear benchmarks notifies")
  assertNotified(function() ecu.saveProfileNow() end, "cogs", "Save profile notifies")
  assertNotified(function() ecu.resetProfileToFactory() end, "cogs", "Factory reset notifies")

  -- Live silent mid-drag custom map update does NOT spam notifications while still applying physics!
  local countBeforeSilent = #sentMessages
  local cfgDrag = deepcopy(ecu.getDebugState().activeContext.activeConfig)
  cfgDrag.revLimiterRPM = 7400
  ecu.applyCustomMap(cfgDrag, false, false)
  check(#sentMessages == countBeforeSilent and dev.maxRPM == 7400,
    "Mid-drag MAP update applies live physics (7400 RPM) without spamming toasts")

  -- GE Manager UI Toggle Hotkey (Alt+E -> universalEcuManager.toggleUiVisibility) & Compact Menu Pref
  package.loaded["universalEcuManager"] = nil
  local mgr = require("universalEcuManager")
  mgr.setUiPrefs({ lang = "tr", unitPressure = "psi", unitPower = "hp", compact = true }, "ECU: Alt menü kapatıldı (kompakt HUD)", "cogs")
  check(triggeredEvents["UniversalEcuPrefs"] and triggeredEvents["UniversalEcuPrefs"].compact == true and lastMsg().icon == "cogs",
    "Top-right -/+ button collapses/expands lower menu tabs, persists compact pref & notifies")

  -- Toggle UI hidden (Alt+E press 1)
  local beforeHide = #sentMessages
  local nowHidden = mgr.toggleUiVisibility()
  local hideMsg = lastMsg()
  check(nowHidden == true and triggeredEvents["UniversalEcuUiVisibility"] and triggeredEvents["UniversalEcuUiVisibility"].hidden == true
    and #sentMessages > beforeHide and hideMsg.icon == "cogs" and hideMsg.msg:find("%[action=universalEcu_toggleUi%]") ~= nil,
    "UI hide hotkey [Alt+E] hides UI completely & emits native binding toast")

  -- Toggle UI restored (Alt+E press 2)
  local beforeShow = #sentMessages
  local afterRestore = mgr.toggleUiVisibility()
  check(afterRestore == false and triggeredEvents["UniversalEcuUiVisibility"] and triggeredEvents["UniversalEcuUiVisibility"].hidden == false
    and #sentMessages > beforeShow and lastMsg().icon == "cogs",
    "UI hide hotkey [Alt+E] pressed while hidden restores UI & notifies")
end

-- ============================================================================
-- TEST 15: INDESTRUCTIBLE ENGINE & INDESTRUCTIBLE CLUTCH (REAL BEAMNG PHYSICS)
-- ============================================================================
print("\n=== TEST 15: INDESTRUCTIBLE ENGINE & INDESTRUCTIBLE CLUTCH ===")
do
  local frictionClutchFactory = require("powertrain/frictionClutch")
  local dctFactory = require("powertrain/dctGearbox")
  local tcFactory = require("powertrain/torqueConverter")

  -- 1) Control: Verify high torque ACTUALLY blows up combustionEngine when Indestructible Engine is OFF
  local ecuCtrl, devCtrl = makeEngineVehicle(vehicles.turbo_vivace)
  devCtrl.maxTorqueRating = 420
  devCtrl.maxOverTorqueDamage = 250
  devCtrl.combustionTorque = 1800
  for _ = 1, 30 do
    devCtrl:updateGFX(0.05)
  end
  check(devCtrl.isBroken == true and damageTracker.getDamage("engine", "catastrophicOverTorqueDamage") == true,
    "Control: Extreme over-torque (1800 Nm vs 420 Nm rating) blows up unprotected BeamNG engine")

  -- 2) Indestructible Engine ON: survives massive over-torque (2500 Nm), over-rev (14000 RPM) & thermal spikes!
  local ecuEng, devEng = makeEngineVehicle(vehicles.turbo_vivace)
  ecuEng.setUiLang("tr")
  local beforeMsg = #sentMessages
  ecuEng.setDurabilityConfig({ indestructibleEngine = true }, true)
  local mEng = sentMessages[#sentMessages]
  check(#sentMessages > beforeMsg and mEng and mEng.icon == "engine" and ecuEng.getDebugState().payload.durability.indestructibleEngine == true,
    "Indestructible Engine ON activates shield & sends native engine toast")

  devEng.combustionTorque = 2500
  devEng.outputAV1 = 14000 * 0.104719755
  if devEng.thermals then
    devEng.thermals.coolantTemperature = 132
    devEng.thermals.oilTemperature = 162
    devEng.thermals.cylinderWallTemperature = 190
  end
  for _ = 1, 40 do
    devEng:updateGFX(0.05)
    ecuEng.updateGFX(0.05)
  end
  check(devEng.isBroken == false and devEng.overTorqueDamage == 0 and devEng.overRevDamage == 0
    and not damageTracker.getDamage("engine", "catastrophicOverTorqueDamage")
    and not damageTracker.getDamage("engine", "catastrophicOverrevDamage")
    and (not devEng.thermals or (devEng.thermals.coolantTemperature <= 112 and devEng.thermals.oilTemperature <= 138)),
    "Indestructible Engine prevents blowup under 2500 Nm over-torque, 14k RPM over-rev & meltdown temps")

  -- Turning Indestructible Engine OFF restores calibrated mechanical torque rating
  ecuEng.setDurabilityConfig({ indestructibleEngine = false }, false)
  check(devEng.maxTorqueRating > 0 and math.abs(devEng.maxTorqueRating - vehicles.turbo_vivace.mainEngine.maxTorqueRating) < 100,
    string.format("Indestructible Engine OFF restores factory torque rating (%.0f Nm)", devEng.maxTorqueRating))

  -- 3) Real BeamNG frictionClutch.lua: stock slips at 450 Nm; Indestructible Clutch holds >2400 Nm with zero burn & zero NaN!
  local ecuCl, devCl = makeEngineVehicle(vehicles.turbo_vivace)
  local dummyGearbox = activePowertrainDevices["gearbox"]
  dummyGearbox.cumulativeInertia = 0.25
  dummyGearbox.cumulativeGearRatio = 3.2
  dummyGearbox.maxCumulativeGearRatio = 3.2
  dummyGearbox.transmissionNodeID = 0

  local clutch = frictionClutchFactory.new({
    name = "clutch",
    type = "frictionClutch",
    inputName = "mainEngine",
    inputIndex = 1,
    lockTorque = 450,
    thermalsEnabled = true,
    maxSafeClutchTemp = 260,
    maxClutchTemp = 450
  })
  clutch.parent = devCl
  clutch.children = { dummyGearbox }
  clutch:validate()
  clutch:calculateInertia()
  activePowertrainDevices["clutch"] = clutch

  -- Re-init ECU so engineAnalyzer snapshots the newly attached clutch!
  ecuCl.onVehicleLoaded()
  ecuCl.setUiLang("tr")
  check(ecuCl.getDebugState().payload.vehicleInfo.hasClutch == true and ecuCl.getDebugState().payload.vehicleInfo.clutchType == "frictionClutch",
    "Engine analyzer detects real BeamNG frictionClutch attached to engine")

  -- Control: Stock 450 Nm clutch slips & caps transmitted torque under large avDiff (1.0s slip -> real heating!)
  electrics.values.clutchRatio = 1.0
  clutch.inputAV = 450
  clutch.outputAV1 = 350
  local peakStockClutchTq = 0
  for _ = 1, 2000 do
    clutch:torqueUpdate(0.0005)
    if clutch.outputTorque1 > peakStockClutchTq then peakStockClutchTq = clutch.outputTorque1 end
  end
  clutch:updateGFX(1.0)
  local stockTempAfterSlip = clutch.clutchTemperature
  check(peakStockClutchTq <= 460 and stockTempAfterSlip > 25,
    string.format("Control: Stock 450 Nm frictionClutch slips/caps at %.1f Nm & heats up (%.1f C)", peakStockClutchTq, stockTempAfterSlip))

  -- Indestructible Clutch ON: holds massive torque with zero slip, zero heat, and zero NaN when pedal pressed!
  local beforeClMsg = #sentMessages
  ecuCl.setDurabilityConfig({ indestructibleClutch = true }, true)
  local mCl = sentMessages[#sentMessages]
  check(#sentMessages > beforeClMsg and mCl and mCl.icon == "transmissionM" and clutch.lockTorque >= 30000,
    string.format("Indestructible Clutch ON boosts lockTorque to %.0f Nm & notifies (icon=transmissionM)", clutch.lockTorque))

  electrics.values.clutchRatio = 1.0
  clutch.inputAV = 450
  clutch.outputAV1 = 350
  local peakShieldClutchTq = 0
  for _ = 1, 600 do
    clutch:torqueUpdate(0.0005)
    if clutch.outputTorque1 > peakShieldClutchTq then peakShieldClutchTq = clutch.outputTorque1 end
  end
  clutch:updateGFX(0.1)
  ecuCl.updateGFX(0.05)
  check(peakShieldClutchTq > 2400 and clutch.thermalEfficiency == 1 and not clutch.clutchPermanentlyDamaged and clutch.clutchThermalsEnabledCoef == 0,
    string.format("Indestructible Clutch transmits %.0f Nm without slipping or overheating (thermalEff=1.0)", peakShieldClutchTq))

  -- Verify pressing clutch pedal (clutchRatio = 0) stays completely finite (no 0 * inf = NaN!)
  electrics.values.clutchRatio = 0.0
  clutch:torqueUpdate(0.0005)
  check(clutch.clutchAngle == clutch.clutchAngle and clutch.outputTorque1 == clutch.outputTorque1,
    "Indestructible Clutch pedal disengage (clutchRatio=0) produces zero NaN")

  -- Indestructible Clutch OFF restores exact factory 450 Nm lockTorque & thermals
  ecuCl.setDurabilityConfig({ indestructibleClutch = false }, false)
  check(clutch.lockTorque == 450 and clutch.clutchThermalsEnabledCoef == 1,
    "Indestructible Clutch OFF restores exact factory 450 Nm lockTorque & thermals")

  -- 4) Real BeamNG dctGearbox & torqueConverter also protected & restored cleanly!
  local dct = dctFactory.new({
    name = "dct",
    type = "dctGearbox",
    inputName = "mainEngine",
    inputIndex = 1,
    gearRatios = { -3.1, 0, 3.5, 2.2, 1.5, 1.0 },
    lockTorque = 480
  })
  dct.parent = devCl
  dct.children = { dummyGearbox }
  dct:validate()
  dct:calculateInertia()

  local tc = tcFactory.new({
    name = "tc",
    type = "torqueConverter",
    inputName = "mainEngine",
    inputIndex = 1,
    lockupClutchTorque = 350,
    converterTorque = 500
  })
  tc.parent = devCl
  tc.children = { dummyGearbox }
  tc:validate()
  tc:calculateInertia()

  activePowertrainDevices["dct"] = dct
  activePowertrainDevices["tc"] = tc
  ecuCl.onVehicleLoaded()
  ecuCl.setDurabilityConfig({ indestructibleClutch = true }, false)
  check(dct.lockTorque >= 30000 and tc.lockupClutchTorque >= 30000 and tc.converterTorque >= 30000,
    "Indestructible Clutch protects real BeamNG dctGearbox & torqueConverter lockup/converter torque")
  ecuCl.setDurabilityConfig({ indestructibleClutch = false }, false)
  check(dct.lockTorque == 480 and tc.lockupClutchTorque == 350 and tc.converterTorque == 500,
    "Indestructible Clutch OFF restores exact factory DCT & Torque Converter limits")

  -- 5) Persistence round-trip & Factory Reset
  ecuCl.applySavedProfile("mainEngine", {
    activeStageId = "stage2",
    durabilityConfig = { indestructibleEngine = true, indestructibleClutch = true }
  })
  local dSaved = ecuCl.getDebugState().payload.durability
  check(dSaved.indestructibleEngine == true and dSaved.indestructibleClutch == true,
    "Saved vehicle profile restores Indestructible Engine & Clutch toggles")
  ecuCl.resetProfileToFactory()
  local dReset = ecuCl.getDebugState().payload.durability
  check(dReset.indestructibleEngine == false and dReset.indestructibleClutch == false,
    "Factory Reset cleanly disables Indestructible Engine & Clutch and restores stock limits")

  -- 6) Limiter Delete: disables rev limiter cut & extends high-RPM torque curve freely past redline!
  local ecuLD, devLD = makeEngineVehicle(vehicles.turbo_vivace)
  ecuLD.setUiLang("tr")
  local redlineRPM = devLD.maxRPM
  ecuLD.setRevLimiterConfig({ style = "limiter_delete" }, true)
  local overRedlineAV = (redlineRPM + 1500) * 0.104719755
  local thrNoCut = devLD:applyRevLimiter(overRedlineAV, 1.0, 0.0005)
  local tqOverRedline = devLD.torqueCurve[redlineRPM + 1500] or 0
  check(devLD.hasRevLimiter == false and thrNoCut == 1.0 and tqOverRedline > 50,
    string.format("Limiter Delete disables cut at +1500 RPM over redline (thr=%.1f, tq=%.1f Nm)", thrNoCut, tqOverRedline))
  ecuLD.setRevLimiterConfig({ style = "fast_rally", cutRateHz = 18, rpmDrop = 110 }, false)
  local thrCutAgain = devLD:applyRevLimiter(overRedlineAV, 1.0, 0.0005)
  check(devLD.hasRevLimiter == true and thrCutAgain == 0,
    "Switching away from Limiter Delete cleanly restores active rev limiter cut")
end

-- ============================================================================
-- TEST 16: NATIVE INTEGRATED ANTI-LAG, 2-STEP LAUNCH & ROLLING ALS
-- ============================================================================
print("\n=== TEST 16: NATIVE INTEGRATED ANTI-LAG, 2-STEP LAUNCH & ROLLING ALS ===")
do
  local function stepAlsPhysics(ecu, dev, rpm, throttleVal, gearIdx, speedMs, durationSec)
    local dtGfx = 1 / 60
    local subSteps = 20
    local dtPhys = dtGfx / subSteps
    local steps = math.floor(durationSec / dtGfx)
    local av = rpm * 0.104719755
    electrics.values.gearIndex = gearIdx
    electrics.values.gear = gearIdx == 0 and "N" or tostring(gearIdx)
    electrics.values.wheelspeed = speedMs
    electrics.values.airspeed = speedMs
    electrics.values.throttle = throttleVal
    input.throttle = throttleVal
    for _ = 1, steps do
      dev.outputAV1 = av
      dev.outputRPM = rpm
      -- Exact real BeamNG main.lua order: extensions.hook("updateGFX") -> powertrain.updateGFX -> 2000Hz physics step!
      ecu.updateGFX(dtGfx)
      dev:updateGFX(dtGfx)
      for _ = 1, subSteps do
        dev.outputAV1 = av
        dev.outputRPM = rpm
        ecu.onPhysicsStep(dtPhys)
        dev:torqueUpdate(dtPhys)
      end
    end
  end

  -- 1) Turbo Vivace: auto-calibration on spawn + 2000Hz hook enabled + dynamic Stage 2 sync
  local ecu, dev = makeEngineVehicle(vehicles.turbo_vivace)
  ecu.setUiLang("tr")
  local p0 = ecu.getDebugState().payload
  check(physicsStepHookEnabled == true and p0.antiLag ~= nil and p0.antiLag.hasTurbo == true and p0.antiLag.maxBoostPSI > 8,
    string.format("Native Anti-Lag initializes automatically on spawn with 2000Hz hook (stock maxBoost=%.1f PSI)", p0.antiLag.maxBoostPSI))

  local stockAlsMaxBoost = p0.antiLag.maxBoostPSI
  local stockAlsMaxRpm = p0.antiLag.launchRPMMax
  ecu.setStage("stage2", false)
  local pSt2 = ecu.getDebugState().payload
  check(pSt2.antiLag.maxBoostPSI > stockAlsMaxBoost + 1.5 and pSt2.antiLag.launchRPMMax >= stockAlsMaxRpm,
    string.format("Stage 2 tune automatically syncs ALS target boost (%.1f -> %.1f PSI) & launch RPM ceiling (%d)",
      stockAlsMaxBoost, pSt2.antiLag.maxBoostPSI, pSt2.antiLag.launchRPMMax))

  -- 2) Hotkey [Y] (toggleAls) & [Shift+Y] (cycleAlsMode) + native TR notifications
  local msgBefore = #sentMessages
  ecu.toggleAls()
  local pOn = ecu.getDebugState().payload.antiLag
  check(pOn.isEnabled == true and pOn.selectedMode == "sport" and #sentMessages > msgBefore and sentMessages[#sentMessages].icon == "exhaustMuffler",
    "Hotkey [Y] toggles Anti-Lag ON (default SPORT) & fires native exhaustMuffler toast")

  ecu.cycleAlsMode() -- sport -> rally
  check(ecu.getDebugState().payload.antiLag.selectedMode == "rally", "Hotkey [Shift+Y] cycles SPORT -> RALLY")
  ecu.cycleAlsMode() -- rally -> street
  check(ecu.getDebugState().payload.antiLag.selectedMode == "street", "Hotkey [Shift+Y] cycles RALLY -> STREET")
  ecu.cycleAlsMode() -- street -> sport
  ecu.cycleAlsMode() -- sport -> rally
  check(ecu.getDebugState().payload.antiLag.selectedMode == "rally", "Hotkey [Shift+Y] cycles cleanly back to RALLY WRC")

  -- 3) Real Decel Anti-Lag physics in Rally mode: respects Cold Guard when cold, hits full Stage 2 target when warm!
  playedSfxCalls = {}
  spawnedParticles = {}
  stepAlsPhysics(ecu, dev, 5200, 0.0, 3, 28.0, 1.0)
  local coldTargetPsi = ecu.getDebugState().payload.antiLag.targetBoostPSI

  -- Warm engine up to 90 C -> Cold Guard releases -> full Stage 2 Rally ALS target boost!
  if dev.thermals then
    dev.thermals.oilTemperature = 90
    dev.thermals.coolantTemperature = 90
    dev.thermals.cylinderWallTemperature = 95
  end
  stepAlsPhysics(ecu, dev, 5200, 0.0, 3, 28.0, 1.2)
  local pRally = ecu.getDebugState().payload.antiLag
  local revState = ecu.getDebugState().activeContext.revState
  check(coldTargetPsi < pRally.targetBoostPSI - 2.0,
    string.format("Native ALS cooperatively respects ECU Cold Guard boost derate (cold=%.1f PSI -> warm=%.1f PSI)", coldTargetPsi, pRally.targetBoostPSI))
  check(pRally.state == "active" and pRally.boostPSI > 14.0 and pRally.antilagCoef > 0.05 and pRally.flameBurstCount > 0 and #playedSfxCalls > 0,
    string.format("Warm Rally Decel ALS builds full Stage 2 off-throttle boost (%.1f PSI / target %.1f PSI), flames=%d, bangs=%d",
      pRally.boostPSI, pRally.targetBoostPSI, pRally.flameBurstCount, #playedSfxCalls))
  check(revState.limiterOffsetActive == false and electrics.values.alsActive == true and electrics.values.alsState == "active",
    "Active ALS exports electrics.values.als* channels & never falsely triggers Advanced Rev Limiter")

  ecu.toggleAls() -- turn OFF
  check(ecu.getDebugState().payload.antiLag.isEnabled == false and ecu.getDebugState().payload.antiLag.state == "off",
    "Hotkey [Y] turns Anti-Lag cleanly OFF")

  -- 4) Hotkeys [Alt+K] (+250) & [Alt+J] (-250)
  local baseLaunch = ecu.getDebugState().payload.antiLag.launchRPM
  ecu.changeAlsLaunchRPM(250)
  check(ecu.getDebugState().payload.antiLag.launchRPM == baseLaunch + 250,
    string.format("Hotkey [Alt+K] raises 2-Step Launch RPM +250 (%d -> %d)", baseLaunch, baseLaunch + 250))
  ecu.changeAlsLaunchRPM(-250)
  check(ecu.getDebugState().payload.antiLag.launchRPM == baseLaunch,
    string.format("Hotkey [Alt+J] lowers 2-Step Launch RPM -250 (back to %d)", baseLaunch))

  -- 5) Hotkey [U] (setAlsManualHold): <=20% deadzone, stationary proportional 45% vs 100%, moving Rolling ALS, clean release!
  -- Start stationary launch test from rest (turbo at idle spool, just like stopped at the line)
  if dev.turbocharger and dev.turbocharger.reset then dev.turbocharger.reset() end
  ecu.setAlsManualHold(true)
  -- 5a) Deadzone (15% throttle): ZERO ALS boost & standby
  stepAlsPhysics(ecu, dev, 1600, 0.15, 0, 0.0, 0.6)
  local pDead = ecu.getDebugState().payload.antiLag
  check(pDead.state == "standby" and pDead.antilagCoef < 0.02 and pDead.targetBoostPSI == 0,
    "Hotkey [U] at 15% throttle stays in deadzone (standby, zero boost, zero bangs)")

  -- 5b) Stationary 45% throttle vs 100% throttle proportional boost from rest
  if dev.turbocharger and dev.turbocharger.reset then dev.turbocharger.reset() end
  stepAlsPhysics(ecu, dev, baseLaunch + 100, 0.45, 0, 0.0, 1.0)
  local pMid = ecu.getDebugState().payload.antiLag
  local midBoost = pMid.boostPSI
  local midTarget = pMid.targetBoostPSI
  local ctxAls = ecu.getDebugState().activeContext.alsState
  local cutAtLaunch = (dev.ignitionCutTime or 0) > 0 or ctxAls.sparkCutLatched

  stepAlsPhysics(ecu, dev, baseLaunch + 100, 1.00, 0, 0.0, 1.2)
  local pFull = ecu.getDebugState().payload.antiLag
  local fullBoost = pFull.boostPSI
  local fullTarget = pFull.targetBoostPSI
  check(pMid.state == "launch" and cutAtLaunch and math.abs(midBoost - midTarget) < 1.5 and fullTarget > midTarget * 2.5 and fullBoost > midBoost + 8.0,
    string.format("Hotkey [U] stationary scales boost proportionally (45%%->%.1f/%.1f PSI vs 100%%->%.1f/%.1f PSI) & cuts spark at 2-Step RPM",
      midBoost, midTarget, fullBoost, fullTarget))

  -- 5c) Moving Rolling Anti-Lag (90 km/h = 25 m/s + 85% throttle): locks rollingRPM & builds boost!
  ecu.setAlsManualHold(false)
  ecu.setAlsManualHold(true)
  stepAlsPhysics(ecu, dev, 4600, 0.85, 3, 25.0, 1.0)
  local pRoll = ecu.getDebugState().payload.antiLag
  check(pRoll.state == "rolling" and pRoll.rollingRPM >= 4500 and pRoll.rollingRPM <= 4700 and pRoll.boostPSI > 8.0,
    string.format("Hotkey [U] moving engages Rolling ALS (locked %d RPM, boost=%.1f PSI)", pRoll.rollingRPM, pRoll.boostPSI))

  -- 5d) Release [U]: immediately clears spark cut, rolling lock & wastegate override
  ecu.setAlsManualHold(false)
  check(ecu.getDebugState().payload.antiLag.manualHold == false and ecu.getDebugState().payload.antiLag.rollingRPM == 0
    and dev._alsWgOverrideActive ~= true and (dev.ignitionCutTime or 0) == 0,
    "Releasing [U] cleanly cancels Rolling ALS, spark cut & wastegate override")

  -- 6) Hotkey [Shift+U] (toggleAlsLaunch): stationary brake + throttle opens clutch & builds proportional boost
  ecu.toggleAlsLaunch()
  check(ecu.getDebugState().payload.antiLag.launchEnabled == true, "Hotkey [Shift+U] enables 2-Step Launch Control")
  input.brake = 0.8
  electrics.values.brake = 0.8
  electrics.values.clutchRatio = 1.0
  stepAlsPhysics(ecu, dev, baseLaunch + 80, 0.90, 1, 0.0, 1.0)
  local pLaunch = ecu.getDebugState().payload.antiLag
  check(pLaunch.state == "launch" and electrics.values.clutchRatio == 0 and pLaunch.boostPSI > 8.0,
    string.format("2-Step [Shift+U] opens clutch assist & builds real launch boost (%.1f PSI)", pLaunch.boostPSI))
  input.brake = 0
  electrics.values.brake = 0
  ecu.toggleAlsLaunch()

  -- 7) Vehicle Reset ('R') preserves ALS enabled/mode/launch settings & re-calibrates smoothly
  ecu.setAlsMode("rally", true)
  ecu.setAlsLaunch(true, true)
  ecu.onReset()
  ecu.updateGFX(1/60)
  local pAfterReset = ecu.getDebugState().payload.antiLag
  check(pAfterReset.isEnabled == true and pAfterReset.selectedMode == "rally" and pAfterReset.launchEnabled == true and pAfterReset.launchRPM == baseLaunch,
    "Vehicle Reset ('R') preserves ALS enabled/mode/2-Step settings and re-syncs turbo calibration")

  -- 8) Profile persistence & Factory Reset
  ecu.applySavedProfile("mainEngine", {
    activeStageId = "stage2",
    alsConfig = { selectedMode = "street", launchRPM = 3500 }
  })
  local pProf = ecu.getDebugState().payload.antiLag
  check(pProf.selectedMode == "street" and pProf.launchRPM == 3500,
    "Saved profile cleanly restores ALS mode (street) and 2-Step Launch RPM (3500)")

  ecu.resetProfileToFactory()
  local pFact = ecu.getDebugState().payload.antiLag
  check(pFact.isEnabled == false and pFact.launchEnabled == false and pFact.selectedMode == "sport",
    "Factory Reset turns ALS/2-Step OFF and restores default ALS settings")

  -- 9) Naturally Aspirated vehicle: rejects turbo ALS cleanly, supports 2-Step Launch Control!
  local ecuNA, devNA = makeEngineVehicle(vehicles.na_covet)
  ecuNA.setUiLang("tr")
  local okTurboAls = ecuNA.toggleAls()
  check(okTurboAls == false and ecuNA.getDebugState().payload.antiLag.hasTurbo == false and ecuNA.getDebugState().payload.antiLag.state == "noturbo",
    "NA vehicle cleanly rejects turbo ALS & reports noturbo state")
  ecuNA.toggleAlsLaunch()
  local naLaunchRpm = ecuNA.getDebugState().payload.antiLag.launchRPM
  input.brake = 0.8
  electrics.values.brake = 0.8
  stepAlsPhysics(ecuNA, devNA, naLaunchRpm + 100, 0.90, 0, 0.0, 0.5)
  check(ecuNA.getDebugState().payload.antiLag.state == "launch" and ((devNA.ignitionCutTime or 0) > 0 or ecuNA.getDebugState().activeContext.alsState.sparkCutLatched),
    string.format("NA vehicle supports 2-Step Launch Control at %d RPM", naLaunchRpm))
  input.brake = 0
  electrics.values.brake = 0

  -- 10) Diesel vehicle: rolling coal soot with ZERO flame particles!
  local ecuD, devD = makeEngineVehicle(vehicles.diesel_vivace)
  ecuD.setAlsMode("rally", true)
  stepAlsPhysics(ecuD, devD, 3400, 0.0, 3, 25.0, 1.0)
  local pDiesel = ecuD.getDebugState().payload.antiLag
  check(pDiesel.isDiesel == true and pDiesel.smokeBurstCount > 0 and pDiesel.flameBurstCount == 0,
    string.format("Diesel ALS emits dense black soot (%d puffs) with ZERO flame bursts (%d)", pDiesel.smokeBurstCount, pDiesel.flameBurstCount))
end

print(string.format("\n========================================"))
print(string.format("TEST SUMMARY: %d PASSED, %d FAILED", passed, failed))
print(string.format("========================================\n"))
if failed > 0 then
  os.exit(1)
end
