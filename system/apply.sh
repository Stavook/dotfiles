#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHECK=false
[ "${1:-}" = "--check" ] && CHECK=true

source "$DIR/settings.conf"
source "$DIR/detect.sh"

CHANGES=0
run() {
    CHANGES=$((CHANGES + 1))
    if $CHECK; then echo "  would run: $*"; else echo "  running: $*"; sudo "$@"; fi
}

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
new_ufw=false
for pkg in "${PACKAGES[@]}"; do
    pacman -Q "$pkg" &>/dev/null && continue
    missing+=("$pkg")
    [ "$pkg" != ufw ] || new_ufw=true
done
if [ "${#missing[@]}" -gt 0 ]; then
    run pacman -S --needed --noconfirm "${missing[@]}"
else
    echo "  all present: ${PACKAGES[*]}"
fi
if [ -n "$NVIDIA_DRIVER" ]; then run mkinitcpio -P; fi

echo "== boot (GRUB) =="
grub_cfg="# Written by dotfiles/system/apply.sh, edit system/settings.conf instead.
GRUB_TIMEOUT=$GRUB_TIMEOUT
GRUB_TIMEOUT_STYLE=$GRUB_TIMEOUT_STYLE
GRUB_CMDLINE_LINUX_DEFAULT=\"$GRUB_CMDLINE\""
[ -z "$GRUB_TOP_LEVEL" ] || grub_cfg+="
GRUB_TOP_LEVEL=$GRUB_TOP_LEVEL"
if put "$grub_cfg" /etc/default/grub.d/99-dotfiles.cfg; then
    run grub-mkconfig -o /boot/grub/grub.cfg
fi

echo "== OOM killer (earlyoom) =="
put "EARLYOOM_ARGS=\"$EARLYOOM_ARGS\"" /etc/default/earlyoom && run systemctl restart earlyoom || true
systemctl is-enabled earlyoom &>/dev/null || run systemctl enable --now earlyoom
[ "$(systemctl is-enabled systemd-oomd 2>/dev/null)" = "masked" ] || run systemctl mask --now systemd-oomd

echo "== compressed swap (zram) =="
put "[zram0]
compression-algorithm = zstd" /etc/systemd/zram-generator.conf || true

echo "== swapfile =="
if [ -n "$SWAPFILE" ]; then
    echo "  found: $SWAPFILE"
    if ! grep -q "^$SWAPFILE " /etc/fstab; then
        run sh -c "echo '$SWAPFILE none swap defaults,pri=10 0 0' >> /etc/fstab"
    fi
    swapon --show=NAME --noheadings | grep -qx "$SWAPFILE" || run swapon -p 10 "$SWAPFILE"
else
    echo "  no /mnt/*/swapfile, zram only"
fi

echo "== snapshots (snapper) =="
if [ ! -f /etc/snapper/configs/root ] && [ ! -e /.snapshots ] && [ "$(findmnt -no FSTYPE /)" = btrfs ]; then
    run snapper -c root create-config /
fi
if [ -f /etc/snapper/configs/root ]; then
    want="NUMBER_LIMIT=\"$SNAPPER_LIMIT\" NUMBER_LIMIT_IMPORTANT=\"$SNAPPER_LIMIT\" TIMELINE_CREATE=\"no\""
    ok=true
    for kv in $want; do grep -qsx "$kv" /etc/snapper/configs/root || ok=false; done
    if $ok; then
        echo "  up to date: root keeps $SNAPPER_LIMIT, no timeline"
    else
        run snapper -c root set-config "NUMBER_LIMIT=$SNAPPER_LIMIT" "NUMBER_LIMIT_IMPORTANT=$SNAPPER_LIMIT" TIMELINE_CREATE=no
    fi
else
    echo "  no snapper config for /"
fi

echo "== package cache (paccache) =="
if command -v paccache &>/dev/null; then
    put "PACCACHE_ARGS='-k$PACCACHE_KEEP'" /etc/conf.d/pacman-contrib || true
    put "[Service]
ExecStart=/usr/bin/paccache -ruk0
ExecStart=/usr/bin/find /var/cache/pacman/pkg -maxdepth 1 -type d -name download-* -mmin +1440 -exec rm -rf {} +" /etc/systemd/system/paccache.service.d/uninstalled.conf && run systemctl daemon-reload || true
    systemctl is-enabled paccache.timer &>/dev/null || run systemctl enable --now paccache.timer
else
    echo "  pacman-contrib not installed, skipped"
fi

echo "== services =="
for unit in "${DISABLE_UNITS[@]}"; do
    state="$(systemctl is-enabled "$unit" 2>/dev/null || true)"
    case "$state" in
        enabled|enabled-runtime) run systemctl disable --now "$unit" ;;
        *) echo "  off: $unit (${state:-not installed})" ;;
    esac
