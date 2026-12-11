#!/usr/bin/env bash
settings="$HOME/.config/herdr-app/settings.json"
[ -f "$settings" ] || exit 0
python3 - "$settings" <<'PY'
import json, sys
path = sys.argv[1]
with open(path) as f:
    data = json.load(f)
if data.get("theme") == "iris":
    sys.exit(0)
data["theme"] = "iris"
with open(path, "w") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
PY
exit 0
