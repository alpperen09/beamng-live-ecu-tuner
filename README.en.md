<div align="center">

![BeamNG Live ECU Tuner](https://img.shields.io/badge/BEAMNG_LIVE_ECU_TUNER-E53935?style=for-the-badge&logo=speedtest&logoColor=white)
![Platform](https://img.shields.io/badge/BEAMNG.DRIVE-v0.40%2B-0078D7?style=for-the-badge&logo=steam&logoColor=white)
![License](https://img.shields.io/badge/LICENSE-MIT-2EA043?style=for-the-badge&logo=github&logoColor=white)
![Tests](https://img.shields.io/badge/TESTS-144_PASSED-0EA5E9?style=for-the-badge&logo=lua&logoColor=white)
![Version](https://img.shields.io/badge/VERSION-v1.1.0-F97316?style=for-the-badge&logo=rocket&logoColor=white)

<h3>Universal Auto-Calibrating Live Powertrain ECU Tuning System for BeamNG.drive v0.40+</h3>

<p>
  <a href="#-features">Features</a> •
  <a href="#-ui-gallery">Screenshots</a> •
  <a href="#-compatibility--calibration">Compatibility</a> •
  <a href="#-installation">Installation</a> •
  <a href="#-hotkeys">Hotkeys</a> •
  <a href="#-faq--troubleshooting">FAQ</a> •
  <a href="#-roadmap">Roadmap</a> •
  <a href="https://github.com/alpperen09/beamng-live-ecu-tuner/releases/latest">Download</a>
</p>

<p>
  <a href="./README.md">🇹🇷 Türkçe</a> &nbsp;|&nbsp; <strong>🇬🇧 English</strong>
</p>

<br>

<img src="docs/screenshots/en/tuning.png" alt="Universal ECU Tuner - Tuning Tab" width="520">

</div>

---

## 🚀 Overview

**BeamNG Live ECU Tuner (`v1.1.0`)** is a universal, physics-driven live ECU tuning mod for **BeamNG.drive v0.40+**. Without modifying any original game files, it automatically activates on stock and modded **Naturally Aspirated (NA) Petrol**, **Turbo Petrol**, **Turbo Diesel**, **NA Diesel**, **Supercharged** *(Roots / Screw / Centrifugal)*, and **Twincharged** combustion vehicles.

Rather than applying a flat global multiplier to every car, the built-in **Engine Analyzer & Stage Calibrator** inspects each vehicle's real engine architecture, factory torque curve, turbo map headroom, mechanical torque rating, physical RPM limit, and block material to compute **vehicle-specific Stage 1 / Stage 2 / Stage 3 tunes**.

---

## 🖼️ UI Gallery

A 10-tab (5×2) live in-game AngularJS UI App supporting English & Turkish, PSI/BAR + HP/kW units, live auto-applying sliders, native BeamNG toast notifications, `-`/`+` compact HUD mode, and full `Alt + E` visibility toggle:

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/en/tuning.png" alt="TUNING Tab" width="100%">
      <br><strong>TUNING</strong> — Stage 1–3, Indestructible Engine/Clutch &amp; Thermal Protection
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/en/exhaust.png" alt="EXHAUST Tab" width="100%">
      <br><strong>EXHAUST</strong> — 8 Rev Limiter Styles (incl. Limiter Delete) &amp; Exhaust Valve Controller
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/en/fuel.png" alt="FUEL Tab" width="100%">
      <br><strong>FUEL</strong> — Color-Coded Performance (Blue), Normal (Green) &amp; Poor Fuels (Red)
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/en/antilag.png" alt="ANTI-LAG Tab" width="100%">
      <br><strong>ANTI-LAG</strong> — Integrated Street/Sport/Rally ALS, 2-Step Launch &amp; Rolling ALS
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/en/wear.png" alt="WEAR Tab" width="100%">
      <br><strong>WEAR</strong> — Subsystem Health, Blue-Smoke Oil Burning &amp; Targeted Repairs
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/en/dyno.png" alt="DYNO Tab" width="100%">
      <br><strong>DYNO</strong> — Live Stock vs Tuned HP/Nm Graph &amp; 0–100 / 100–200 / 1/4 Mile Runs
    </td>
  </tr>
</table>

---

## 🎬 In-Game Demo & Audio Showcase

> [!NOTE]
> Short in-game GIF/video clips are coming soon to showcase:
> - **🔊 Rev Limiter & `LIMITER DELETE` Comparison:** `Gunshot`, `Bee*R Stutter`, `Popcorn (Diesel)`, and unlimited free-revving past redline.
> - **🎺 Exhaust Valve Transitions:** Real-time FMOD tone shift across `Closed` → `Sport` → `Open Pipe`.
> - **❄️ Realistic Cold Start (`-10°C`):** Extended cranking, high-idle Startup Flare, Catalyst Warm-Up bark, and tailpipe condensation steam.
> - **💨 Engine Wear & Oil Burning:** Native blue oil smoke on worn piston rings and audible bearing knock under oil starvation.

---

## ✨ Features

### 10-Tab Live Interface (5×2 Layout)

| # | Tab | Highlights |
| :-: | :--- | :--- |
| **1** | **`TUNING`** | `STOCK`, `STAGE 1`, `STAGE 2`, `STAGE 3`, `CUSTOM` presets • **`Indestructible Engine`** &amp; **`Indestructible Clutch`** shields • **Thermal Protection** (`Strict / Balanced / Off` + 6 live sensors) • Auto-Calibration Profile. |
| **2** | **`EXHAUST`** | Live **Advanced Rev Limiter** (8 cut styles + 8 FMOD sound banks + **`LIMITER DELETE`**) • Live **Aftermarket Exhaust Valve Controller** (6 modes + 4 EQ tones). |
| **3** | **`FUEL`** | All fuels unified with color coding: **Blue (Performance / Race)**, **Green (Normal / Standard + Clean)**, and **Red (Low-Octane / Cetane + Aged / Dirty / Water-Mixed)**. |
| **4** | **`MAP`** | Instant live-applying custom calibration sliders (Low/Mid/High RPM torque, global trim, turbo target boost &amp; spool, SC pulley &amp; bypass, rev limiter, throttle curve, AFR enrichment, overrun burble). |
| **5** | **`ANTI-LAG`** | Seamless integration with [`beamng-als`](https://github.com/alpperen09/beamng-als) — live boost bar with target marker, Turbo RPM, EGT, `STREET / SPORT / RALLY WRC` modes, `2-Step Launch`, and `Rolling ALS [U]`. |
| **6** | **`SYSTEM`** | Persistent per-vehicle profiles (`profiles.json`) management and `Alt + E` toggle hotkey indicator. |
| **7** | **`COLD START`** | **Realistic Cold Start** toggles, ambient climate selector (`Auto / 16°C / 4°C / -10°C`), cold soak triggers, and live cold-engine telemetry. |
| **8** | **`WEAR`** | Piston rings/compression, rod/crank bearings, plugs/injectors, turbo/SC seals • Real oil system &amp; viscosity (`5W-30 / 5W-40 / 10W-60`), blue oil smoke, targeted maintenance, and real fault presets. |
| **9** | **`BOOST BY GEAR`** | Live per-gear boost limits (`G1..Gn`) and instant traction ramps (`Wet`, `Street`, `Drag`, `100% Flat`). |
| **10** | **`DYNO`** | Real-time Dyno chart (`Stock` dashed vs `Active` solid curves + live RPM cursor), full delta comparison table, and `0–100 km/h`, `100–200 km/h`, `1/4 Mile` road benchmarks. |

### Real BeamNG v0.40 Physics & FMOD Audio Systems

- **🛡️ `Indestructible Engine` &amp; `Indestructible Clutch`:**
  - **Indestructible Engine:** Prevents catastrophic over-torque (`maxTorqueRating` / `overTorqueDamage`), over-rev (`maxPhysicalAV` / `overRevDamage`), and thermal meltdown blowups while pausing stress wear; cleanly restores factory limits when turned off.
  - **Indestructible Clutch:** Automatically detects **Manual (`frictionClutch`)**, **Centrifugal (`centrifugalClutch`)**, **Dual-Clutch (`dctGearbox`)**, and **Automatic (`torqueConverter`)** drivetrains, raises finite torque capacity + recalculates `calculateInertia()` spring angles (preventing slip and overheating with zero `NaN` on disengage), and restores exact OEM specs when off.
- **🔊 Advanced Rev Limiter &amp; `LIMITER DELETE`:**
  - 8 authentic 2000Hz limiter profiles: `OEM Soft`, `Fuel Cut`, `Fast Rally`, `Slow Chop`, `Gunshot`, `Popcorn (Diesel)`, `Bee*R Stutter`, and **`Limiter Delete`** *(removes redline cut and extends high-RPM breathing curve freely past redline)*.
  - 8 native BeamNG FMOD exhaust sound banks, live cut frequency (`4–28 Hz`), RPM bounce (`40–500 RPM`), flame intensity, and bang volume.
- **🎺 Aftermarket Exhaust Valve Controller:**
  - 6 modes (`Closed`, `Comfort`, `Smart Auto`, `Sport`, `Open Pipe`, `Manual 0–100%`) + 4 FMOD 5-band EQ profiles (`OEM`, `Deep Bass`, `Raspy`, `Raw Pipe`), real `mufflingOffset`/`gainOffset`, and realistic backpressure dyno flow delta.
- **❄️ Realistic Cold Start Simulation:**
  - Cools real engine/oil/coolant/exhaust temperatures to ambient climate; models cold cranking duration (including E85/diesel cold volatility), **Startup Flare**, **Catalyst Warm-Up Bark**, cold oil friction, cold enrichment, tailpipe condensation steam, and optional **Cold Engine Guard**.
- **⛽ Color-Coded Fuel &amp; Purity Physics:**
  - **Performance (Blue):** `98/100 RON`, `E85 (105 RON)`, `110 RON Race`, `C16/Meth (118 RON)` *(Diesel: `58 CN`, `65 CN`, `Race + WMI`)*.
  - **Normal (Green):** `95 RON Standard` *(Diesel: `EN590 51 CN`)* + `CLEAN` purity.
  - **Poor (Red):** `91 RON`, `87 RON` *(Diesel: `42 CN`, `38 CN`)* + `AGED`, `DIRTY`, `WATER-MIXED` *(real power loss, detonation knock, misfires, and dirty exhaust smoke)*.
- **🔧 Engine Wear &amp; Oil Burning:**
  - Native blue oil-burning smoke (`36/38` particles), live oil consumption (`L/1000km`), audible rod bearing knock (`failure_engine_knock`) on oil starvation/bearing wear, and targeted repairs.
- **🔔 Native BeamNG Toast Notifications &amp; Compact HUD:**
  - Every setting change fires BeamNG's native icon toast notification (`powerGauge05`, `fuelPumpFilling`, `exhaustMuffler`, `coolantTemp`, `engine`, `transmissionM`, `cogs`) in the active language.
  - Top-right **`-` / `+`** collapses/expands the lower tabs while keeping the top telemetry gauges (large **Oil Temp** + compact **Coolant Temp**, `HP`/`Nm`/`PSI` peak labels) visible as a sleek compact HUD.

---

## 🚗 Compatibility & Calibration

### Engine & Drivetrain Compatibility Matrix

| Engine / Drivetrain Type | Stage 1–3 & MAP | Boost By Gear | Fuel / WMI | Limiter & Valves | Indestructible Shields |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **NA Petrol** | ✅ | ➖ *(Shows Load %)* | ✅ *(87–118 RON / E85)* | ✅ *(Flames + 8 styles)* | ✅ *(Engine + Clutch)* |
| **Turbo Petrol** | ✅ | ✅ *(Wastegate)* | ✅ *(87–118 RON / E85)* | ✅ *(Flames + 8 styles)* | ✅ *(Engine + Clutch)* |
| **Turbo Diesel** | ✅ | ✅ *(Wastegate)* | ✅ *(38–65 CN + WMI)* | ✅ *(Popcorn Black Smoke)* | ✅ *(Engine + Clutch)* |
| **NA Diesel** | ✅ | ➖ | ✅ *(38–65 CN + WMI)* | ✅ *(Popcorn Black Smoke)* | ✅ *(Engine + Clutch)* |
| **Supercharged (Roots/Screw/Centr.)** | ✅ | ✅ *(Bypass)* | ✅ *(87–118 RON / E85)* | ✅ *(Flames + 8 styles)* | ✅ *(Engine + Clutch)* |
| **Twincharged** | ✅ | ✅ *(Turbo + SC)* | ✅ *(87–118 RON / E85)* | ✅ *(Flames + 8 styles)* | ✅ *(Engine + Clutch)* |
| **Manual / DCT / Auto / Centrifugal** | ✅ | ✅ | ✅ | ✅ | ✅ *(`frictionClutch`, `dctGearbox`, `torqueConverter`, `centrifugalClutch`)* |
| **Electric Vehicles (EV)** | ➖ *(Auto-standby, zero errors)* | ➖ | ➖ | ➖ | ➖ |

### 📊 Real Vehicle Auto-Calibration Benchmarks (Stock → Stage 3)

Measured directly inside BeamNG.drive v0.40's real `combustionEngine.lua` & `turbocharger.lua` / `supercharger.lua` LuaJIT engine — showing non-uniform, vehicle-specific scaling:

| Vehicle / Architecture | Factory (Stock) | Stage 1 | Stage 2 | Stage 3 | Stage 3 Redline |
| :--- | :--- | :---: | :---: | :---: | :---: |
| **Vivace 2.5T** *(Turbo Petrol — High Headroom)* | `278.1 HP` / `349.1 Nm` @ `7000 RPM` | **+14.2%** | **+29.4%** | **+46.6%** | `7750 RPM` *(+750)* |
| **Twincharged Mod** *(Turbo + Supercharger)* | `267.3 HP` / `373.4 Nm` @ `7500 RPM` | **+14.9%** | **+30.2%** | **+47.6%** | `8250 RPM` *(+750)* |
| **Vivace 2.0D** *(Turbo Diesel)* | `178.5 HP` / `353.3 Nm` @ `4800 RPM` | **+9.2%** | **+20.4%** | **+32.5%** | `5200 RPM` *(+400)* |
| **Race Turbo 915 HP** *(Already-Stressed Race Build)* | `914.8 HP` / `938.2 Nm` @ `8500 RPM` | **+7.5%** | **+17.3%** | **+27.5%** | `8850 RPM` *(+350)* |
| **Barstow V8 SC** *(Supercharged)* | `308.5 HP` / `484.1 Nm` @ `5250 RPM` | **+8.2%** | **+15.3%** | **+22.9%** | `5850 RPM` *(+600)* |
| **Covet 1.5 NA** *(Naturally Aspirated Petrol)* | `99.9 HP` / `120.7 Nm` @ `7000 RPM` | **+7.4%** | **+14.4%** | **+21.9%** | `7650 RPM` *(+650)* |

---

## 🧩 Companion Mod & Mod Compatibility

### Universal Anti-Lag System (`beamng-als`) Integration

Designed for native co-existence with sibling project [**Universal Anti-Lag System (`beamng-als`)**](https://github.com/alpperen09/beamng-als). When `universal_antilag_als.zip` is installed and enabled, all live ALS controls unlock inside the **`ANTI-LAG`** tab (with zero wastegate or rev-limiter conflicts between ECU and ALS):

| ALS Hotkey | Function |
| :--- | :--- |
| **`Y`** | Toggle Anti-Lag ON / OFF |
| **`Shift + Y`** | Cycle Mode (`STREET → SPORT → RALLY WRC`) |
| **`U`** *(hold + throttle > 20%)* | **Rolling Anti-Lag** while moving / Proportional **Instant 2-Step Spool** while stationary |
| **`Shift + U`** | Toggle 2-Step Launch Control ON / OFF *(works on NA vehicles too)* |
| **`Alt + K`** / **`Alt + J`** | Increase / Decrease 2-Step Launch RPM (`±250 RPM`) |

- **Modded Vehicles & Engine Packs:** Never touches vanilla files (loads dynamically via `lua/vehicle/extensions/auto/`), ensuring full compatibility with custom vehicles and modded engine packs using BeamNG's `combustionEngine`.

---

## 📦 Installation

1. Download `universal_ecu_tuner.zip` from [**Releases**](https://github.com/alpperen09/beamng-live-ecu-tuner/releases/latest) *(or build locally with `python scripts/build_mod_zip.py`)*.
2. Copy the ZIP **without extracting** into your BeamNG.drive user mods folder:
   ```text
   %LOCALAPPDATA%\BeamNG\BeamNG.drive\current\mods\universal_ecu_tuner.zip
   ```
3. Launch BeamNG.drive and verify the mod is **Active** under **Repository → Mods Manager**.
4. Add the in-game panel via **ESC → UI Apps → Edit Apps → Add App → Universal ECU Tuner**.

---

## ⌨️ Hotkeys

| Key / Menu | Action | Notes |
| :--- | :--- | :--- |
| **`Alt + E`** | **Completely Hide / Restore Universal ECU UI** | Default binding (rebindable in BeamNG Controls) |
| **Header `-` / `+`** | Collapse / expand lower tabs (keeps live gauges as compact HUD) | Saved persistently |
| **Radial Menu (`E`)** | `ECU Tuning` → Quick Stage, Exhaust Valve, Cold Start | Available on all ICE vehicles |
| **Controls → Vehicle** | `Cycle Tuning Stage`, `Toggle Stock/Tuned`, `Cycle Exhaust Valve`, `Cycle Rev Limiter Sound` | Optional custom bindings |

---

## ❓ FAQ & Troubleshooting

<details>
<summary><strong>UI App doesn't show up or still shows an older UI version after updating?</strong></summary>

1. Verify `universal_ecu_tuner` is active in **Repository → Mods Manager** and make sure no duplicate ZIP copies exist in your mods folder.
2. Press **`F5`** in-game to refresh BeamNG's UI cache, or restart the game.
</details>

<details>
<summary><strong><code>Alt + E</code> isn't working or I want to rebind it?</strong></summary>

- Open **Options → Controls → Vehicle**, find `Universal ECU: Show / Hide UI Panel`, and bind any key or combo you prefer.
- If you hot-enabled the mod mid-session, bindings refresh automatically; if needed, press `Ctrl + L` or restart BeamNG.
</details>

<details>
<summary><strong>The <code>ANTI-LAG</code> tab says "Mod Not Detected"?</strong></summary>

- The `ANTI-LAG` tab controls the optional companion mod [**beamng-als**](https://github.com/alpperen09/beamng-als) (`universal_antilag_als.zip`). Once installed and enabled in Mods Manager, click **`RE-CHECK ALS MOD`**.
</details>

<details>
<summary><strong>Where are vehicle profiles & preferences saved, and how do I reset them?</strong></summary>

- Profiles live in `%LOCALAPPDATA%\BeamNG\BeamNG.drive\current\settings\universalEcuTuner\profiles.json`, and UI prefs (`lang`, `units`, compact HUD) in `prefs.json`.
- Click **`Factory Reset`** in `TUNING` or delete individual profiles (`×`) in `SYSTEM`.
</details>

<details>
<summary><strong>Engine blows up or clutch slips under extreme torque?</strong></summary>

- Turn ON **`Indestructible Engine`** and **`Indestructible Clutch`** under **`TUNING → ENGINE & CLUTCH PROTECTION`**. Both take effect live and protect manual, DCT, centrifugal, and automatic drivetrains.
</details>

---

## 🗺️ Roadmap

Planned features for upcoming releases (`v1.2+`):

- [ ] **Automatic Fuel Switching by Stage (Stage 1 / 2 / 3):** Optional toggle to auto-pair recommended fuel grades per Stage.
- [ ] **`Ctrl + Q` Vanilla Drive Mode → Stage Mapping:** Sync BeamNG's built-in drive modes *(Comfort / Sport / Race / ESC Off)* directly with Stock / Stage 1–2–3.
- [ ] **TCU / Transmission Tuning Module:** Automatic & DCT shift speed, aggressive/eco shift RPM (`shiftPoints`), torque converter lockup RPM, and downshift rev-match blip.
- [ ] **NOS / Nitrous Oxide Controller:** Live shot size (`50–300 HP`), activation RPM, throttle threshold, and 1st-gear lockout via native `nitrousOxideInjection`.
- [ ] **Multi-Slot Custom Maps (`Map 1 / Map 2 / Map 3`):** Save multiple custom calibrations per vehicle *(Daily / Track / Drag)* with instant live switching.
- [ ] **Profile Sharing (Import / Export):** Share custom ECU, rev limiter, and exhaust setups via clean JSON/code strings.
- [ ] **Live Telemetry Datalogger:** Record and review RPM, Boost, AFR, EGT, Oil Temp, and Knock over time.
- [ ] **Per-Gear Torque Limit (ECU Traction) for NA & SC Engines:** Smooth 1st/2nd-gear torque limiting even without a turbocharger.
- [ ] **Eco & Valet Modes:** Low-boost/soft-throttle fuel saver (**Eco**) and RPM/speed/power-capped protection (**Valet**).
- [ ] **Smart Cold-Engine Pop/Bang & Hardcut Lockout:** Automatically suppresses aggressive burbles/hardcut while oil `< 70°C` and unlocks once warm.
- [ ] **Customizable Mini HUD & Themes:** Opacity, accent colors, and selectable compact gauge cards.
- [ ] **BeamMP Multiplayer Synchronization:** Improved sync of rev limiter bangs, exhaust valve acoustics, and oil-burning smoke across multiplayer sessions.

---

## 📜 Changelog

<details open>
<summary><strong>v1.1.0</strong> — Stable Release (Latest)</summary>

- Added real BeamNG physics **`Indestructible Engine`** and **`Indestructible Clutch`** *(Manual/DCT/Auto/Centrifugal)* shields in `TUNING`.
- Added real **`LIMITER DELETE`** as the 8th option in Advanced Rev Limiter (`EXHAUST`).
- Reorganized UI into a crisp 10-tab (5×2) layout (`TUNING / EXHAUST / FUEL / MAP / ANTI-LAG` • `SYSTEM / COLD START / WEAR / BOOST BY GEAR / DYNO`) and moved Thermal Protection into `TUNING`.
- Removed Apply/Save buttons on `MAP`, `BOOST BY GEAR`, and `EXHAUST` — all controls now apply live seamlessly.
- Unified all fuels into a single color-coded `FUEL` tab (Blue Performance / Green Normal / Red Poor + Purity).
- Added native BeamNG icon toast notifications for every setting, swapped Oil/Coolant gauge prominence, added `HP`/`Nm`/`PSI` max units, `-`/`+` compact HUD, and **`Alt + E`** full UI toggle hotkey.
- Verified **144 / 144** real BeamNG.drive v0.40 LuaJIT physics & integration tests.
</details>

<details>
<summary><strong>v1.0.0</strong> — Major Feature Expansion</summary>

- Added Advanced Rev Limiter (7 styles, 8 FMOD sound banks), Realistic Cold Start, Aftermarket Exhaust Valve Controller, Race Fuel Selector, Engine Wear & Oil Burning menu, and integrated Anti-Lag (`ALS`) tab.
</details>

<details>
<summary><strong>v0.0-beta</strong> — Initial Beta</summary>

- Initial release with per-vehicle auto-calibrating Stages 1–3, Custom map, per-gear boost, live Dyno comparison, thermal protection, and persistent vehicle profiles.
</details>

---

## 🏗️ Architecture, Testing & Contributing

```text
src/
├── lua/
│   ├── ge/extensions/
│   │   ├── universalEcuManager.lua                  # Persistent profiles, UI prefs & Alt+E toggle
│   │   └── core/input/actions/universalEcu.json     # BeamNG input actions
│   └── vehicle/
│       ├── extensions/auto/universalEcu.lua         # Auto-loaded per-vehicle ECU orchestrator
│       └── universalEcu/
│           ├── engineAnalyzer.lua                   # Engine, turbo/SC & clutch baseline analyzer
│           ├── stageCalibrator.lua                  # Per-vehicle Stage 1–3 auto-calibration
│           ├── ecuRuntime.lua                       # Live torqueCurve, boost, Indestructible Engine/Clutch
│           ├── advancedRevLimiter.lua               # 2000Hz 8-style rev limiter + Limiter Delete + FMOD SFX
│           ├── exhaustValve.lua                     # 6-mode exhaust valve + FMOD 5-band EQ
│           ├── coldStart.lua                        # Realistic cold start & Cold Engine Guard
│           ├── raceFuel.lua                         # Performance/Normal/Poor fuel & purity physics
│           ├── wearAndThermals.lua                  # Thermal protection, oil burning, wear & knock
│           └── telemetry.lua                        # Live telemetry, Dyno & road benchmarks
├── settings/inputmaps/
│   └── keyboard_universal_ecu_tuner.json            # Default Alt+E keyboard map
└── ui/modules/apps/UniversalEcuTuner/
    ├── app.js                                       # 10-tab AngularJS + Canvas live UI App
    └── app.json                                     # BeamNG UI App manifest
```

### Automated Physics Test Suite & Build

Verified inside BeamNG.drive v0.40's real LuaJIT 5.1 engine against native `combustionEngine.lua`, `turbocharger.lua`, `supercharger.lua`, `combustionEngineThermals.lua`, `frictionClutch.lua`, `dctGearbox.lua`, and `torqueConverter.lua` (**144 automated tests passing**):

```bash
# Run full real BeamNG.drive v0.40 LuaJIT + powertrain physics test suite (144/144)
python tests/run_tests.py

# Build install-ready mod archive (dist/universal_ecu_tuner.zip)
python scripts/build_mod_zip.py
```

### Contributing & Bug Reports

Feel free to open an [**Issue**](https://github.com/alpperen09/beamng-live-ecu-tuner/issues) for bug reports or feature suggestions. When reporting a bug, please include the vehicle/mod name and any relevant lines from `beamng.log`.

### 📄 License

This project is licensed under the [MIT License](./LICENSE).

---

<div align="center">
  <sub>Built with ❤️ for BeamNG.drive v0.40+ — <a href="./README.md">Türkçe Dokümantasyon</a></sub>
</div>
