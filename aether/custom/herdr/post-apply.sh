#!/usr/bin/env bash
# Point herdr at the generated theme. The main layout sets no theme of its
# own, so settings.json's is used. Rewriting the file also makes a running
# herdr reload its look.
settings="$HOME/.config/herdr-app/settings.json"
[ -f "$settings" ] || exit 0
python3 - "$settings" <<'PY'
import json, sys
path = sys.argv[1]
with open(path) as f:
    data = json.load(f)
data["theme"] = "aether"
with open(path, "w") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
PY
exit 0
