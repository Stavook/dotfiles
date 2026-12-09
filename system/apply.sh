#!/usr/bin/env bash
# System-level settings that live outside $HOME: boot (GRUB), swap, the OOM
# killer, btrfs snapshots, TLP and which services run. Shared values are in
# hosts/default.conf; a file named after /etc/hostname overrides them.
#
#   system/apply.sh          apply (asks for sudo), safe to re-run
#   system/apply.sh --check  only print what would change
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOST="$(cat /etc/hostname)"
CHECK=false
[ "${1:-}" = "--check" ] && CHECK=true

# shellcheck source=hosts/default.conf
source "$DIR/hosts/default.conf"
if [ -f "$DIR/hosts/$HOST.conf" ]; then
    # shellcheck disable=SC1090
    source "$DIR/hosts/$HOST.conf"
    echo "Host $HOST: using hosts/$HOST.conf"
else
    echo "Host $HOST: no hosts/$HOST.conf, using defaults only"
fi

CHANGES=0
run() {
    CHANGES=$((CHANGES + 1))
    if $CHECK; then echo "  would run: $*"; else echo "  running: $*"; sudo "$@"; fi
}

# put <content> <destination>: write a root-owned file only if it differs.
put() {
    local content="$1" dest="$2" tmp
    if [ -f "$dest" ] && [ "$(cat "$dest")" = "$content" ]; then
        echo "  up to date: $dest"
        return 1
    fi
    tmp="$(mktemp)"
    printf '%s\n' "$content" > "$tmp"
    run install -Dm644 "$tmp" "$dest"
    rm -f "$tmp"
}

echo "== packages =="
missing=()
for pkg in "${PACKAGES[@]}"; do
    pacman -Q "$pkg" &>/dev/null || missing+=("$pkg")
done
if [ "${#missing[@]}" -gt 0 ]; then
    run pacman -S --needed --noconfirm "${missing[@]}"
else
    echo "  all present: ${PACKAGES[*]}"
fi

echo "== boot (GRUB) =="
# GRUB reads /etc/default/grub.d/*.cfg after /etc/default/grub, so this file
# wins without editing the stock one.
grub_cfg="# Written by dotfiles/system/apply.sh, edit system/hosts/*.conf instead.
GRUB_TIMEOUT=$GRUB_TIMEOUT
GRUB_TIMEOUT_STYLE=$GRUB_TIMEOUT_STYLE
GRUB_CMDLINE_LINUX_DEFAULT=\"$GRUB_CMDLINE\""
if put "$grub_cfg" /etc/default/grub.d/99-dotfiles.cfg; then
    run grub-mkconfig -o /boot/grub/grub.cfg
fi

echo "== OOM killer (earlyoom) =="
# systemd-oomd killed whole sessions when RAM ran out; earlyoom kills the
# biggest process instead and never the compositor or the shell.
put "EARLYOOM_ARGS=\"$EARLYOOM_ARGS\"" /etc/default/earlyoom && run systemctl restart earlyoom || true
systemctl is-enabled earlyoom &>/dev/null || run systemctl enable --now earlyoom
[ "$(systemctl is-enabled systemd-oomd 2>/dev/null)" = "masked" ] || run systemctl mask --now systemd-oomd

echo "== swapfile =="
if [ -n "$SWAPFILE" ]; then
    if [ ! -f "$SWAPFILE" ]; then
        run mkswap --file "$SWAPFILE" --size "$SWAPSIZE"
    else
        echo "  exists: $SWAPFILE"
    fi
    if ! grep -q "^$SWAPFILE " /etc/fstab; then
        run sh -c "echo '$SWAPFILE none swap defaults,pri=10 0 0' >> /etc/fstab"
    fi
    swapon --show=NAME --noheadings | grep -qx "$SWAPFILE" || run swapon -p 10 "$SWAPFILE"
else
    echo "  none for this host (zram only)"
fi

echo "== snapshots (snapper) =="
# Keep only the last few pacman pre/post snapshots of /, no timeline.
if [ -f /etc/snapper/configs/root ]; then
    want="NUMBER_LIMIT=\"$SNAPPER_LIMIT\" NUMBER_LIMIT_IMPORTANT=\"$SNAPPER_LIMIT\" TIMELINE_CREATE=\"no\""
    ok=true
    for kv in $want; do grep -qx "$kv" /etc/snapper/configs/root || ok=false; done
    if $ok; then
        echo "  up to date: root keeps $SNAPPER_LIMIT, no timeline"
    else
        run snapper -c root set-config "NUMBER_LIMIT=$SNAPPER_LIMIT" "NUMBER_LIMIT_IMPORTANT=$SNAPPER_LIMIT" TIMELINE_CREATE=no
    fi
else
    echo "  no snapper config for / (create one with: sudo snapper -c root create-config /)"
fi

echo "== services =="
for unit in "${DISABLE_UNITS[@]}"; do
    state="$(systemctl is-enabled "$unit" 2>/dev/null || true)"
    case "$state" in
        enabled|enabled-runtime) run systemctl disable --now "$unit" ;;
        *) echo "  off: $unit (${state:-not installed})" ;;
    esac
done

echo "== TLP (laptop) =="
if command -v tlp &>/dev/null; then
    put "$(cat "$DIR/../tlp/01-battery.conf")" /etc/tlp.d/01-battery.conf && run tlp start || true
    systemctl is-enabled tlp &>/dev/null || run systemctl enable --now tlp
else
    echo "  tlp not installed, skipped"
fi

echo ""
if $CHECK; then
    echo "$CHANGES change(s) would be made."
else
    echo "Done ($CHANGES change(s)). Reboot to pick up boot and kernel settings."
fi
