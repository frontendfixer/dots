#!/usr/bin/env bash
# █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
# █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
# Lakshmikanta Patra · https://github.com/frontendfixer/dots

set -euo pipefail

(( EUID == 0 )) || { echo "Run with sudo to update /etc/fstab." >&2; exit 1; }
[[ -f /etc/fstab && ! -L /etc/fstab && ! -L /mnt ]] || exit 1
drives=$(lsblk -p -o NAME,TYPE,UUID,FSTYPE,SIZE,MOUNTPOINTS -J |
    jq -r '.. | objects | select(.type == "part" and .uuid and .fstype and
        (.mountpoints | all(. == null)) and (.children == null)) |
        [.name,.uuid,.fstype,.size] | join(" ")')
[[ -n $drives ]] || { echo "No unmounted partitions found."; exit 0; }
if [[ -n ${1:-} ]]; then
    drives=$(awk -v uuid="$1" '$2 == uuid' <<< "$drives")
    [[ -n $drives && $drives != *$'\n'* ]] || { echo "Expected one matching partition." >&2; exit 1; }
fi
mapfile -t choices <<< "$drives"
PS3="Select a partition or press Ctrl+C to cancel: "
select choice in "${choices[@]}"; do
    [[ -n $choice ]] && break
done
read -r device uuid filesystem _ <<< "${choice:?No partition selected}"
[[ -b $device && $uuid =~ ^[[:alnum:]-]+$ ]] || exit 1
read -rp "New folder name under /mnt: " name
[[ $name =~ ^[[:alnum:]_-]+$ ]] || { echo "Invalid name" >&2; exit 1; }
point="/mnt/$name"
[[ ! -e $point && ! -L $point ]] || { echo "Mount point already exists." >&2; exit 1; }

options=defaults,nofail
pass=0
case "$filesystem" in
    ext4) options+=,noatime,errors=remount-ro; pass=2 ;;
    btrfs|xfs) options+=,noatime ;;
    ntfs|vfat|exfat)
        if [[ $filesystem == ntfs ]]; then
            if grep -qw ntfs3 /proc/filesystems ||
               (modprobe -q ntfs3 && grep -qw ntfs3 /proc/filesystems); then
                filesystem=ntfs3
            elif command -v mount.ntfs-3g >/dev/null; then
                filesystem=ntfs-3g
            else
                echo "No NTFS driver available. Enable ntfs3 or install ntfs-3g." >&2
                exit 1
            fi
        fi
        owner=${SUDO_UID:-${PKEXEC_UID:-0}}
        group=${SUDO_GID:-$(id -g "$owner")}
        options+=",uid=$owner,gid=$group,umask=0022" ;;
    *) echo "Unsupported filesystem: $filesystem" >&2; exit 1 ;;
esac
entry="UUID=$uuid $point $filesystem $options 0 $pass"
echo "$entry"
read -rp "Back up fstab, add this entry and mount it? [y/N] " answer
[[ $answer == [Yy] || $answer == yes ]] || exit 0

exec 9>/run/lock/dots-fstab.lock
flock -n 9
if findmnt --fstab --source "UUID=$uuid" >/dev/null ||
   findmnt --fstab --mountpoint "$point" >/dev/null; then
    echo "This device or mount point is already configured." >&2
    exit 1
fi
mkdir -p /var/backups
backup=$(mktemp -d /var/backups/dots-fstab-XXXXXXXX)
cp -a /etc/fstab "$backup/fstab"
echo "Recovery file: $backup/fstab"
candidate=$(mktemp /etc/.dots-fstab-XXXXXXXX)
trap 'rm -f -- "$candidate"' EXIT
cp -a /etc/fstab "$candidate"
printf '\n%s\n' "$entry" >> "$candidate"
mkdir -m 0755 "$point"
if ! findmnt --verify --tab-file "$candidate" || ! cmp -s /etc/fstab "$backup/fstab"; then
    rmdir "$point"
    echo "Verification failed or fstab changed. No entry added." >&2
    exit 1
fi
if ! mount --fstab "$candidate" "$point"; then
    rmdir "$point"
    echo "Mount failed. Original fstab unchanged." >&2
    exit 1
fi
if ! cmp -s /etc/fstab "$backup/fstab" || ! mv -T "$candidate" /etc/fstab; then
    echo "Could not safely update fstab. Undoing mount." >&2
    umount "$point" && rmdir "$point"
    exit 1
fi
systemctl daemon-reload
echo "Mounted $device at $point"
