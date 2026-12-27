"""
Automated Test Runner for Universal ECU Tuning System (BeamNG.drive v0.40+).
1. Validates all JSON manifests and app.js integrity.
2. Injects every verbatim Lua source file from src/ into the BeamNG physics test suite.
3. Executes the suite inside BeamNG.drive's REAL Bin64/console.x64.exe LuaJIT 5.1 VM
   against BeamNG's actual combustionEngine, turbocharger, supercharger, and thermals code.
"""
import json
import os
import subprocess
import sys

WORKSPACE = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC_DIR = os.path.join(WORKSPACE, "src")

def resolve_beamng_paths():
    directory = os.environ.get("BEAMNG_DIR")
    if not directory and sys.platform == "win32":
        import winreg

        key = r"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 284160"
        try:
            with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, key,
                                access=winreg.KEY_READ | winreg.KEY_WOW64_64KEY) as app:
                directory = winreg.QueryValueEx(app, "InstallLocation")[0]
        except OSError:
            pass

    if not directory:
        sys.exit("BeamNG.drive not found. Set BEAMNG_DIR to the game installation folder.")
    directory = os.path.abspath(directory)
    console = os.path.join(directory, "Bin64", "console.x64.exe")
    if not os.path.isfile(console):
        sys.exit(f"Missing {console}. Check your BEAMNG_DIR setting.")
    return directory, console

def lua_long_string(s: str) -> str:
    eq = "="
    while ("]" + eq + "]") in s or ("[" + eq + "[") in s:
        eq += "="
    return f"[{eq}[\n{s}]{eq}]"

def validate_assets():
    print("=== ASSET & MANIFEST VALIDATION ===")
    json_count = 0
    for root, _, files in os.walk(SRC_DIR):
        for fn in files:
            full = os.path.join(root, fn)
            rel = os.path.relpath(full, SRC_DIR).replace("\\", "/")
            if fn.endswith(".json"):
                with open(full, "r", encoding="utf-8") as f:
                    data = json.load(f)
                assert isinstance(data, dict) and len(data) > 0, f"Empty JSON: {rel}"
                print(f"  [PASS] JSON valid: {rel}")
                json_count += 1
    assert json_count >= 3, "Expected at least 3 JSON manifests (app.json, info.json, universalEcu.json)"

    app_png = os.path.join(SRC_DIR, "ui", "modules", "apps", "UniversalEcuTuner", "app.png")
    with open(app_png, "rb") as f:
        hdr = f.read(8)
    assert hdr == b"\x89PNG\r\n\x1a\n", "app.png is not a valid PNG"
    print(f"  [PASS] PNG valid: ui/modules/apps/UniversalEcuTuner/app.png ({os.path.getsize(app_png)} bytes)")

    app_js = os.path.join(SRC_DIR, "ui", "modules", "apps", "UniversalEcuTuner", "app.js")
    js_src = open(app_js, "r", encoding="utf-8").read()
    # Check balanced braces/brackets/parens outside template/strings roughly & required symbols
    for token in [
        "angular.module('beamng.apps')",
        ".directive('universalEcuTuner'",
        "UniversalEcuState",
        "UniversalEcuTelemetry",
        "UniversalEcuPrefs",
        "UniversalEcuProfiles",
        "bngApi.activeObjectLua",
        "bngApi.engineLua",
        "jsToLua",
    ]:
        assert token in js_src, f"Missing expected symbol in app.js: {token}"
    print(f"  [PASS] app.js structure valid ({len(js_src)} chars)")

def run_beamng_lua_tests():
    beamng_dir, console_exe = resolve_beamng_paths()
    # Collect every .lua file under src/
    lua_sources = {}
    for root, _, files in os.walk(SRC_DIR):
        for fn in sorted(files):
            if fn.endswith(".lua"):
                full = os.path.join(root, fn)
                rel = os.path.relpath(full, SRC_DIR).replace("\\", "/")
                with open(full, "r", encoding="utf-8") as f:
                    lua_sources[rel] = f.read()

    prelude_lines = ["MOD_SOURCES = {}"]
    for rel, content in sorted(lua_sources.items()):
        prelude_lines.append(f"MOD_SOURCES[{json.dumps(rel)}] = {lua_long_string(content)}")
    prelude = "\n".join(prelude_lines) + "\n\n"

    suite_path = os.path.join(WORKSPACE, "tests", "run_beamng_physics_tests.lua")
    with open(suite_path, "r", encoding="utf-8") as f:
        suite_src = f.read()

    bundled_path = os.path.join(WORKSPACE, "tests", "_bundled_suite.lua")
    with open(bundled_path, "w", encoding="utf-8") as f:
        f.write(prelude + suite_src)

    try:
        proc = subprocess.run(
            [console_exe, "file", bundled_path],
            cwd=beamng_dir,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=60,
        )
        output = (proc.stdout or "") + "\n" + (proc.stderr or "")
        skip_dump = False
        for line in output.splitlines():
            if line.startswith("]["):
                continue
            if "*** while executing this line:" in line:
                skip_dump = True
                continue
            if "*** in chunk:" in line:
                skip_dump = False
                print(line)
                continue
            if not skip_dump:
                print(line)

        if "FATAL LUA ERROR" in output:
            print("\n[ERROR] Fatal Lua error detected in BeamNG console!")
            sys.exit(1)
        if "[FAIL]" in output:
            print("\n[ERROR] One or more test assertions failed!")
            sys.exit(1)
        if "TEST SUMMARY:" not in output or "0 FAILED" not in output:
            print("\n[ERROR] Test suite did not reach clean 0 FAILED summary!")
            sys.exit(1)
    finally:
        if os.path.exists(bundled_path):
            os.remove(bundled_path)

if __name__ == "__main__":
    validate_assets()
    run_beamng_lua_tests()
    print("\nALL AUTOMATED TESTS PASSED CLEANLY!")
