#!/usr/bin/env bash
dir="${GREETER_DATA:-/var/lib/iris-greeter}"
[ -w "$dir" ] || exit 0

theme="${IRIS_THEME_DIR:-$HOME/.config/iris/theme}"
wallpaper="${IRIS_WALLPAPER:-$(ls -t "$theme/backgrounds/"* 2>/dev/null | head -1)}"

install -m644 "$theme/quickshell-colors.json" "$dir/colors.json"
[ -z "$wallpaper" ] || install -m644 "$wallpaper" "$dir/wallpaper"
exit 0
