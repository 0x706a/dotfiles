#!/usr/bin/env bash
# usage: sata-disk.sh --role bulk|backup --disk PATH [--dry-run] [--yes-wipe SERIAL]
#
# Lays out one of cabin's SATA SSDs again, from Arch, in the shape both were given on
# 2026-11-28 (decisions/0029): a GPT with one Linux partition from 1 MiB to the end,
# named for the role, and on it a btrfs filesystem of the same label.
#   bulk    dram-bulk, with the subvolume @bulk owned by the main user; system/disks-setup.sh
#           mounts it at /data/bulk
#   backup  dram-backup, its top level root's alone (0700) with the directory <host>/
#           (root, 0700) in it; system/disks-setup.sh mounts the top level at /backup, and
#           btrbk writes into /backup/<host>
# It wipes the disk, so it lists it first and refuses one with anything on it mounted or
# in use, one that carries a dram-* or an ESP label (a disk of this layout already, or
# Arch's), one that holds Arch's ESP, and one that holds NTFS or BitLocker; then it wants
# the disk's serial typed. It uses sfdisk, which an installed host has, where
# install/arch-install.sh uses sgdisk from the ISO. Root, unless --dry-run. Afterwards
# `dram apply` (or sudo bash system/disks-setup.sh) mounts it.
#
#   --role bulk|backup  what the disk becomes
#   --disk PATH         the whole disk, ideally /dev/disk/by-id/ata-...
#   --yes-wipe SERIAL   confirm the wipe without the prompt (tests)
#   -n, --dry-run       print the commands; the refusals still apply
#   -h, --help          this text
#
# env: DRAM_USER (default: the sudo caller, else pj), DRAM_HOST (default: /etc/hostname)
# exit: 0 ok · 1 refused or a step failed · 2 bad usage
# see: decisions/0029-cabin-four-disks.md, docs/platforms/arch/disks.md

ROLE="" DISK="" YES="" DRY=0
usage_line() { sed -n '2s/^# \{0,1\}//p' "$0" >&2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --role | --disk | --yes-wipe)
      [ $# -ge 2 ] || {
        usage_line
        exit 2
      }
      case "$1" in
        --role) ROLE="$2" ;;
        --disk) DISK="$2" ;;
        --yes-wipe) YES="$2" ;;
      esac
      shift 2
      continue
      ;;
    -n | --dry-run) DRY=1 ;;
    -h | --help)
      sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      usage_line
      exit 2
      ;;
  esac
  shift
done
case "$ROLE" in bulk | backup) ;; *)
  usage_line
  exit 2
  ;;
esac
[ -n "$DISK" ] || {
  usage_line
  exit 2
}

set -uo pipefail
LABEL="dram-$ROLE"
USERNAME="${DRAM_USER:-${SUDO_USER:-pj}}"
HOST="${DRAM_HOST:-$(cat /etc/hostname 2>/dev/null || uname -n)}"
# GPT's "Linux filesystem" partition type, 8300 in sgdisk's shorthand
LINUX_FS=0FC63DAF-8483-4772-8E79-3D69D8477DE4
TOP=""
die() {
  printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2
  exit 1
}
say() { printf '\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
ok() { printf '\033[1;32m[ok]\033[0m %s\n' "$*"; }
run() { if [ "$DRY" -eq 1 ]; then printf '  \033[2m[dry-run] %s\033[0m\n' "$*"; else "$@" || die "failed: $*"; fi; }
# a run that stops half way leaves no mount behind
cleanup() {
  [ -n "$TOP" ] && [ "$DRY" -eq 0 ] || return 0
  umount "$TOP" 2>/dev/null
  rmdir "$TOP" 2>/dev/null
  return 0
}
trap cleanup EXIT

[ "$(id -u)" -eq 0 ] || [ "$DRY" -eq 1 ] || die "run with sudo"
if [ "$DRY" -eq 0 ]; then
  for t in lsblk sfdisk mkfs.btrfs btrfs udevadm findmnt; do command -v "$t" >/dev/null 2>&1 || die "$t is missing"; done
fi
DEV="$(readlink -f "$DISK" 2>/dev/null)"
[ -n "$DEV" ] || DEV="$DISK"
[ "$DRY" -eq 1 ] || [ -b "$DEV" ] || die "no block device behind $DISK"
kind="$(lsblk -dno TYPE "$DEV" 2>/dev/null)"
[ -z "$kind" ] || [ "$kind" = disk ] || die "$DEV is a $kind, not a whole disk: give the disk itself"
[ -n "$kind" ] || [ "$DRY" -eq 1 ] || die "lsblk does not know $DEV"

say "$DISK ($DEV) becomes $LABEL"
lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,PARTLABEL,MOUNTPOINTS,MODEL "$DEV" 2>/dev/null

# --- the refusals: each reads what is on the disk now ----------------------------------
col() { lsblk -lnpo "$1" "$DEV" 2>/dev/null | sed 's/[[:space:]]*$//' | grep -v '^$'; }
used="$(col MOUNTPOINTS)"
[ -z "$used" ] || die "$DEV has something mounted ($(printf '%s' "$used" | paste -sd' ' -)): unmount it first, or pick the other disk"
held="$(col TYPE | grep -vxE 'disk|part' || true)"
[ -z "$held" ] || die "$DEV is in use ($(printf '%s' "$held" | sort -u | paste -sd' ' -) on it): close that first, or pick the other disk"
mine="$({
  col LABEL
  col PARTLABEL
} | grep -iE '^(dram-.+|(.+-)?esp)$' | sort -u || true)"
[ -z "$mine" ] || die "$DEV carries the label(s) $(printf '%s' "$mine" | paste -sd' ' -): a disk of this layout already, or Arch's; this script never makes one over another (wipe it by hand first, wipefs, if that is what you mean)"
esp="$(findmnt -no SOURCE /efi 2>/dev/null)"
if [ -n "$esp" ] && lsblk -lnpo NAME "$DEV" 2>/dev/null | grep -qxF "$esp"; then die "$DEV holds Arch's ESP ($esp at /efi): wrong disk"; fi
win="$(col FSTYPE | grep -ixE 'ntfs|bitlocker' | sort -u || true)"
[ -z "$win" ] || die "$DEV holds $(printf '%s' "$win" | paste -sd' ' -): Windows or its files; copy off what matters and wipe it by hand first if it is to go"

