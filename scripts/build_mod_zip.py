"""
Builds the install-ready BeamNG.drive v0.40+ mod ZIP archive from src/ -> dist/universal_ecu_tuner.zip
and verifies archive structure, CRC integrity, and VFS paths.
"""
import json
import os
import zipfile

WORKSPACE = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC_DIR = os.path.join(WORKSPACE, "src")
DIST_DIR = os.path.join(WORKSPACE, "dist")
ZIP_PATH = os.path.join(DIST_DIR, "universal_ecu_tuner.zip")

REQUIRED_ENTRIES = {
    "mod_info/UECUTUNER/info.json",
    "mod_info/UECUTUNER/icon.jpg",
    "scripts/universalEcuTuner/modScript.lua",
    "lua/ge/extensions/universalEcuManager.lua",
    "lua/ge/extensions/core/input/actions/universalEcu.json",
    "settings/inputmaps/keyboard_universal_ecu_tuner.json",
    "lua/vehicle/extensions/auto/universalEcu.lua",
    "lua/vehicle/universalEcu/engineAnalyzer.lua",
    "lua/vehicle/universalEcu/stageCalibrator.lua",
    "lua/vehicle/universalEcu/ecuRuntime.lua",
    "lua/vehicle/universalEcu/wearAndThermals.lua",
    "lua/vehicle/universalEcu/telemetry.lua",
    "lua/vehicle/universalEcu/advancedRevLimiter.lua",
    "lua/vehicle/universalEcu/exhaustValve.lua",
    "lua/vehicle/universalEcu/coldStart.lua",
    "lua/vehicle/universalEcu/raceFuel.lua",
    "lua/vehicle/universalEcu/antiLag.lua",
    "ui/modules/apps/UniversalEcuTuner/app.json",
    "ui/modules/apps/UniversalEcuTuner/app.js",
    "ui/modules/apps/UniversalEcuTuner/app.png",
}

def build_zip():
    os.makedirs(DIST_DIR, exist_ok=True)
    added = []
    with zipfile.ZipFile(ZIP_PATH, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for root, _, files in os.walk(SRC_DIR):
            for fn in sorted(files):
                full_path = os.path.join(root, fn)
                arcname = os.path.relpath(full_path, SRC_DIR).replace("\\", "/")
                zf.write(full_path, arcname)
                added.append(arcname)

    # Verify archive integrity and contents
    with zipfile.ZipFile(ZIP_PATH, "r") as zf:
        bad = zf.testzip()
        assert bad is None, f"Corrupt ZIP entry: {bad}"
        names = set(zf.namelist())
        missing = REQUIRED_ENTRIES - names
        assert not missing, f"Missing required entries in ZIP: {missing}"
        for name in sorted(names):
            assert "\\" not in name, f"Backslash found in ZIP entry: {name}"
            if name.startswith("mod_info/") and name.endswith("/info.json"):
                mod_id = name.split("/")[1]
                assert mod_id.isalnum(), f"BeamNG mod_info folder must be alphanumeric (no underscores): {mod_id}"
            if name.endswith(".json"):
                json.loads(zf.read(name).decode("utf-8"))

    size_kb = os.path.getsize(ZIP_PATH) / 1024.0
    print(f"Built install-ready mod archive: {ZIP_PATH} ({size_kb:.1f} KB, {len(added)} files)")
    for entry in sorted(added):
        print(f"  + {entry}")

if __name__ == "__main__":
    build_zip()
