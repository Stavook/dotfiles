#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
data=/var/lib/iris-greeter

if [ "${1:-}" = "--disable" ]; then
    sudo systemctl disable greetd
    sudo systemctl enable sddm
    echo "SDDM is the login screen again from the next boot."
    exit 0
fi

put() {
    if cmp -s "$1" "$2"; then
        echo "  up to date: $2"
    else
        sudo install -Dm644 "$1" "$2"
        echo "  installed: $2"
    fi
}

pacman -Q greetd &>/dev/null || sudo pacman -S --needed --noconfirm greetd

put "$ROOT/greeter/config.toml" /etc/greetd/config.toml
put "$ROOT/greeter/hyprland.lua" /etc/greetd/hyprland.lua
cd "$ROOT/quickshell"
for file in greeter.qml services/Theme.qml widgets/{Label,LoginFace,LoginActions,ShadowText}.qml; do
    put "$ROOT/quickshell/$file" "/etc/greetd/greeter/$file"
done

[ "$(stat -c %U "$data" 2>/dev/null)" = "$USER" ] || sudo install -d -m755 -o "$USER" "$data"
[ -d /var/cache/iris-greeter ] || sudo install -d -m755 -o greeter -g greeter /var/cache/iris-greeter
"$ROOT/iris/greeter/post-apply.sh"

if [ "${1:-}" = "--enable" ]; then
    if ! Hyprland --verify-config --config /etc/greetd/hyprland.lua | grep -x "config ok" >/dev/null; then
        echo "Hyprland rejects /etc/greetd/hyprland.lua, not switching." >&2
        exit 1
    fi
    sudo systemctl disable sddm
    sudo systemctl enable greetd
    echo "greetd is the login screen from the next boot. Undo with: $ROOT/greeter/setup.sh --disable"
elif ! systemctl is-enabled greetd &>/dev/null; then
    echo "Installed but not in use. Switch to it with: $ROOT/greeter/setup.sh --enable"
fi
