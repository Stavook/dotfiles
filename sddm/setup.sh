#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dir=/usr/share/sddm/themes/aether

sudo mkdir -p "$dir"
sudo chown "$USER": "$dir"
cp -r "$DOTFILES_DIR/sddm/aether/." "$dir/"

sudo mkdir -p /etc/sddm.conf.d
printf '[Theme]\nCurrent=aether\n' | sudo tee /etc/sddm.conf.d/theme.conf >/dev/null

sudo rm -rf /usr/share/sddm/themes/dwarven

"$DOTFILES_DIR/aether/custom/sddm/post-apply.sh"
echo "SDDM theme installed. Test with: sddm-greeter-qt6 --test-mode --theme $dir"
