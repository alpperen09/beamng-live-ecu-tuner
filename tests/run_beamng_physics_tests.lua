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

objectId = 101
playerInfo = { firstPlayerSeated = true, anyPlayerSeated = true }

obj = {
  getId = function() return objectId end,
  getRelativeAirDensity = function() return 1.0 end,
  getEnvTemperature = function() return 293.15 end, -- 20 C
  getEnvPressure = function() return 101325 end,
  getGravity = function() return -9.81 end,
  getFrontAirflowSpeed = function() return 18.0 end,
  getGroundSpeed = function() return 20.0 end,
  inWater = function() return false end,
  applyTorqueAxisCouple = nop,
  addParticleByNodesRelative = nop,
  createSFXSource = function() return 1 end,
  createSFXSource2 = function() return 1 end,
  setVolume = nop,
  setVolumePitch = nop,
  setVolumePitchCT = nop,
  playSFX = nop,
  playSFXOnceCT = nop,
  stopSFX = nop,
  cutSFX = nop,
  queueGameEngineLua = function(_, cmd)
    table.insert(geQueuedCommands, cmd)
  end
}

guihooks = {
  trigger = function(name, data)
    triggeredEvents[name] = data
  end,
  message = nop,
  messageForSeatedPlayers = nop,
  send = nop
}
gui = guihooks
streams = { willSend = function() return false end, drawGraph = nop }
sounds = {
  usesOldCustomSounds = false,
  hzToFMODHz = function(x) return x end,
  createSoundObj = function() return { setVolumePitch = nop } end,
  playSoundOnceFollowNode = nop,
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
  engineData = {},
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

  electrics.values.ignitionLevel = 2
  electrics.values.throttle = 0
  electrics.values.throttleFactor = 1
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

  for _, cmd in ipairs(geQueuedCommands) do
    local fn, err = loadstring(cmd)
    check(fn ~= nil, "Queued GE command valid Lua")
    if fn then fn() end
  end

  -- Now spawn a brand-new instance of the same vehicle and simulate GE profile load!
  local ecu2, dev2 = makeEngineVehicle(vehicles.turbo_vivace)
  extensions.universalEcu = ecu2
  local pKey = ecu2.getDebugState().payload.vehicleInfo.profileKey
  mgr.onVehicleRequestProfile(objectId, pKey, "mainEngine")

  local restored = ecu2.getDebugState().payload.activeConfig
  check(restored.stageId == "custom" and restored.revLimiterRPM == 7550 and restored.turboTargetPSI == 20.5 and restored.thermalProtectionMode == "strict",
    string.format("Saved Custom profile auto-restored on fresh vehicle spawn (stage=%s, boost=%.1f PSI, rev=%d RPM, prot=%s)",
      restored.stageId, restored.turboTargetPSI, restored.revLimiterRPM, restored.thermalProtectionMode))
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
  ecu.setThermalProtectionMode("strict")
  ecu.setGearBoost(true, { [1]=70, [2]=85, [3]=95, [4]=100, [5]=100, [6]=100 })
  ecu.serviceEngine()
  ecu.setStage("stock", false)
  ecu.updateGFX(1/60)
  setmetatable(_G, origMT)
  check(#leakedGlobals == 0, "Zero accidental global writes across all ECU operations" .. (#leakedGlobals > 0 and (" (leaked: " .. table.concat(leakedGlobals, ", ") .. ")") or ""))
end

print(string.format("\n========================================"))
print(string.format("TEST SUMMARY: %d PASSED, %d FAILED", passed, failed))
print(string.format("========================================\n"))
if failed > 0 then
  os.exit(1)
end
