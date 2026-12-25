#!/usr/bin/env bash
dir="${GREETER_DATA:-/var/lib/iris-greeter}"
[ -w "$dir" ] || exit 0

theme="${IRIS_THEME_DIR:-$HOME/.config/iris/theme}"
wallpaper="${IRIS_WALLPAPER:-$(ls -t "$theme/backgrounds/"* 2>/dev/null | head -1)}"

install -m644 "$theme/quickshell-colors.json" "$dir/colors.json"
[ -z "$wallpaper" ] || install -m644 "$wallpaper" "$dir/wallpaper"

monitors="$(hyprctl monitors -j 2>/dev/null | python3 -c '
import json, sys
for m in json.load(sys.stdin):
    print(m["name"], "{width}x{height}@{refreshRate:.2f}".format(**m), "{:g}".format(m["scale"]))' 2>/dev/null)"
[ -z "$monitors" ] || printf '%s\n' "$monitors" > "$dir/monitors"
exit 0
