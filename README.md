<h1 align="center">dotfiles</h1>

<p align="center">
  Arch Linux + Hyprland (Wayland), themed from one place with
  iris.
</p>

## Highlights

- **One source of colors.** Pick a wallpaper in iris and the bar, launcher,
  notifications, terminal, window borders, lock screen, editor, file manager,
  GTK and Qt apps, browser, Discord, wallpaper and login screen all follow.
  Nothing hardcodes a color.
- **A Quickshell desktop shell, blocky retro style.** One QML config
  (`quickshell/`) draws the bar, menus, notifications, launcher, lock screen,
  screensaver and polkit prompts. Every window is a square panel with an
  accent title strip, a solid border and a hard shadow; selections invert.
  Lucide icons.
- **Everything works from the keyboard.** Menus take the keyboard when they
  open: arrows (or hjkl) move, Enter activates, Left/Right adjust sliders,
  Delete removes, Esc closes. Each one has a bind (see below), and the power
  menu has single-letter shortcuts.
- **Bar with a utilities drawer.** Workspaces and window title on the left,
  clock in the middle; on the right Spotify, a drawer (tray, keyboard layout,
  network, brightness, notifications, share, weather) and the status group
  (battery, audio with mic, power).
- **Power menu.** Lock, log out, suspend, reboot, shut down, keep-awake and the
  screensaver; on the laptop also battery state and TLP profiles
  (performance / balanced / power saver with the GPU to match).
- **The screen never turns off.** After 5 idle minutes a screensaver (digital
  rain behind a drifting pixel-art S) starts, after 10 the session locks. Keep awake
  in the power menu (or SUPER+SHIFT+A) keeps the machine fully awake.
- **Console-style launcher.** A `>` prompt over apps grouped by their desktop
  categories (Internet, Development, Games, Media, …); type to search all of them.
- **Send files between devices.** The share icon (or SUPER+D) opens
  LocalSend, which talks to LocalSend on Linux, Windows, macOS and phones on
  the same network.
- **Keybind sheet.** SUPER+F1 lists every bind, read live from Hyprland and
  grouped by the descriptions in `hyprland.lua`.
- **Notification center.** Starts in do-not-disturb, collects everything, and
  keeps the history across reboots. Right-click the bell toggles
  do-not-disturb.
- **Two machines, one repo.** The desktop and the laptop share everything;
  per-machine values sit behind a hostname check in `hypr/hyprland.lua`.
- **Themed login screen.** The SDDM theme takes its colors and a pre-blurred
  wallpaper from the current iris theme.

## Structure

| Path | What it is |
|---|---|
| `iris/` | Templates and hooks that let iris color Quickshell, kitty, Hyprland borders, Herdr, Dolphin, GTK apps (including file pickers), Zen, Vesktop, LocalSend and the login screen |
| `hypr/` | Hyprland (`hyprland.lua`, `hypridle.conf`) |
| `quickshell/` | The shell: `bar/`, `notifications/`, `launcher/`, `lock/`, `polkit/`, `screensaver/`, `keybinds/`, shared `widgets/` and `services/`, helper `scripts/` |
| `kitty/` | Terminal |
| `keepassxc/` | KeePassXC defaults and its Zen browser connection |
| `zsh/` | `.zshrc`, `.p10k.zsh` |
| `fastfetch/` | System info config and ASCII logo |
| `zen/chrome/` | Zen browser `userChrome` / `userContent` |
| `qt6ct/` | Template for the Qt style (Fusion) and font; the icon-theme hook fills in the icon theme and palette |
| `fonts/` | Lucide icon font used by the shell's icons |
| `fontconfig/` | Default font substitution (JetBrainsMono Nerd Font) |
| `sddm/` | Login screen theme |
| `tlp/` | TLP power settings for the laptop |
| `system/` | Boot, swap, OOM, snapshot and service settings, applied with `system/apply.sh` (per-host values in `system/hosts/`) |

## Keybinds

SUPER+F1 shows all of them. The shell ones:

