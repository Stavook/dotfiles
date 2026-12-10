#!/usr/bin/env bash
if [ -z "$AETHER_HOOK_DEFERRED" ]; then
    AETHER_HOOK_DEFERRED=1 setsid "$0" >/dev/null 2>&1 </dev/null &
    exit 0
fi
sleep 1

command -v localsend >/dev/null || exit 0
prefs="$HOME/.local/share/org.localsend.localsend_app/shared_preferences.json"
accent="$(tr -d '#[:space:]' < "$HOME/.cache/aether-localsend-accent" 2>/dev/null)"
[[ "$accent" =~ ^[0-9a-fA-F]{6}$ ]] || accent=""

stop() {
    pkill -x localsend
    for _ in $(seq 50); do pgrep -x localsend >/dev/null || break; sleep 0.1; done
}

running=false
pgrep -x localsend >/dev/null && running=true

if [ ! -f "$prefs" ]; then
    [ -n "$WAYLAND_DISPLAY" ] || exit 0
    setsid localsend --hidden >/dev/null 2>&1 </dev/null &
    for _ in $(seq 150); do [ -f "$prefs" ] && break; sleep 0.1; done
    sleep 2
    stop
    running=true
    [ -f "$prefs" ] || exit 0
fi

want() {
    python3 - "$prefs" "$accent" "$1" <<'PY'
import json, sys
path, accent, mode = sys.argv[1:]
with open(path) as f:
    data = json.load(f)
target = {
    "flutter.ls_theme": "dark",
    "flutter.ls_quick_save": "off",
    "flutter.ls_minimize_to_tray": True,
    "flutter.ls_https": True,
}
if accent:
    target["flutter.ls_color"] = "custom"
    target["flutter.ls_custom_color"] = accent.lower()
if mode == "check":
    sys.exit(0 if all(data.get(k) == v for k, v in target.items()) else 1)
data.update(target)
with open(path, "w") as f:
    json.dump(data, f)
PY
}

if ! want check; then
    $running && stop
    want write
fi
if $running && ! pgrep -x localsend >/dev/null; then
    setsid localsend --hidden >/dev/null 2>&1 </dev/null &
fi
exit 0
