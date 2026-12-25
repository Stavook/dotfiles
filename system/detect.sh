LAPTOP=false
BLUETOOTH=false
NVIDIA=false
NVIDIA_DRIVER=""
AMD_GPU=""
INTEL_GPU=false
HYBRID_GPU=false
IGPU_BUSID=""
TLP_PM_DISABLE=""
GRUB_TOP_LEVEL=""
SWAPFILE=""

if compgen -G "/sys/class/power_supply/BAT*" >/dev/null; then LAPTOP=true; fi
if compgen -G "/sys/class/bluetooth/hci*" >/dev/null; then BLUETOOTH=true; fi

wired=()
for device in /sys/bus/pci/devices/*; do
    slot="${device##*/}"
    case "$(cat "$device/class") $(cat "$device/vendor")" in
        0x0300*" 0x10de"|0x0302*" 0x10de") NVIDIA=true; nvidia_id="$(cat "$device/device")" ;;
        0x0300*" 0x1002"|0x0380*" 0x1002") AMD_GPU="$slot" ;;
        0x0300*" 0x8086"|0x0380*" 0x8086") INTEL_GPU=true ;;
        0x0200*) wired+=("${slot#*:}") ;;
    esac
done

if $LAPTOP; then
    PACKAGES+=(tlp tlp-pd)
    TLP_PM_DISABLE="${wired[*]}"
fi

if $LAPTOP && $NVIDIA && [ -n "$AMD_GPU" ]; then
    HYBRID_GPU=true
    IFS=:. read -r _ bus dev func <<< "$AMD_GPU"
    IGPU_BUSID="PCI:$((16#$bus)):$((16#$dev)):$((16#$func))"
fi

if $BLUETOOTH; then
    PACKAGES+=(bluez)
    ENABLE_UNITS+=(bluetooth.service)
fi

if [ -n "$AMD_GPU" ]; then PACKAGES+=(vulkan-radeon); fi
if $INTEL_GPU; then PACKAGES+=(vulkan-intel); fi

if ! $NVIDIA; then
    PACKAGES+=(linux-lts)
elif ! pacman -Q nvidia-utils &>/dev/null && pacman -Q linux-cachyos &>/dev/null; then
    if (( nvidia_id >= 0x1e00 )); then
        NVIDIA_DRIVER=linux-cachyos-nvidia-open
    elif (( nvidia_id >= 0x1340 )); then
        NVIDIA_DRIVER=linux-cachyos-nvidia-580xx
    fi
    if [ -n "$NVIDIA_DRIVER" ]; then PACKAGES+=("$NVIDIA_DRIVER"); fi
fi
if pacman -Q linux-cachyos &>/dev/null; then GRUB_TOP_LEVEL=/boot/vmlinuz-linux-cachyos; fi

if ! $LAPTOP && [ -n "$AMD_GPU" ] && pacman -Q corectrl &>/dev/null; then
    GRUB_CMDLINE+=" amdgpu.ppfeaturemask=0xffffffff"
fi

if [ "$(findmnt -no FSTYPE /)" = btrfs ]; then ENABLE_UNITS+=(snapper-cleanup.timer); fi

if [ ! -L /etc/systemd/system/display-manager.service ]; then BOOT_UNITS+=(sddm.service); fi

for file in /mnt/*/swapfile; do
    if [ -f "$file" ]; then SWAPFILE="$file"; break; fi
done

echo "Detected: laptop=$LAPTOP bluetooth=$BLUETOOTH nvidia=$NVIDIA hybrid-gpu=$HYBRID_GPU"