| Keys | Opens |
|---|---|
| SUPER+SPACE or SUPER+R | Launcher |
| SUPER+X | Power menu |
| SUPER+N | Notifications |
| SUPER+M | Sound |
| SUPER+W | Network |
| SUPER+T | Calendar |
| SUPER+Y | Timers |
| SUPER+D | Send files (LocalSend) |
| SUPER+K | Passwords (KeePassXC) |
| SUPER+L | Lock |
| SUPER+SHIFT+A | Keep awake on / off |
| SUPER+SHIFT+Z | Screensaver |

Any menu also opens with `qs ipc call menu toggle <name>` (power, audio,
network, notifications, calendar, weather, media, timer).

## Sharing files

LocalSend does it: install it on the other device (localsend.org has
Windows, macOS, iOS and Android builds), be on the same network, and pick
the device in LocalSend. The share icon in the bar or SUPER+D opens it; it only
runs (and can receive) while its window is open. `system/apply.sh`
opens its port (53317) in ufw, only to home-network addresses (`LOCALSEND_NETS` in
`system/hosts/default.conf`), so it can't be reached on public Wi-Fi. Received
files land in `~/Downloads`. iris sets its colors (dark, seeded from the
accent) and keeps Quick Save off, so every incoming transfer asks first. For a
PIN on incoming transfers, set one in LocalSend's settings.

## Passwords

KeePassXC keeps every password in one encrypted file, and Syncthing copies
that file between the computers and the phone (KeePassDX from F-Droid opens
it there). Nothing goes through a password company's server. KeePassXC starts
hidden in the tray at login and SUPER+K opens it; Zen fills logins through
the KeePassXC-Browser extension, which talks to it over the link in
`~/.mozilla/native-messaging-hosts`. `install.sh` sets its defaults once
(browser connection on, lock after 10 idle minutes and on screen lock, clear
copied passwords after 10 seconds, system colors so iris themes it) and never
overwrites a setting you changed. If two devices edit before they sync,
Syncthing keeps both copies; open the conflict file with Database > Merge.

## How theming works

[iris](https://github.com/Stavook/iris) is the only source of colors, the
wallpaper and the icon variant. Open Iris, pick a wallpaper (or a saved theme)
and everything below follows: Quickshell, kitty, Hyprland borders, Herdr,
Dolphin and Qt apps, GTK apps and file pickers, Zen, Vesktop, LocalSend, the
wallpaper (hyprpaper) and the SDDM login screen. Each app has a template in
`iris/` (linked to `~/.config/iris/templates`) and, where needed, a hook that
reloads it; iris renders them into `~/.config/iris/theme/` and links each one
to where the app reads it. Saved themes live in `~/.local/share/iris/themes/`
(not in this repo); copy that folder to bring them to another machine.

## Setup

On a new machine, in this order:

1. **Older setup?** If the machine had the Kvantum/Breeze-based setup, clean it
   up first (see [Moving from an older setup](#moving-from-an-older-setup)).
2. **Clone and install:**
   ```
   git clone <this-repo> ~/Projects/dotfiles && ~/Projects/dotfiles/install.sh
   ```
   This installs the packages (repo and AUR, building `yay` if there's no AUR
   helper), symlinks every config (backing up any real file as `.bak`), applies
   the system settings from `system/` (boot, earlyoom, swapfile, snapper, TLP,
   services; per-machine values in `system/hosts/<hostname>.conf`) and sets up
   the login screen theme once. It asks for sudo and is safe to re-run;
   `install.sh --links-only` only redoes the links, and `system/apply.sh
   --check` shows what the system step would change.
3. **iris:** `install.sh` clones and installs iris (the repo is private, so
   run `gh auth login` first). Copy your saved themes to
   `~/.local/share/iris/themes/` if you have them, then open Iris from the
   launcher and apply a wallpaper or theme. `install.sh` never applies one, so
   it can't overwrite yours.
4. **Vesktop:** Settings → Themes → enable `iris.theme.css` (Discord needs
   internet to load the theme's base stylesheet).
5. **Log out and back in.** The Qt and GTK environment variables are read at
   session start.

## Packages

The lists are at the top of `install.sh` (`PACMAN_PACKAGES`, `AUR_PACKAGES`),
plus the system ones in `system/hosts/default.conf`. Add new ones there so a
fresh machine gets them.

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
  colors come from `iris/gtk3` and `gtk4`.
- Qt apps get their icon theme and palette from the iris hooks, so
  `qt6ct/qt6ct.conf` is a template and isn't linked by `install.sh`.
