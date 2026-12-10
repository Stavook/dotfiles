import configparser
import sys
from pathlib import Path

WANT = {
    "Browser": {"Enabled": "true"},
    "GUI": {
        "ApplicationTheme": "classic",
        "ShowTrayIcon": "true",
        "MinimizeToTray": "true",
        "MinimizeOnClose": "true",
        "CheckForUpdates": "false",
    },
    "Security": {
        "LockDatabaseIdle": "true",
        "LockDatabaseIdleSeconds": "600",
        "LockDatabaseScreenLock": "true",
        "ClearClipboard": "true",
        "ClearClipboardTimeout": "10",
    },
}

path = Path(sys.argv[1])
ini = configparser.RawConfigParser(strict=False)
ini.optionxform = str
if path.exists():
    ini.read(path)
changed = False
for section, values in WANT.items():
    if not ini.has_section(section):
        ini.add_section(section)
    for key, value in values.items():
        if not ini.has_option(section, key):
            ini.set(section, key, value)
            changed = True
if changed:
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "w") as f:
        ini.write(f, space_around_delimiters=False)
    print("  set keepassxc defaults")