serial="$(lsblk -dno SERIAL "$DEV" 2>/dev/null | tr -d ' ')"
[ -n "$serial" ] || serial="$(basename "$DEV")"
if [ "$YES" != "$serial" ] && [ "$DRY" -eq 0 ]; then
  [ -t 0 ] || die "type the serial of $DEV to confirm, or pass it with --yes-wipe"
  read -rp "Type the serial of $DEV ($serial) to wipe it and make it $LABEL: " typed
  [ "$typed" = "$serial" ] || die "serial not typed: nothing was changed"
fi

# --- the layout ---------------------------------------------------------------------------
say "GPT: one partition, $LABEL, from 1 MiB to the end"
layout="label: gpt
start=1MiB, type=$LINUX_FS, name=$LABEL"
if [ "$DRY" -eq 1 ]; then
  printf '  \033[2m[dry-run] sfdisk --wipe always --wipe-partitions always %s, reading:\033[0m\n' "$DEV"
  printf '%s\n' "$layout" | sed 's/^/      /'
else
  printf '%s\n' "$layout" | sfdisk --wipe always --wipe-partitions always "$DEV" || die "sfdisk failed on $DEV"
fi
run udevadm settle
part="${DEV}1"
if [ "$DRY" -eq 0 ]; then
  part="$(lsblk -lnpo NAME,PARTLABEL "$DEV" 2>/dev/null | awk -v l="$LABEL" '$2 == l { print $1 }')"
  [ "$(printf '%s\n' "$part" | grep -c .)" -eq 1 ] || die "no single partition named $LABEL on $DEV after sfdisk"
fi

say "btrfs $LABEL on $part"
run mkfs.btrfs -f -L "$LABEL" "$part"
if [ "$DRY" -eq 1 ]; then TOP=/run/dram-sata.XXXXXX; else TOP="$(mktemp -d /run/dram-sata.XXXXXX)" || die "mktemp failed"; fi
run mount -o subvolid=5 "$part" "$TOP"
case "$ROLE" in
  bulk)
    run btrfs subvolume create "$TOP/@bulk"
    run chown "$USERNAME:$(id -gn "$USERNAME" 2>/dev/null || echo "$USERNAME")" "$TOP/@bulk"
    ;;
  backup)
    run chmod 700 "$TOP"
    run mkdir -m 700 "$TOP/$HOST"
    ;;
esac
run umount "$TOP"
run rmdir "$TOP"
TOP=""
lsblk -o NAME,SIZE,FSTYPE,LABEL,PARTLABEL,UUID "$DEV" 2>/dev/null
ok "$DEV is $LABEL: dram apply mounts it (system/disks-setup.sh)"
