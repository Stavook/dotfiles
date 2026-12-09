#!/usr/bin/env python3
"""Shared folder between my devices, through Syncthing's REST API.

~/Share is one Syncthing folder (id "share"). Each paired device can be
switched on or off for it from the bar's share menu. Every command prints JSON.

  share.py status              folder, devices (online, shared, % synced), files
  share.py setup               create ~/Share and the folder if missing
  share.py toggle <device-id>  share the folder with a device, or stop
  share.py pair <device-id> [name]   add a device (it must add this one too)
  share.py add <file>...       copy files into ~/Share
"""
import json
import os
import re
import shutil
import sys
import urllib.request
from pathlib import Path

FOLDER_ID = "share"
SHARE = Path.home() / "Share"
CONFIG = Path.home() / ".local/state/syncthing/config.xml"


def api():
    cfg = CONFIG.read_text()
    key = re.search(r"<apikey>([^<]+)</apikey>", cfg).group(1)
    addr = re.search(r"<gui[^>]*>\s*<address>([^<]+)</address>", cfg).group(1)
    return f"http://{addr}", key


def call(method, path, body=None):
    base, key = api()
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(base + path, data=data, method=method,
                                 headers={"X-API-Key": key, "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=5) as r:
        raw = r.read()
        return json.loads(raw) if raw else None


def folder():
    for f in call("GET", "/rest/config/folders"):
        if f["id"] == FOLDER_ID:
            return f
    return None


def my_id():
    return call("GET", "/rest/system/status")["myID"]


def status():
    me = my_id()
    f = folder()
    shared = {d["deviceID"] for d in f["devices"]} if f else set()
    conns = call("GET", "/rest/system/connections")["connections"]
    devices = []
    for d in call("GET", "/rest/config/devices"):
        if d["deviceID"] == me:
            continue
        dev = {"id": d["deviceID"], "name": d["name"] or d["deviceID"][:7],
               "online": conns.get(d["deviceID"], {}).get("connected", False),
               "shared": d["deviceID"] in shared, "completion": None}
        if f and dev["shared"]:
            try:
                comp = call("GET", f"/rest/db/completion?folder={FOLDER_ID}&device={d['deviceID']}")
                dev["completion"] = round(comp["completion"])
            except Exception:
                pass
        devices.append(dev)

    state = None
    if f:
        try:
            state = call("GET", f"/rest/db/status?folder={FOLDER_ID}")["state"]
        except Exception:
            state = "unknown"

    files = []
    if SHARE.is_dir():
        for p in SHARE.iterdir():
            if p.name.startswith(".st") or p.name.startswith(".stfolder"):
                continue
            st = p.stat()
            files.append({"name": p.name, "path": str(p), "dir": p.is_dir(),
                          "size": st.st_size, "mtime": int(st.st_mtime)})
        files.sort(key=lambda x: -x["mtime"])

    return {"myId": me, "ready": f is not None, "path": str(SHARE), "state": state,
            "devices": devices, "files": files[:12], "count": len(files)}


def setup():
    SHARE.mkdir(exist_ok=True)
    if folder() is None:
        call("POST", "/rest/config/folders", {
            "id": FOLDER_ID, "label": "Share", "path": str(SHARE), "type": "sendreceive",
            "devices": [{"deviceID": my_id()}], "fsWatcherEnabled": True, "rescanIntervalS": 3600,
        })
    return {"ok": True}


def toggle(device):
    f = folder() or (setup() and folder())
    ids = [d["deviceID"] for d in f["devices"]]
    if device in ids:
        f["devices"] = [d for d in f["devices"] if d["deviceID"] != device]
    else:
        f["devices"].append({"deviceID": device})
    call("PUT", f"/rest/config/folders/{FOLDER_ID}", f)
    return {"ok": True}


def pair(device, name=""):
    device = device.strip().upper()
    if not re.fullmatch(r"[A-Z0-9]{7}(-[A-Z0-9]{7}){7}", device):
        return {"ok": False, "error": "not a device ID (8 groups of 7, e.g. ABCDEFG-...)"}
    call("POST", "/rest/config/devices", {"deviceID": device, "name": name,
                                           "addresses": ["dynamic"], "autoAcceptFolders": True})
    return {"ok": True}


def add(paths):
    SHARE.mkdir(exist_ok=True)
    copied = 0
    for p in paths:
        src = Path(p.removeprefix("file://"))
        if not src.exists():
            continue
        dest = SHARE / src.name
        if src.is_dir():
            shutil.copytree(src, dest, dirs_exist_ok=True)
        else:
            shutil.copy2(src, dest)
        copied += 1
    return {"ok": True, "copied": copied}


def main():
    cmd, args = (sys.argv[1], sys.argv[2:]) if len(sys.argv) > 1 else ("status", [])
    try:
        if cmd == "status":
            out = status()
        elif cmd == "setup":
            out = setup()
        elif cmd == "toggle":
            out = toggle(args[0])
        elif cmd == "pair":
            out = pair(args[0], " ".join(args[1:]))
        elif cmd == "add":
            out = add(args)
        else:
            out = {"ok": False, "error": f"unknown command {cmd}"}
    except Exception as e:  # Syncthing down, no config yet, ...
        out = {"ok": False, "error": str(e)}
    print(json.dumps(out))


if __name__ == "__main__":
    main()
