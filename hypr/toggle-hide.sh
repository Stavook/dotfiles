#!/usr/bin/env bash
workspace=$(hyprctl activewindow -j | python3 -c "import json,sys; print(json.load(sys.stdin)['workspace']['name'])")

if [ "$workspace" = "special:magic" ]; then
    active=$(hyprctl monitors -j | python3 -c "import json,sys; print(json.load(sys.stdin)[0]['activeWorkspace']['id'])")
    hyprctl dispatch "hl.dsp.window.move({ workspace = $active })"
else
    hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:magic" })'
fi
