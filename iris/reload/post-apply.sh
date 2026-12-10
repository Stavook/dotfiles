#!/usr/bin/env bash
wallpaper="${IRIS_WALLPAPER:-$(ls -t "${IRIS_THEME_DIR:-$HOME/.config/iris/theme}/backgrounds/"* 2>/dev/null | head -1)}"
if [ -n "$wallpaper" ]; then
    cat > "$HOME/.config/hypr/hyprpaper.conf" <<EOF
splash = false

wallpaper {
    monitor =
    path = $wallpaper
    fit_mode = cover
}
EOF
fi

pkill -SIGUSR1 kitty
exit 0
