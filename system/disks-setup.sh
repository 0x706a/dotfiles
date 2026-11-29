#!/usr/bin/env bash
# usage: disks-setup.sh [--dry-run]
#
# Mounts the SATA SSDs that system/sata-disk.sh lays out, each found by its btrfs label
# and written to /etc/fstab by UUID (decisions/0029): dram-bulk's @bulk subvolume at
# /data/bulk, owned by the main user, and dram-backup's top level at /backup, root's
# alone (0700), with the directory /backup/<host> for this host's backups. Both lines
# carry nofail and a 10 s device timeout, so a dead or missing SATA disk never holds up
# a boot. On a host with the local-backup role it also makes the top level of each pool
# system/btrbk/btrbk.conf names reachable at /run/btrbk/<label> (an automount of
# subvolid=5, unmounted after 10 idle minutes), with btrbk's snapshot directory
# btrbk_snapshots at each top level, and installs btrbk.conf and the btrbk.service
# drop-in from system/btrbk/ (system/files.tsv; system/units.tsv enables the timer).
#
# Each fstab line it owns sits under a marker comment, "# dram disks-setup: <key> ...".
# A correct line is left alone, a stale one is replaced where it stands, and every other
# line is kept as it is; a mount point that already has a line of its own is skipped
# with a warning, and so is a label that two filesystems carry. A disk that is absent is
# skipped with a note, and its line, if there is one, stays. The new fstab must pass
# findmnt --verify before it replaces the old one, which is kept as fstab.bak-<stamp>;
# then systemctl daemon-reload, and what it added is mounted. Idempotent; a `dram apply`
# hook on every host (system/apply-hooks.tsv). Root, unless --dry-run.
#
#   -n, --dry-run   print what would change, fstab as a diff
#   -h, --help      this text
#
# env: DRAM_USER (default: the sudo caller, else pj), DRAM_HOST (default: /etc/hostname);
#      for tests, DRAM_FSTAB (default /etc/fstab) and DRAM_ROOT (default empty: a prefix
#      for the directories and files it writes)
# exit: 0 ok (or nothing to do) · 1 not root or a step failed · 2 bad usage
# see: decisions/0029-cabin-four-disks.md, docs/platforms/arch/disks.md, docs/operations/backups/README.md

DRY=0
case "${1:-}" in
  "") ;;
  -n | --dry-run) DRY=1 ;;
  -h | --help)
    sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  *)
    sed -n '2s/^# \{0,1\}//p' "$0" >&2
    exit 2
    ;;
esac

