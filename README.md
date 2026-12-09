<h1 align="center">dotfiles</h1>

<p align="center">
  Arch Linux + Hyprland (Wayland), themed from one place with
  Aether.
</p>

<p align="center">
  <img src="docs/screenshots/desktop.png" alt="Desktop screenshot" width="100%">
</p>

## Highlights

- **One source of colors.** Pick a theme in Aether and the bar, launcher,
  notifications, terminal, window borders, lock screen, editor, file manager,
  GTK and Qt apps, browser, Discord, wallpaper and login screen all follow.
  Nothing hardcodes a color.
- **A Quickshell desktop shell.** One QML config (`quickshell/`) draws the
  bar, notifications, app launcher, lock screen and polkit prompts, with
  animations throughout and Lucide icons.
- **Bar with a utilities drawer.** Floating rounded groups; always-visible
  status (battery, audio, mic, power) on the right; click the chevron to slide
  out tray, keyboard layout, network, brightness, notifications and weather.
  Each item opens a dropdown: calendar, Spotify card with cover and controls,
  Wi-Fi list, audio outputs with a volume slider, TLP profiles, power menu.
- **Notification center.** Starts in do-not-disturb, collects everything, and
  keeps the history across reboots. Right-click the bell toggles
  do-not-disturb.
- **Two machines, one repo.** The desktop and the laptop share everything;
  per-machine values sit behind a hostname check in `hypr/hyprland.lua`.
- **Themed login screen.** The SDDM theme takes its colors and a pre-blurred
  wallpaper from the current Aether theme.

## Structure

| Path | What it is |
|---|---|
| `aether/` | Templates and hooks that let Aether color Quickshell, kitty, Hyprland borders, Herdr, Dolphin, GTK apps (including file pickers), Zen and Vesktop |
| `hypr/` | Hyprland (`hyprland.lua`, `hypridle.conf`) |
| `quickshell/` | The shell: `bar/`, `notifications/`, `launcher/`, `lock/`, `polkit/`, shared `widgets/` and `services/` |
| `kitty/` | Terminal |
| `zsh/` | `.zshrc`, `.p10k.zsh` |
| `fastfetch/` | System info config and ASCII logo |
| `zen/chrome/` | Zen browser `userChrome` / `userContent` |
| `qt6ct/` | Template for the Qt style (Fusion) and font; Aether's hook fills in the icon theme and palette |
| `fonts/` | Lucide icon font used by the shell's icons |
| `fontconfig/` | Default font substitution (JetBrainsMono Nerd Font) |
| `sddm/` | Login screen theme |
| `tlp/` | TLP power settings for the laptop |
| `system/` | Boot, swap, OOM, snapshot and service settings, applied with `system/apply.sh` (per-host values in `system/hosts/`) |

## How theming works

Aether is the only source of colors, the wallpaper and the icon variant. Pick or
generate a theme in the Aether app and everything below follows: Quickshell,
kitty, Hyprland borders, Herdr, Dolphin and Qt apps, GTK apps and
file pickers, Zen, Vesktop, the wallpaper (hyprpaper) and the SDDM login screen.
Each app has a template in `aether/custom/` and, where needed, a hook that
reloads it. Your saved themes live in `~/.config/aether/` (not in this repo);
copy `~/.config/aether/blueprints/` to bring them to another machine.

## Setup

On a new machine, in this order:

1. **Older setup?** If the machine had the Kvantum/Breeze-based setup, clean it
   up first (see [Moving from an older setup](#moving-from-an-older-setup)).
2. **Clone:** `git clone <this-repo> ~/Projects/dotfiles`
3. **Install packages:** the [Prerequisites](#prerequisites) below.
4. **Link configs:** `~/Projects/dotfiles/install.sh`. It symlinks every config into
   place, is safe to re-run, and backs up any pre-existing real config
   instead of overwriting it.
5. **System settings** (needs sudo): `~/Projects/dotfiles/system/apply.sh`. Boot
   (GRUB timeout and kernel options), earlyoom, swapfile, snapper limits, TLP
   and services that slow boot. Per-machine values are in
   `system/hosts/<hostname>.conf`; run it with `--check` first to see what it
   would change. Safe to re-run.
6. **Login screen** (needs sudo once): `~/Projects/dotfiles/sddm/setup.sh`. It installs the
   theme into a directory you own, so every Aether apply updates the login
   screen's colors and background.
7. **Aether:** copy your saved themes to `~/.config/aether/blueprints/` if you
   have them, open Aether, enable the `kitty` and `vencord` apps
   and disable the built-in `hyprland`, `hyprlock`, `mako`, `waybar` and `wofi` apps (`aether/custom/` replaces
   them), then apply a theme. `install.sh` never picks one, so it can't
   overwrite yours.
8. **Vesktop:** Settings → Themes → enable `aether.theme.css` (Discord needs
   internet to load the theme's base stylesheet).
9. **Log out and back in.** The Qt and GTK environment variables are read at
   session start.

## Prerequisites

```
sudo pacman -S hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk quickshell \
  hypridle hyprpaper grim slurp wl-clipboard brightnessctl \
  kitty zsh fastfetch dolphin \
  playerctl wireplumber pipewire pipewire-pulse pipewire-alsa pipewire-jack pipewire-audio \
  qt6ct qt5-wayland qt6-wayland \
  ttf-jetbrains-mono-nerd papirus-icon-theme python-pillow libnotify networkmanager dbus
```

AUR (via `yay`/`paru`):

```
yay -S zen-browser-bin zsh-theme-powerlevel10k-git aether yaru-icon-theme
```

## Moving from an older setup

If the machine had the earlier Kvantum/Breeze-based setup, remove what would
fight this one, then run `install.sh` (it backs up anything it would overwrite
as `.bak`):

```
sudo pacman -Rns kvantum kvantum-qt5 mpvpaper nwg-look
```

If it had the earlier waybar setup, Quickshell replaces these:

```
sudo pacman -Rns waybar wofi mako hyprlock hyprpolkitagent
```

Also remove `plasma-integration`, `kde-gtk-config` and `breeze-gtk` if present,
and delete the leftovers:

- `~/.config/Kvantum/`
- `~/.config/qt6ct/colors/Dwarven.conf` and `~/.config/qt6ct/style-colors.conf`
- `~/.local/share/color-schemes/Dwarven.colors`
- Old Breeze files in `~/.config/gtk-3.0/` and `~/.config/gtk-4.0/`
  (`colors.css`, `window_decorations.css`, `assets/`, `settings.ini`)
- Broken symlinks left by the pull: `~/.config/gtk-3.0/gtk.css`,
  `~/.config/qt6ct/qt6ct.conf`

Keep `qt6ct`, `papirus-icon-theme`, `adwaita-icon-theme` and `breeze-icons`
(a Dolphin dependency).

Notes:
- GTK apps use Adwaita's dark variant (`GTK_THEME` in `hypr/hyprland.lua`, also
  handed to the GTK portal at startup so file pickers come up dark); the
  colors come from `aether/custom/gtk3` and `gtk4`.
- Qt apps get their icon theme and palette from the Aether hooks, so
  `qt6ct/qt6ct.conf` is a template and isn't linked by `install.sh`.
