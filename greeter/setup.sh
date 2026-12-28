#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
data=/var/lib/iris-greeter

if ! Hyprland --verify-config --config "$ROOT/greeter/hyprland.lua" | grep -x "config ok" >/dev/null; then
    echo "Hyprland rejects greeter/hyprland.lua, login screen left as it was." >&2
    exit 1
fi

put() {
    if cmp -s "$1" "$2"; then
        echo "  up to date: $2"
    else
        sudo install -Dm644 "$1" "$2"
        echo "  installed: $2"
    fi
}

put "$ROOT/greeter/config.toml" /etc/greetd/config.toml
put "$ROOT/greeter/hyprland.lua" /etc/greetd/hyprland.lua
cd "$ROOT/quickshell"
for file in greeter.qml services/Theme.qml widgets/{Label,LoginFace,LoginActions,ShadowText}.qml; do
    put "$ROOT/quickshell/$file" "/etc/greetd/greeter/$file"
done

[ "$(stat -c %U "$data" 2>/dev/null)" = "$USER" ] || sudo install -d -m755 -o "$USER" "$data"
[ -d /var/cache/iris-greeter ] || sudo install -d -m755 -o greeter -g greeter /var/cache/iris-greeter
"$ROOT/iris/greeter/post-apply.sh"

if ! systemctl is-enabled greetd &>/dev/null; then
    old="$(readlink /etc/systemd/system/display-manager.service || true)"
    [ -z "$old" ] || sudo systemctl disable "$(basename "$old")"
    sudo systemctl enable greetd
    echo "greetd is the login screen from the next boot."
fi
