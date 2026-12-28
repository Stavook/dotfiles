#!/usr/bin/env bash
set -euo pipefail

DOTFILES_REPO="https://github.com/Stavook/dotfiles.git"
DOTFILES_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi
if [ -z "$DOTFILES_DIR" ] || [ ! -d "$DOTFILES_DIR/quickshell" ]; then
  target="$HOME/Projects/dotfiles"
  command -v git &>/dev/null || sudo pacman -Syu --needed --noconfirm git
  if [ -d "$target/.git" ]; then
    git -C "$target" pull --ff-only
  else
    git clone "$DOTFILES_REPO" "$target"
  fi
  if [ -t 0 ] || [ ! -r /dev/tty ]; then
    exec "$target/install.sh" "$@"
  fi
  exec "$target/install.sh" "$@" </dev/tty
fi
BACKUPS=()

link() {
  local src="$1"
  local target="$2"

  if [ -L "$target" ] && [ "$(readlink -f "$target")" = "$(readlink -f "$src")" ]; then
    echo "  already linked: $target"
    return
  fi

  mkdir -p "$(dirname "$target")"

  if [ -e "$target" ] || [ -L "$target" ]; then
    local backup="${target}.bak"
    if [ -e "$backup" ] || [ -L "$backup" ]; then
      backup="${target}.bak.$(date +%Y%m%d%H%M%S)"
    fi
    echo "  backing up existing $target -> $backup"
    mv "$target" "$backup"
    BACKUPS+=("$backup")
  fi

  ln -s "$src" "$target"
  echo "  linked: $target -> $src"
}

prebuilt() {
  local file="$1" sum="$2" dir="$3"
  curl -fsSL "$PREBUILT_URL/$file" -o "$dir/$file" && sha256sum -c --quiet <<< "$sum  $dir/$file"
}

LINKS_ONLY=false
[ "${1:-}" = "--links-only" ] && LINKS_ONLY=true

PACMAN_PACKAGES=(
  hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk quickshell
  hypridle hyprpaper grim slurp wl-clipboard brightnessctl
  kitty zsh zsh-autosuggestions zsh-syntax-highlighting fzf fastfetch nautilus nautilus-python greetd
  playerctl wireplumber pipewire pipewire-pulse pipewire-alsa pipewire-jack pipewire-audio rtkit cava
  qt6ct qt5-wayland qt6-wayland
  ttf-jetbrains-mono-nerd papirus-icon-theme libnotify networkmanager dbus
  upower git base-devel
  syncthing keepassxc spotify-launcher
  dav1d libjpeg-turbo libxkbcommon
)
AUR_PACKAGES=(localsend zen-browser-bin zsh-theme-powerlevel10k-git)
PREBUILT_URL=https://github.com/Stavook/dotfiles/releases/download/packages
YARU="yaru-icon-theme-26.04.5.1ubuntu-1-any.pkg.tar.zst 6e3388dd9018be2b6d1556d773bdd4c3162644dad2e8e0011b6692364a589656"
APPS=(
  "kadro-0.1.0-a958ed0-x86_64.tar.zst 6110568619e068fe87d905ab7523dda4a93b977e68e54782b2812590fbfbc2f0"
  "tefteri-0.1.0-763b34a-x86_64.tar.zst 93930e0706bf6ed80f7da5bd674d467ba0792dd12ff1c77d64ce92330372ca4f"
)
WALLPAPER=https://w.wallhaven.cc/full/zy/wallhaven-zywe9w.jpg

echo "Bootstrapping dotfiles from $DOTFILES_DIR"

if ! $LINKS_ONLY; then
  echo "== packages =="
  sudo pacman -Syu --needed --noconfirm "${PACMAN_PACKAGES[@]}"

  aur=""
  for helper in paru yay; do
    command -v "$helper" &>/dev/null && { aur="$helper"; break; }
  done
  if [ -z "$aur" ]; then
    if pacman -Si yay &>/dev/null; then
      sudo pacman -S --needed --noconfirm yay
    else
      echo "  no AUR helper, building yay-bin"
      build="$(mktemp -d)"
      git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$build/yay-bin"
      (cd "$build/yay-bin" && makepkg --noconfirm)
      sudo pacman -U --noconfirm "$build"/yay-bin/yay-bin-[0-9]*.pkg.tar.*
      rm -rf "$build"
    fi
    aur="yay"
  fi
  "$aur" -S --needed --noconfirm "${AUR_PACKAGES[@]}"

  echo "== prebuilt packages =="
  build="$(mktemp -d)"
  if pacman -Q yaru-icon-theme &>/dev/null; then
    echo "  already installed: yaru-icon-theme"
  elif prebuilt $YARU "$build"; then
    sudo pacman -U --noconfirm "$build/${YARU% *}"
  else
    echo "  could not download the yaru icons, building them from the AUR"
    "$aur" -S --needed --noconfirm yaru-icon-theme
  fi
  for entry in "${APPS[@]}"; do
    app="${entry%%-*}"
    if [ -x "$HOME/.local/bin/$app" ]; then
      echo "  already installed: $app"
    elif prebuilt $entry "$build"; then
      tar -xf "$build/${entry% *}" -C "$HOME"
      sed -i "s|@HOME@|$HOME|g" "$HOME/.local/share/applications/$app.desktop"
      echo "  installed: $app"
    else
      echo "  could not download $app, re-run to try again"
    fi
  done
  rm -rf "$build"

  echo "== iris =="
  curl -fsSL https://raw.githubusercontent.com/Stavook/iris/main/install.sh | bash ||
    echo "  could not install or update iris, re-run to try again"

  if ! command -v herdr-app &>/dev/null && [ ! -x "$HOME/.local/bin/herdr-app" ]; then
    echo "== herdr =="
    curl -fsSL https://releases.herdr.dev/app/install.sh | sh
  fi