set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../install/lib/roles.sh
. "$REPO/install/lib/roles.sh"
USERNAME="${DRAM_USER:-${SUDO_USER:-pj}}"
HOST="${DRAM_HOST:-$(cat /etc/hostname 2>/dev/null || uname -n)}"
FSTAB="${DRAM_FSTAB:-/etc/fstab}"
ROOT="${DRAM_ROOT:-}"
CONF="$REPO/system/btrbk/btrbk.conf"
STAMP="$(date +%Y%m%d-%H%M%S)"
MARK="# dram disks-setup:"
# the options install/arch-install.sh's fstab gives every btrfs line, so a second mount of
# a pool asks for nothing the first did not
OPTS="rw,noatime,compress=zstd:1,ssd,discard=async,space_cache=v2"
# a SATA disk that is dead or unplugged: the boot goes on without it after 10 s
SATA="nofail,x-systemd.device-timeout=10s"
RC=0 CHANGED=0 WRITTEN=1
say() { printf '\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
ok() { printf '\033[1;32m[ok]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
note() { printf '\033[1;36m[i]\033[0m %s\n' "$*"; }
failed() {
  warn "$*"
  RC=1
}
run() { if [ "$DRY" -eq 1 ]; then printf '  \033[2m[dry-run] %s\033[0m\n' "$*"; else "$@"; fi; }
[ "$(id -u)" -eq 0 ] || [ "$DRY" -eq 1 ] || {
  echo "Run with sudo: sudo bash $0 [--dry-run]"
  exit 1
}
[ -f "$FSTAB" ] || {
  warn "no $FSTAB"
  exit 1
}
GROUP="$(id -gn "$USERNAME" 2>/dev/null || echo "$USERNAME")"
BTRBK=0
roles_of "$REPO/modules/hosts/$HOST.nix" | grep -qx local-backup && BTRBK=1

# by_label <label>: the UUID of the one btrfs filesystem with that label, from lsblk (udev's
# copy of what blkid reads, so a dry run as the user sees the disks too); exit 1 with
# nothing when none has it, and with a warning when two do, since fstab could get either
by_label() {
  local uuids n
  uuids="$(lsblk -nro UUID,FSTYPE,LABEL 2>/dev/null | awk -v l="$1" '$2 == "btrfs" && $3 == l && $1 != "" { print $1 }' | sort -u)"
  n="$(printf '%s\n' "$uuids" | grep -c .)"
  [ "$n" -eq 0 ] && return 1
  if [ "$n" -gt 1 ]; then
    warn "$n btrfs filesystems carry the label $1 ($(printf '%s' "$uuids" | paste -sd' ' -)): skipped, since fstab could mount either; relabel the copy (btrfs filesystem label)" >&2
    return 1
  fi
  printf '%s\n' "$uuids"
}

# foreign <target>: exit 0 when an fstab line without our marker above it mounts <target>
foreign() {
  awk -v t="$1" -v m="$MARK" '
    index($0, m) == 1 { own = 1; next }
    /^[[:space:]]*(#|$)/ { own = 0; next }
    { if ($2 == t && !own) found = 1; own = 0 }
    END { exit !found }' "$FSTAB"
}

# the blocks this run wants, three lines each in $WANT (key, marker, entry), and the
# mounts to make afterwards: "target uuid fsroot" in MOUNTS
WANT="$(mktemp)" NEW="$(mktemp)" OLD="$(mktemp)"
trap 'rm -f "$WANT" "$NEW" "$OLD"' EXIT
MOUNTS=() TOPS=()
want() { # want <key> <label> <target> <uuid> <options> <fsroot>
  if foreign "$3"; then
    warn "$FSTAB already mounts $3 on a line of its own: left alone, and $2 not mounted there (remove that line to let this script own it)"
    return 1
  fi
  printf '%s\n%s %s (LABEL=%s; system/disks-setup.sh owns the next line)\nUUID=%s\t%s\tbtrfs\t%s\t0 0\n' \
    "$1" "$MARK" "$1" "$2" "$4" "$3" "$5" >>"$WANT"
  MOUNTS+=("$3 $4 $6")
}

say "SATA disks by label"
if uuid="$(by_label dram-bulk)"; then
  want bulk dram-bulk /data/bulk "$uuid" "$OPTS,subvol=/@bulk,$SATA" /@bulk && ok "dram-bulk ($uuid): @bulk at /data/bulk"
else note "no disk labelled dram-bulk: skipped"; fi
if uuid="$(by_label dram-backup)"; then
  want backup dram-backup /backup "$uuid" "${OPTS/zstd:1/zstd:3},subvolid=5,$SATA" / && ok "dram-backup ($uuid): its top level at /backup"
else note "no disk labelled dram-backup: skipped"; fi

if [ "$BTRBK" -eq 1 ]; then
  say "btrbk's view of the pools (the local-backup role)"
  target="$(awk '$1 == "target" { print $2; exit }' "$CONF")"
  if [ "$target" != "/backup/$HOST" ]; then
    failed "system/btrbk/btrbk.conf sends to ${target:-nothing}, not /backup/$HOST: this host needs a btrbk.conf of its own; btrbk skipped"
    BTRBK=0
  fi
fi
if [ "$BTRBK" -eq 1 ]; then
  for label in $(sed -nE 's|^volume[[:space:]]+/run/btrbk/([^[:space:]/]+)[[:space:]]*$|\1|p' "$CONF"); do
    if uuid="$(by_label "$label")"; then
      want "top-$label" "$label" "/run/btrbk/$label" "$uuid" "$OPTS,subvolid=5,noauto,x-systemd.automount,x-systemd.idle-timeout=10min" / \
        && TOPS+=("$label") && ok "$label ($uuid): its top level at /run/btrbk/$label on first access"
    else failed "no btrfs filesystem labelled $label, which system/btrbk/btrbk.conf backs up"; fi
  done
fi

if [ ! -s "$WANT" ]; then
  ok "nothing to mount: $FSTAB left as it is"
  exit "$RC"
fi

# --- fstab: our blocks replaced where they stand, missing ones appended ------------------
say "$FSTAB"
awk -v m="$MARK" '
  NR == FNR {
    i = (FNR - 1) % 3
    if (i == 0) { k = $0; keys[++n] = k } else if (i == 1) mark[k] = $0; else ent[k] = $0
    next
  }
  # the line under one of our markers: our entry replaced it already
  pend { pend = 0; if ($0 !~ /^[[:space:]]*(#|$)/) next }
  index($0, m) == 1 {
    k = substr($0, length(m) + 2); sub(/[ (].*/, "", k)
    if (k in mark) {
      if (!(k in done)) { print mark[k]; print ent[k]; done[k] = 1; blank = 0 }
      pend = 1
      next
    }
  }
  { print; blank = ($0 ~ /^[[:space:]]*$/) }
  # a new block after one blank line, as genfstab spaces its own
  END {
    for (j = 1; j <= n; j++) if (!(keys[j] in done)) {
      if (!blank) print ""
      print mark[keys[j]]; print ent[keys[j]]; blank = 0
    }
  }
' "$WANT" "$FSTAB" >"$NEW"
# the current file with its last newline, so a file without one does not count as a change
{
  cat "$FSTAB"
  [ -z "$(tail -c1 "$FSTAB")" ] || echo
} >"$OLD"

# the mount points first: findmnt --verify wants every target to exist
for m in "${MOUNTS[@]}"; do
  t="${m%% *}"
  [ -d "$ROOT$t" ] && continue
  mode=755
  [ "$t" = /backup ] && mode=700
  run mkdir -p -m "$mode" "$ROOT$t" && ok "made the mount point $t"
done

if cmp -s "$OLD" "$NEW"; then
  ok "$FSTAB already has these lines"
elif [ "$DRY" -eq 1 ]; then
  echo "  [dry-run] $FSTAB would change:"
  diff -u "$OLD" "$NEW" | tail -n +3 | sed 's/^/    /'
  CHANGED=1
else
  if findmnt --verify --tab-file "$NEW" >/dev/null 2>&1 || ! findmnt --verify --tab-file "$OLD" >/dev/null 2>&1; then
    findmnt --verify --tab-file "$OLD" >/dev/null 2>&1 || warn "findmnt --verify finds problems in $FSTAB as it is (findmnt --verify); its lines are left as they are"
    if cp -p "$FSTAB" "$FSTAB.bak-$STAMP" && cat "$NEW" >"$FSTAB.dram-new" && chmod 644 "$FSTAB.dram-new" && mv -f "$FSTAB.dram-new" "$FSTAB"; then
      ok "$FSTAB written (the previous one is $FSTAB.bak-$STAMP)"
      CHANGED=1
    else
      rm -f "$FSTAB.dram-new"
      failed "could not write $FSTAB: it is as it was"
      WRITTEN=0
    fi
  else
    findmnt --verify --tab-file "$NEW" 2>&1 | sed 's/^/    /'
    failed "the new fstab fails findmnt --verify where the current one passes: nothing written"
    WRITTEN=0
  fi
fi

# --- btrbk's config and drop-in ----------------------------------------------------------
# install_file <src> <dst>: copy only when the content differs; keep the old file once
install_file() {
  if [ -f "$2" ] && cmp -s "$1" "$2"; then
    ok "$2 already current"
    return 0
  fi
  [ -f "$2" ] && run cp -p "$2" "$2.bak-$STAMP"
  if run mkdir -p "$(dirname "$2")" && run cp "$1" "$2" && run chmod 644 "$2"; then
    ok "installed $2"
    CHANGED=1
  else failed "could not install $2"; fi
}
if [ "$BTRBK" -eq 1 ]; then
  say "btrbk"
  command -v btrbk >/dev/null 2>&1 || warn "btrbk is not installed yet: dram apply installs it (packages/roles/local-backup.txt)"
  install_file "$CONF" "$ROOT/etc/btrbk/btrbk.conf"
  install_file "$REPO/system/btrbk/btrbk-service.conf" "$ROOT/etc/systemd/system/btrbk.service.d/dram.conf"
fi

[ "$CHANGED" -eq 1 ] && { run systemctl daemon-reload || failed "systemctl daemon-reload failed"; }

# --- mount what is not mounted yet ---------------------------------------------------------
if [ "$WRITTEN" -eq 0 ]; then
  warn "nothing mounted: fstab does not have the lines"
  exit "$RC"
fi
say "mounts"
for m in "${MOUNTS[@]}"; do
  read -r t uuid fsroot <<<"$m"
  case "$t" in /run/btrbk/*) continue ;; esac # automounts: started below
  cur="$(findmnt -rn -M "$t" -o UUID,FSROOT 2>/dev/null | head -1)"
  if [ -z "$cur" ]; then
    if [ "$DRY" -eq 1 ]; then
      run mount "$t"
      continue
    fi
    if mount "$t"; then
      ok "$t mounted"
    else
      failed "mount $t failed: journalctl -b -u $(systemd-escape -p --suffix=mount "$t" 2>/dev/null)"
      continue
    fi
  elif [ "$cur" = "$uuid $fsroot" ]; then
    ok "$t is mounted from it"
  else
    warn "$t is mounted from something else ($cur): left alone; unmount it, then run this again"
    continue
  fi
  case "$t" in
    /data/bulk)
      if [ -n "$(find "$ROOT$t" -maxdepth 0 -user "$USERNAME" 2>/dev/null)" ]; then
        ok "$t belongs to $USERNAME"
      else
        run chown "$USERNAME:$GROUP" "$ROOT$t" && ok "$t handed to $USERNAME" || failed "could not hand $t to $USERNAME"
      fi
      ;;
    /backup)
      run chmod 700 "$ROOT$t" || failed "could not make $t root's alone"
      if [ -d "$ROOT$t/$HOST" ]; then
        ok "$t/$HOST is there"
      else
        run mkdir -m 700 "$ROOT$t/$HOST" && ok "made $t/$HOST" || failed "could not make $t/$HOST"
      fi
      ;;
  esac
done

# the pools' top levels: the automount, and btrbk's snapshot directory on each, which
# btrbk does not make itself (in a dry run nothing looks inside: that would mount them)
for label in ${TOPS[@]+"${TOPS[@]}"}; do
  unit="$(systemd-escape -p --suffix=automount "/run/btrbk/$label" 2>/dev/null)"
  if systemctl is-active -q "$unit" 2>/dev/null; then ok "$unit is active"; else
    run systemctl start "$unit" && ok "$unit started" || {
      failed "could not start $unit"
      continue
    }
  fi
  snap="$ROOT/run/btrbk/$label/btrbk_snapshots"
  if [ "$DRY" -eq 1 ]; then
    printf '  \033[2m[dry-run] mkdir -m 700 %s, when it is missing\033[0m\n' "$snap"
  elif [ -d "$snap" ]; then
    ok "$snap is there"
  else
    mkdir -m 700 "$snap" && ok "made $snap" || failed "could not make $snap"
  fi
done
exit "$RC"
