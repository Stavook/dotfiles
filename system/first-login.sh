#!/usr/bin/env bash
set -uo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

nm-online -qt 30 || nmtui connect

sudo -v || exit 1
while sleep 60; do sudo -nv || break; done 2>/dev/null &
keepalive=$!
trap 'kill "$keepalive" 2>/dev/null' EXIT

if "$DOTFILES_DIR/install.sh"; then
    cp /etc/skel/.bash_profile "$HOME/.bash_profile"
    echo "Everything is installed, restarting."
    sleep 3
    sudo systemctl reboot
else
    echo
    echo "install.sh stopped on an error. Log out and back in to run it again."
fi