fi

echo "== app config directories =="
link "$DOTFILES_DIR/quickshell" "$HOME/.config/quickshell"
link "$DOTFILES_DIR/kitty"  "$HOME/.config/kitty"
link "$DOTFILES_DIR/fastfetch" "$HOME/.config/fastfetch"
link "$DOTFILES_DIR/hypr/hyprland.lua"   "$HOME/.config/hypr/hyprland.lua"
link "$DOTFILES_DIR/hypr/hypridle.conf"  "$HOME/.config/hypr/hypridle.conf"
link "$DOTFILES_DIR/hypr/hypridle-desktop.conf" "$HOME/.config/hypr/hypridle-desktop.conf"
link "$DOTFILES_DIR/hypr/toggle-hide.sh" "$HOME/.config/hypr/toggle-hide.sh"
link "$DOTFILES_DIR/nautilus/minimal_bar.py" "$HOME/.local/share/nautilus-python/extensions/minimal_bar.py"
link "$DOTFILES_DIR/nautilus/widget_look.py" "$HOME/.local/share/nautilus-python/extensions/widget_look.py"
link "$DOTFILES_DIR/fontconfig/fonts.conf" "$HOME/.config/fontconfig/fonts.conf"
link "$DOTFILES_DIR/fonts/lucide.ttf" "$HOME/.local/share/fonts/lucide.ttf"

if [ -f "$HOME/.config/iris/theme/icon-theme-name" ]; then
  set_icons=false
else
  set_icons=true
fi

if command -v gsettings &>/dev/null; then
  gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita'
  $set_icons && gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'
  gsettings set org.gnome.desktop.interface cursor-theme 'Adwaita'
  gsettings set org.gnome.desktop.interface font-name 'JetBrainsMono Nerd Font 10'
  gsettings set org.gnome.desktop.interface monospace-font-name 'JetBrainsMono Nerd Font 10'
  gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
  echo "  set gsettings theme/icons/fonts"
fi

if command -v xdg-mime &>/dev/null && [ -f /usr/share/applications/org.gnome.Nautilus.desktop ]; then
  xdg-mime default org.gnome.Nautilus.desktop inode/directory
  echo "  set nautilus as the default for folders"
fi

if command -v xdg-mime &>/dev/null && [ -f "$HOME/.local/share/applications/kadro.desktop" ]; then
  xdg-mime default kadro.desktop image/jpeg image/png image/webp image/gif image/bmp image/tiff image/avif
  echo "  set kadro as the default for pictures"
fi

if command -v gsettings &>/dev/null && gsettings list-schemas | grep -x org.gnome.nautilus.preferences >/dev/null; then
  gsettings set org.gnome.nautilus.preferences default-folder-viewer 'list-view'
  echo "  set nautilus to list view"
fi

