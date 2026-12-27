#!/usr/bin/env python3
"""Install SoloKit in the Steam/Proton copy of Ready or Not."""
import hashlib
import io
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parent
STEAM = Path.home() / ".local/share/Steam"
APPS = STEAM / "steamapps"
GAME = APPS / "common/Ready Or Not"
BIN = GAME / "ReadyOrNot/Binaries/Win64"
PREFIX = APPS / "compatdata/1144200"
PROTON = APPS / "common/Proton - Experimental/proton"
EXE = "ReadyOrNotSteam-Win64-Shipping.exe"
KEY = rf"HKCU\Software\Wine\AppDefaults\{EXE}\DllOverrides"
LOADER = BIN / "ue4ss"
DLL = BIN / "dwmapi.dll"
OFF = BIN / "dwmapi.dll.SoloKit-off"
MARK = LOADER / "SoloKit.install"
TAG = "SoloKit UE4SS 4.0.0"
URL = "https://github.com/UE4SS-RE/RE-UE4SS/releases/download/v4.0.0/UE4SS_v4.0.0.zip"
SHA = "251ad0d1381a241750e036f5918cbf2b5d7ec58ebc608cb2dd09d459d0c81e45"
FILES = ("dwmapi.dll", "ue4ss/UE4SS.dll", "ue4ss/UE4SS-settings.ini", "ue4ss/LICENSE",
         "ue4ss/UE4SS_SDK_Backends/UE4SS.json", "ue4ss/Mods/shared/UEHelpers/UEHelpers.lua")


def check(condition, message):
    if not condition:
        raise SystemExit(message)


def override():
    # Proton can discard stdout from reg.exe. Read back the app-specific entry.
    section = "[" + KEY.split("\\", 1)[1].replace("\\", "\\\\").lower() + "]"
    inside = False
    for line in (PREFIX / "pfx/user.reg").read_text(errors="replace").lower().splitlines():
        if line.startswith("["):
            inside = line.startswith(section)
        elif inside and line.startswith('"dwmapi"='):
            return line.partition("=")[2].strip('"')
    return None


def reg(action):
    env = dict(os.environ, STEAM_COMPAT_DATA_PATH=str(PREFIX), WINEDEBUG="-all",
               STEAM_COMPAT_CLIENT_INSTALL_PATH=str(STEAM), SteamAppId="1144200")
    cmd = [PROTON, "run", "reg.exe", action, KEY, "/v", "dwmapi"]
    if action == "add":
        cmd += ["/d", "native,builtin", "/f"]
    if action == "delete":
        cmd += ["/f"]
    subprocess.run(cmd, env=env, cwd=BIN, check=True)
    expected = "native,builtin" if action=="add" else None
    for _ in range(60):
        if override() == expected:
            return
        time.sleep(.1)
    raise SystemExit("Could not verify the Proton settings.")


def prepare(stage):
    cache = ROOT / ".cache/UE4SS_v4.0.0.zip"
    data = cache.read_bytes() if cache.exists() else urllib.request.urlopen(URL, timeout=45).read()
    check(hashlib.sha256(data).hexdigest() == SHA, "UE4SS checksum mismatch.")
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        for name in FILES:
            dst = stage / name
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.write_bytes(z.read(name))
    mods = stage / "ue4ss/Mods"
    (mods / "mods.txt").write_text("SoloKit : 1\n")
    shutil.copytree(ROOT / "SoloKit/Scripts", mods / "SoloKit/Scripts")
    (stage / "ue4ss/SoloKit.install").write_text(TAG)


def install():
    check(not any(p.name.lower() in {"ue4ss", "ue4ss.dll", "dwmapi.dll", OFF.name.lower()}
                  for p in BIN.iterdir()), "Win64 already contains a mod loader. No files were changed.")
    with tempfile.TemporaryDirectory(dir=BIN) as d:
        stage = Path(d)
        prepare(stage)
        check(override() is None, "An existing dwmapi override was left unchanged.")
        (stage / "ue4ss").rename(LOADER)
        try:
            reg("add")
            (stage / DLL.name).rename(DLL)
        except BaseException:
            LOADER.rename(stage / "ue4ss")
            if override() == "native,builtin":
                reg("delete")
            raise
    print("SoloKit installed in", LOADER / "Mods/SoloKit")


def manage(action):
    check(MARK.is_file() and MARK.read_text() == TAG, "Could not find a SoloKit installation.")
    check(DLL.is_file() != OFF.is_file(), "Expected exactly one enabled or disabled copy of dwmapi.dll.")
    proxy = DLL if DLL.exists() else OFF
    if action == "status":
        check(override() == "native,builtin", "The Proton override differs from the expected setting.")
        print("SoloKit enabled" if proxy == DLL else "SoloKit disabled")
        for f in (ROOT / "SoloKit/Scripts").glob("*.lua"):
            check(f.read_bytes() == (LOADER / "Mods/SoloKit/Scripts" / f.name).read_bytes(),
                  f"The installed copy of {f.name} differs from the project file.")
        return
    mods = LOADER / "Mods"
    check({p.name for p in mods.iterdir()} <= {"mods.txt","shared","SoloKit"}
          and (mods / "mods.txt").read_text().strip() == "SoloKit : 1",
          "The Mods folder has changed. The mod loader was left in place.")
    if action == "remove":
        # Keep all installed files, including modified scripts, outside the game.
        backup = Path(tempfile.mkdtemp(prefix="SoloKit-", dir=ROOT))
        if override() == "native,builtin":
            reg("delete")
        shutil.move(proxy, backup / proxy.name)
        shutil.move(LOADER, backup / LOADER.name)
        print("SoloKit removed. Backup saved in",backup)
    else:
        proxy.rename(DLL if action == "enable" else OFF)
        print("SoloKit enabled" if action == "enable" else "SoloKit disabled")


if __name__ == "__main__":
    check(len(sys.argv)==2 and sys.argv[1] in ("install","status","enable","disable","remove"),
          "Run ./manage.py install | status | enable | disable | remove")
    check((BIN / EXE).is_file() and (PREFIX / "pfx/user.reg").is_file() and PROTON.is_file(),
          "Could not find Ready or Not or Proton Experimental.")
    action = sys.argv[1]
    if action != "status":
        for path in Path("/proc").glob("[0-9]*/cwd"):
            try:
                if os.path.samefile(path, BIN) and EXE.encode() in (path.parent / "cmdline").read_bytes():
                    raise SystemExit("Close Ready or Not before changing the mod.")
            except OSError:
                pass
    install() if action == "install" else manage(action)
