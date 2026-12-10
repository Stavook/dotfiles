#!/usr/bin/env bash
if [ -z "$AETHER_HOOK_DEFERRED" ]; then
    AETHER_HOOK_DEFERRED=1 setsid "$0" >/dev/null 2>&1 </dev/null &
    exit 0
fi
sleep 3

wallpaper=$(ls -t "$HOME/.config/aether/theme/backgrounds/"* 2>/dev/null | head -1)
if [ -n "$wallpaper" ]; then
    cat > "$HOME/.config/hypr/hyprpaper.conf" <<EOF
splash = false

wallpaper {
    monitor =
    path = $wallpaper
    fit_mode = cover
}
EOF
    pkill -x hyprpaper
    sleep 0.3
    setsid hyprpaper >/dev/null 2>&1 &
fi

pkill -SIGUSR1 kitty
exit 0