bookmarks="$HOME/.config/gtk-3.0/bookmarks"
for drive in /mnt/*/; do
  drive="${drive%/}"
  if mountpoint -q "$drive" && ! grep -qs "^file://$drive\( \|$\)" "$bookmarks"; then
    name="$(basename "$drive")"
    mkdir -p "$(dirname "$bookmarks")"
    echo "file://$drive ${name^}" >> "$bookmarks"
    echo "  added $drive to the nautilus sidebar"
  fi
done

echo "== qt6ct =="
if [ -e "$HOME/.config/qt6ct/qt6ct.conf" ]; then
  echo "  already exists: $HOME/.config/qt6ct/qt6ct.conf"
else
  mkdir -p "$HOME/.config/qt6ct"
  sed "s/@ICON@/Papirus-Dark/; s|@HOME@|$HOME|" "$DOTFILES_DIR/qt6ct/qt6ct.conf" > "$HOME/.config/qt6ct/qt6ct.conf"
  echo "  created: $HOME/.config/qt6ct/qt6ct.conf"
fi

echo "== iris (colors for quickshell/kitty/hyprland/herdr/nautilus/zen/vesktop) =="
link "$DOTFILES_DIR/iris" "$HOME/.config/iris/templates"

if command -v systemctl &>/dev/null; then
  for unit in waybar.service mako.service hyprpolkitagent.service; do
    systemctl --user disable --now "$unit" 2>/dev/null || true
  done
fi

if ! command -v iris &>/dev/null; then
  echo "  iris not installed -- colors won't be generated until it is"
fi

echo "== keepassxc =="
link "$DOTFILES_DIR/keepassxc/org.keepassxc.keepassxc_browser.json" "$HOME/.mozilla/native-messaging-hosts/org.keepassxc.keepassxc_browser.json"
if pgrep -x keepassxc >/dev/null; then
  echo "  keepassxc is running, quit it and re-run to apply its defaults"
else
  python3 "$DOTFILES_DIR/keepassxc/settings.py" "$HOME/.config/keepassxc/keepassxc.ini"
fi

echo "== localsend =="
"$DOTFILES_DIR/localsend/setup.sh"

echo "== herdr =="
link "$DOTFILES_DIR/herdr/settings.json" "$HOME/.config/herdr-app/settings.json"
link "$DOTFILES_DIR/herdr/mods/keybinds" "$HOME/.config/herdr-app/mods/keybinds"

echo "== zsh =="
link "$DOTFILES_DIR/zsh/.zshrc"    "$HOME/.zshrc"
link "$DOTFILES_DIR/zsh/.p10k.zsh" "$HOME/.p10k.zsh"
omz="$HOME/.oh-my-zsh"
if ! $LINKS_ONLY && [ ! -d "$omz" ]; then
  git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$omz"
fi
if [ -d "$omz" ]; then
  for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
    [ -e "$omz/custom/plugins/$plugin" ] || link "/usr/share/zsh/plugins/$plugin" "$omz/custom/plugins/$plugin"
  done
  link /usr/share/zsh-theme-powerlevel10k/powerlevel10k.zsh-theme "$omz/custom/themes/powerlevel10k/powerlevel10k.zsh-theme"
fi
if ! $LINKS_ONLY && [[ "$(getent passwd "$USER" | cut -d: -f7)" != */zsh ]]; then
  sudo chsh -s /usr/bin/zsh "$USER"
  echo "  zsh is the login shell from the next login"
fi

echo "== zen browser =="
zen_profiles_ini="$HOME/.config/zen/profiles.ini"

if [ ! -f "$zen_profiles_ini" ]; then
  echo "  Zen has never been run (no profiles.ini found)."
  echo "  Launch Zen once to create a default profile, then re-run this script."
else
  install_default_path=$(awk '
    /^\[Install/ { f=1; next }
    /^\[/        { f=0 }
    f && /^Default=/ { sub(/^Default=/, ""); print; exit }
  ' "$zen_profiles_ini")

  if [ -z "$install_default_path" ]; then
    echo "  Could not find an [Install...] Default= entry in profiles.ini."
    echo "  Skipping zen chrome symlink -- check ~/.config/zen/profiles.ini manually."
  else
    zen_profile_dir="$HOME/.config/zen/$install_default_path"
    if [ ! -d "$zen_profile_dir" ]; then
      echo "  Default profile dir does not exist yet: $zen_profile_dir"
      echo "  Launch Zen once, then re-run this script."
    else
      link "$DOTFILES_DIR/zen/chrome" "$zen_profile_dir/chrome"
    fi
  fi
fi

iris_bin="$(command -v iris || echo "$HOME/.local/bin/iris")"
if [ -x "$iris_bin" ] && [ ! -f "$HOME/.config/iris/apps.json" ]; then
  echo "== iris apps =="
  for app in kitty gtk3 gtk4 herdr hyprland-lua icon-theme localsend qt6ct zen vencord; do
    "$iris_bin" enable "$app" || true
  done
fi

if ! $LINKS_ONLY && [ -x "$iris_bin" ] && [ ! -f "$HOME/.config/iris/theme/colors.toml" ]; then
  echo "== default wallpaper =="
  "$iris_bin" apply --save --no-wallpaper "$WALLPAPER" || echo "  no theme applied, open Iris and pick a wallpaper"
fi

if ! $LINKS_ONLY; then
  echo "== system settings =="
  "$DOTFILES_DIR/system/apply.sh"

  echo "== login screen =="
  "$DOTFILES_DIR/greeter/setup.sh"
fi

echo ""
if [ "${#BACKUPS[@]}" -gt 0 ]; then
  echo "Backed up ${#BACKUPS[@]} pre-existing file(s)/dir(s):"
  for b in "${BACKUPS[@]}"; do
    echo "  - $b"
  done
else
  echo "No backups were needed."
fi
echo "Done. Next: enable iris.theme.css in Vesktop, then log out and back in."