done
for unit in "${ENABLE_UNITS[@]}"; do
    if systemctl is-enabled "$unit" &>/dev/null; then echo "  on: $unit"; else run systemctl enable --now "$unit"; fi
done
for unit in "${BOOT_UNITS[@]}"; do
    if systemctl is-enabled "$unit" &>/dev/null; then echo "  on: $unit"; else run systemctl enable "$unit"; fi
done

echo "== firewall (ufw) =="
if $new_ufw; then
    run systemctl enable ufw
    run ufw --force enable || echo "  could not start ufw, reboot and re-run"
fi
if command -v ufw &>/dev/null && grep -q '^ENABLED=yes' /etc/ufw/ufw.conf 2>/dev/null; then
    if grep -qs -- '--dport 53317 -j ACCEPT' /etc/ufw/user.rules /etc/ufw/user6.rules; then
        run ufw delete allow 53317
    fi
    for net in "${LOCALSEND_NETS[@]}"; do
        if grep -qs -- "--dport 53317 -s $net -j ACCEPT" /etc/ufw/user.rules; then
            echo "  open from $net: 53317 (LocalSend)"
        else
            run ufw allow from "$net" to any port 53317 comment LocalSend
        fi
    done
    lampo_state="${XDG_STATE_HOME:-$HOME/.local/state}/lampo"
    if [ -s "$lampo_state/music-port" ] && [ -s "$lampo_state/address" ]; then
        lamp="$(cat "$lampo_state/address")"
        port="$(cat "$lampo_state/music-port")"
        lampo_open=false
        while read -r old_port old_lamp; do
            if [ "$old_port $old_lamp" = "$port $lamp" ]; then
                lampo_open=true
            else
                run ufw delete allow from "$old_lamp" to any port "$old_port" proto tcp
            fi
        done < <(sed -n 's/^### tuple ### allow tcp \([0-9]*\) 0\.0\.0\.0\/0 any \([0-9.]*\) in comment=6c616d706f$/\1 \2/p' /etc/ufw/user.rules 2>/dev/null)
        if $lampo_open; then
            echo "  open to the lamp only: its music connection"
        else
            run ufw allow from "$lamp" to any port "$port" proto tcp comment lampo
        fi
    fi
else
    echo "  ufw not active, skipped"
fi

echo "== TLP (laptop) =="
if $LAPTOP; then
    tlp_changed=false
    put "$(cat "$DIR/../tlp/01-profiles.conf")" /etc/tlp.d/01-profiles.conf && tlp_changed=true
    if [ -n "$TLP_PM_DISABLE" ]; then
        put "RUNTIME_PM_DISABLE=\"$TLP_PM_DISABLE\"" /etc/tlp.d/50-ethernet-awake.conf && tlp_changed=true
    elif [ -f /etc/tlp.d/50-ethernet-awake.conf ]; then
        run rm /etc/tlp.d/50-ethernet-awake.conf
        tlp_changed=true
    fi
    if [ -f /etc/tlp.d/01-battery.conf ]; then run rm /etc/tlp.d/01-battery.conf; tlp_changed=true; fi
    systemctl is-enabled tlp &>/dev/null || run systemctl enable --now tlp
    systemctl is-enabled tlp-pd &>/dev/null || run systemctl enable --now tlp-pd
    $tlp_changed && run tlp start
else
    echo "  no battery, skipped"
fi

echo "== hybrid GPU (dGPU power-off) =="
if $HYBRID_GPU; then
    put "$(cat "$DIR/hybrid-gpu/nvidia-pm.conf")" /etc/modprobe.d/nvidia-pm.conf && run mkinitcpio -P || true
    udev_changed=false
    put "$(cat "$DIR/hybrid-gpu/80-nvidia-pm.rules")" /etc/udev/rules.d/80-nvidia-pm.rules && udev_changed=true
    put "$(cat "$DIR/hybrid-gpu/70-amd-igpu.rules")" /etc/udev/rules.d/70-amd-igpu.rules && udev_changed=true
    if $udev_changed; then
        run udevadm control --reload
        run udevadm trigger --subsystem-match=drm
        run udevadm trigger --action=add --subsystem-match=pci --attr-match=vendor=0x10de
    fi
    put "Section \"ServerFlags\"
    Option \"AutoAddGPU\" \"off\"
EndSection

Section \"Device\"
    Identifier \"iGPU\"
    Driver \"amdgpu\"
    BusID \"$IGPU_BUSID\"
EndSection" /etc/X11/xorg.conf.d/10-igpu-only.conf || true
else
    echo "  no AMD + NVIDIA laptop graphics, skipped"
fi

echo ""
if $CHECK; then
    echo "$CHANGES change(s) would be made."
else
    echo "Done ($CHANGES change(s)). Reboot to pick up boot and kernel settings."
fi
