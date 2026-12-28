#!/usr/bin/env bash
set -euo pipefail

REPO="${DOTFILES_REPO:-https://github.com/Stavook/dotfiles.git}"
LOCALES=(en_US.UTF-8 el_GR.UTF-8)
KEYMAP=us
CACHYOS_KEY=882DCFE48E2051D48E2562ABF3B607488DB35A47
BTRFS_OPTIONS=compress=zstd:3
SUBVOLUMES=(@:/ @home:/home @log:/var/log @pkg:/var/cache/pacman/pkg)
LOG=/tmp/base-install.log

fail() {
  echo "$*" >&2
  exit 1
}

online() {
  curl -fsS --max-time 5 -o /dev/null https://archlinux.org 2>/dev/null
}

wifi_device() {
  local wireless device=""
  for wireless in /sys/class/net/*/wireless; do
    [ -e "$wireless" ] || continue
    device="$(basename "$(dirname "$wireless")")"
    iwctl station "$device" show &>/dev/null && break
  done
  echo "$device"
}

connect_wifi() {
  local device
  [ -n "$(wifi_device)" ] || fail "No internet and no Wi-Fi adapter. Plug in a cable and run this again."
  rfkill unblock wifi || true
  until online; do
    device="$(wifi_device)"
    iwctl station "$device" scan || true
    sleep 4
    iwctl station "$device" get-networks || true
    read -rp "Wi-Fi network: " WIFI_NAME
    read -rsp "Wi-Fi password: " WIFI_PASSWORD
    echo
    iwctl --passphrase "$WIFI_PASSWORD" station "$device" connect "$WIFI_NAME" || true
    sleep 6
  done
}

ask_disk() {
  local boot_disk name type line disks=()
  boot_disk="$(lsblk -nslpo NAME,TYPE "$(findmnt -no SOURCE /run/archiso/bootmnt)" 2>/dev/null | awk '$2 == "disk" { print $1 }' || true)"
  while read -r name type; do
    [[ "$type" = disk && "$name" != /dev/zram* && "$name" != /dev/fd* && "$name" != "$boot_disk" ]] || continue
    [ "$(lsblk -dno FSTYPE "$name")" != iso9660 ] || continue
    disks+=("$(lsblk -dnpo NAME,SIZE,MODEL "$name")")
  done < <(lsblk -dnpo NAME,TYPE)
  [ "${#disks[@]}" -gt 0 ] || fail "No disk to install on."
  echo "Install on which disk?"
  PS3="Number: "
  select line in "${disks[@]}"; do
    [ -n "$line" ] && break
  done
  DISK="${line%% *}"
  lsblk -o NAME,SIZE,FSTYPE,LABEL "$DISK"
  read -rp "Everything on $DISK will be erased right away. Type $DISK to go on: " line
  [ "$line" = "$DISK" ] || fail "Nothing was changed."
}

ask_username() {
  while true; do
    read -rp "Username: " USERNAME
    if [[ ! "$USERNAME" =~ ^[a-z_][a-z0-9_-]{0,30}$ ]]; then
      echo "Lowercase letters, digits, - and _ only, starting with a letter."
    elif getent passwd "$USERNAME" >/dev/null || getent group "$USERNAME" >/dev/null; then
      echo "The system already uses that name."
    else
      break
    fi
  done
}

ask_hostname() {
  NEW_HOSTNAME=""
  until [[ "$NEW_HOSTNAME" =~ ^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$ ]]; do
    read -rp "Name for this machine: " NEW_HOSTNAME
  done
}

ask_password() {
  local again
  while true; do
    read -rsp "Password for $USERNAME: " PASSWORD
    echo
    read -rsp "Again: " again
    echo
    [ -n "$PASSWORD" ] && [ "$PASSWORD" = "$again" ] && break
    echo "They don't match, or are empty."
  done
}

ask_timezone() {
  local guess
  guess="$(curl -fsS --max-time 5 'http://ip-api.com/line/?fields=timezone' 2>/dev/null || true)"
  [ -n "$guess" ] && [ -f "/usr/share/zoneinfo/$guess" ] || guess=UTC
  while true; do
    read -rp "Time zone [$guess]: " TIMEZONE
    TIMEZONE="${TIMEZONE:-$guess}"
    [ -f "/usr/share/zoneinfo/$TIMEZONE" ] && break
    echo "No such time zone."
  done
}

cpu_level() {
  local help
  help="$(/lib/ld-linux-x86-64.so.2 --help)"
  case "$help" in
    *"x86-64-v4 (supported"*) echo v4 ;;
    *"x86-64-v3 (supported"*) echo v3 ;;
  esac
}

pacman_conf() {
  local level="$1" architecture=x86_64 repo
  [[ "$level" = v[34] ]] && architecture+=" x86_64_v3"
  [ "$level" = v4 ] && architecture+=" x86_64_v4"
  printf '%s\n' "[options]" "HoldPkg = pacman glibc" "Architecture = $architecture" Color CheckSpace \
    "ParallelDownloads = 10" "DownloadUser = alpm" "SigLevel = Required DatabaseOptional" "LocalFileSigLevel = Optional"
  if [ -n "$level" ]; then
    for repo in cachyos cachyos-core cachyos-extra; do
      printf '\n%s\n' "[$repo-$level]" "Include = /etc/pacman.d/cachyos-$level-mirrorlist"
    done
  fi
  printf '\n%s\n' "[cachyos]" "Include = /etc/pacman.d/cachyos-mirrorlist"
  for repo in core extra multilib; do
    printf '\n%s\n' "[$repo]" "Include = /etc/pacman.d/mirrorlist"
  done
}

add_cachyos() {
  local try
  systemctl start pacman-init.service
  for try in 1 2 3 4 5; do
    pacman-key --recv-keys "$CACHYOS_KEY" --keyserver hkps://keyserver.ubuntu.com && break
    [ "$try" -lt 5 ] || fail "Could not get the CachyOS signing key."
    sleep 5
  done
  pacman-key --lsign-key "$CACHYOS_KEY"
  MIRRORLISTS=(cachyos-keyring cachyos-mirrorlist)
  [ -z "$LEVEL" ] || MIRRORLISTS+=("cachyos-$LEVEL-mirrorlist")
  grep -q '^\[cachyos\]' /etc/pacman.conf ||
    printf '\n%s\n' "[cachyos]" "Server = https://cdn77.cachyos.org/repo/x86_64/cachyos" >> /etc/pacman.conf
  pacman -Sy --noconfirm --needed archlinux-keyring "${MIRRORLISTS[@]}"
  pacman_conf "$LEVEL" > /etc/pacman.conf
}

prepare_disk() {
  local entry parts
  umount -R /mnt 2>/dev/null || true
  wipefs -af "$DISK"
  sfdisk "$DISK" <<< $'label: gpt\nsize=1GiB, type=uefi\ntype=linux'
  udevadm settle
  mapfile -t parts < <(lsblk -lnpo NAME,TYPE "$DISK" | awk '$2 == "part" { print $1 }')
  mkfs.fat -F32 "${parts[0]}"
  mkfs.btrfs -fq "${parts[1]}"
  mount "${parts[1]}" /mnt
  for entry in "${SUBVOLUMES[@]}"; do
    btrfs subvolume create "/mnt/${entry%%:*}"
  done
  umount /mnt
  for entry in "${SUBVOLUMES[@]}"; do
    mount --mkdir -o "$BTRFS_OPTIONS,subvol=/${entry%%:*}" "${parts[1]}" "/mnt${entry#*:}"
  done
  mount --mkdir "${parts[0]}" /mnt/boot
}

install_base() {
  local packages=(base linux-cachyos linux-firmware btrfs-progs grub efibootmgr sudo git networkmanager)
  case "$(grep -m1 vendor_id /proc/cpuinfo)" in
    *AuthenticAMD) packages+=(amd-ucode) ;;
    *GenuineIntel) packages+=(intel-ucode) ;;
  esac
  install -Dm644 /dev/stdin /mnt/etc/vconsole.conf <<< "KEYMAP=$KEYMAP"
  pacstrap -K /mnt "${packages[@]}" "${MIRRORLISTS[@]}"
  pacman_conf "$LEVEL" > /mnt/etc/pacman.conf
  genfstab -U /mnt >> /mnt/etc/fstab
}

start_base() {
  set -m
  { add_cachyos; prepare_disk; install_base; } &> "$LOG" </dev/null &
  BASE=$!
  set +m
  trap stop_base EXIT
}

stop_base() {
  local signal
  for signal in TERM KILL; do
    kill -s "$signal" -- "-$BASE" 2>/dev/null || break
    timeout 3 bash -c 'while kill -0 -- "-$1" 2>/dev/null; do sleep 0.2; done' - "$BASE" || true
  done
  mountpoint -q /mnt || return 0
  fuser -skm -KILL /mnt || true
  sleep 1
  umount -R /mnt || true
}

finish_base() {
  echo "Installing the base system, which started after you picked the disk."
  tail -n 15 -f --pid="$BASE" "$LOG"
  wait "$BASE" || fail "The base install stopped on an error. All of its output is in $LOG."
  trap - EXIT
}

configure() {
  local locale home wifi=/mnt/etc/NetworkManager/system-connections/wifi.nmconnection
  ln -sf "/usr/share/zoneinfo/$TIMEZONE" /mnt/etc/localtime
  arch-chroot /mnt hwclock --systohc || true
  for locale in "${LOCALES[@]}"; do
    echo "$locale UTF-8" >> /mnt/etc/locale.gen
  done
  arch-chroot /mnt locale-gen
  echo "LANG=${LOCALES[0]}" > /mnt/etc/locale.conf
  echo "$NEW_HOSTNAME" > /mnt/etc/hostname

  until arch-chroot /mnt useradd -m -G wheel -s /bin/bash "$USERNAME"; do ask_username; done
  home="/home/$USERNAME"
  printf '%s:%s\n' "$USERNAME" "$PASSWORD" | arch-chroot /mnt chpasswd
  arch-chroot /mnt passwd -l root
  install -m440 /dev/stdin /mnt/etc/sudoers.d/wheel <<< '%wheel ALL=(ALL:ALL) ALL'

  if [ -n "$WIFI_NAME" ]; then
    install -m600 /dev/null "$wifi"
    arch-chroot /mnt nmcli --offline connection add type wifi con-name "$WIFI_NAME" ssid "$WIFI_NAME" \
      wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$WIFI_PASSWORD" > "$wifi"
  fi
  arch-chroot /mnt systemctl enable NetworkManager systemd-timesyncd

  arch-chroot /mnt runuser -u "$USERNAME" -- git clone "$REPO" "$home/Projects/dotfiles"
  echo "$home/Projects/dotfiles/system/first-login.sh" > "/mnt$home/.bash_profile"

  arch-chroot /mnt grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=GRUB
  arch-chroot /mnt grub-mkconfig -o /boot/grub/grub.cfg
}

main() {
  [ "$EUID" -eq 0 ] && [ -d /run/archiso ] || fail "This erases a disk, so it only runs from the Arch ISO."
  [ -d /sys/firmware/efi ] || fail "Start the USB in UEFI mode, not legacy BIOS."

  WIFI_NAME=""
  WIFI_PASSWORD=""
  online || connect_wifi
  LEVEL="$(cpu_level)"
  ask_disk
  start_base
  ask_username
  ask_password
  ask_hostname
  ask_timezone

  finish_base
  configure
  umount -R /mnt

  echo
  echo "Done. Remove the USB, reboot and log in as $USERNAME: the first login installs the rest."
}

main "$@" </dev/tty
