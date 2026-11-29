#!/usr/bin/env bash
# usage: sata-disks.sh
#
# Test tier T0 for cabin's SATA disks (decisions/0029), any machine with bash, awk and
# python3: system/disks-setup.sh, system/sata-disk.sh and dram doctor's backup section
# against stand-ins for lsblk, findmnt, mount, systemctl, systemd-escape, chown, id, sudo
# and df first on PATH, in a throwaway copy of the repo's pieces. disks-setup.sh writes
# its four marked lines into a copy of cabin's harvested fstab and keeps every other line,
# changes nothing on a second run, replaces its own stale line where it stands, keeps the
# line of a disk that is absent, leaves a mount point with a line of its own alone, skips
# a label two filesystems carry, writes nothing when findmnt --verify rejects the new
# table, and installs btrbk's files only with the local-backup role. sata-disk.sh's dry
# run lays out a blank disk and refuses a mounted one, one in use, a dram-* or ESP label,
# Arch's ESP, NTFS and a partition. The doctor warns about a stale or missing backup per
# source, an unmounted disk and a full one. Changes nothing outside a temp dir.
# bin/check.sh runs it.
#
#   -h, --help    this text
#
# exit: 0 every check passed · 1 a check failed · 2 bad usage
# see: system/disks-setup.sh, system/sata-disk.sh, dotfiles/.local/bin/dram (doctor_backup_local)

case "${1:-}" in
  "") ;;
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
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
REAL_ID="$(command -v id)"

# --- the stand-ins ---------------------------------------------------------------------
S="$T/stubs"
mkdir -p "$S"
export CALLS="$T/calls" LSBLK_FS="$T/lsblk-fs" LSBLK_DISK="$T/lsblk-disk" MOUNTED="$T/mounted" \
  VERIFY_FAIL_IF="" EFI_SOURCE="" UNITS_UP="" SYSTEMCTL_SHOW="$T/systemctl-show" DF_OUT="$T/df"
: >"$CALLS"
: >"$MOUNTED"
: >"$SYSTEMCTL_SHOW"
# each logs with printf: an sh echo would turn systemd-escape's \x2d back into a dash
for c in mount chown umount udevadm mkfs.btrfs btrfs sfdisk; do
  printf '#!/bin/sh\nprintf "%s %%s\\n" "$*" >>"$CALLS"\nexit 0\n' "$c" >"$S/$c"
done
printf '#!/bin/sh\n[ "$1" = -u ] && { echo 0; exit 0; }\nexec %s "$@"\n' "$REAL_ID" >"$S/id"
# lsblk: with no device, the filesystems (UUID FSTYPE LABEL); with one, the column(s) asked
# for, from a table of the disk and its partitions (the first row is the disk)
cat >"$S/lsblk" <<'EOF'
#!/usr/bin/env bash
cols="" one=0 dev=""
while [ $# -gt 0 ]; do
  case "$1" in
    -o) cols="$2"; shift ;;
    -*o) cols="$2"; case "$1" in *d*) one=1 ;; esac; shift ;;
    -*) ;;
    *) dev="$1" ;;
  esac
  shift
done
[ -n "$dev" ] || { cat "$LSBLK_FS"; exit 0; }
[ -s "$LSBLK_DISK" ] || exit 1
awk -F'\t' -v cols="$cols" -v one="$one" '
  BEGIN { n = split("NAME TYPE FSTYPE LABEL PARTLABEL MOUNTPOINTS SERIAL", h, " "); for (i = 1; i <= n; i++) at[h[i]] = i
          c = split(cols, want, ",") }
  { line = ""; for (i = 1; i <= c; i++) line = line (i > 1 ? " " : "") (want[i] in at ? $(at[want[i]]) : ""); print line
    if (one) exit }' "$LSBLK_DISK"
EOF
# findmnt: --verify fails a table holding $VERIFY_FAIL_IF; -M answers from $MOUNTED
# ("target uuid fsroot"); -s from the fstab under test; /efi from $EFI_SOURCE
cat >"$S/findmnt" <<'EOF'
#!/usr/bin/env bash
printf 'findmnt %s\n' "$*" >>"$CALLS"
verify=0 file="" fstab=0 mp="" target=""
while [ $# -gt 0 ]; do
  case "$1" in
    --verify) verify=1 ;;
    --tab-file) file="$2"; shift ;;
    -s | -sn) fstab=1 ;;
    -M) mp="$2"; shift ;;
    -o) shift ;;
    -*) ;;
    *) target="$1" ;;
  esac
  shift
done
if [ "$verify" = 1 ]; then
  [ -n "$VERIFY_FAIL_IF" ] && grep -qF -- "$VERIFY_FAIL_IF" "$file" && { echo "[E] $VERIFY_FAIL_IF"; exit 1; }
  exit 0
fi
[ "$target" = /efi ] && { [ -n "$EFI_SOURCE" ] && echo "$EFI_SOURCE"; exit 0; }
if [ "$fstab" = 1 ]; then awk -v t="$target" '$2 == t { f = 1 } END { exit !f }' "$DRAM_FSTAB"; exit; fi
[ -n "$mp" ] && { awk -v t="$mp" '$1 == t { print $2, $3; f = 1 } END { exit !f }' "$MOUNTED"; exit; }
exit 1
EOF
cat >"$S/systemctl" <<'EOF'
#!/bin/sh
printf 'systemctl %s\n' "$*" >>"$CALLS"
case "$1" in
  is-active | is-enabled) for u in $UNITS_UP; do [ "$u" = "$3" ] && exit 0; done; exit 1 ;;
  show) grep "^$3=" "$SYSTEMCTL_SHOW" | head -1 | cut -d= -f2- ;;
esac
exit 0
EOF
cat >"$S/systemd-escape" <<'EOF'
#!/bin/sh
for a in "$@"; do p="$a"; done
suffix=""
for a in "$@"; do case "$a" in --suffix=*) suffix=".${a#--suffix=}" ;; esac; done
printf '%s%s\n' "$(printf '%s' "${p#/}" | sed 's/-/\\x2d/g; s|/|-|g')" "$suffix"
EOF
cat >"$S/sudo" <<'EOF'
#!/bin/sh
printf 'sudo %s\n' "$*" >>"$CALLS"
[ "$1" = -n ] && shift
exec "$@"
EOF
printf '#!/bin/sh\ncat "$DF_OUT"\n' >"$S/df"
chmod +x "$S"/*
export PATH="$S:$PATH"

FAILS=0
pass() { echo "ok   $1"; }
bad() {
  echo "FAIL $1${2:+ — $2}"
  FAILS=$((FAILS + 1))
}
expect_eq() { if [ "$2" = "$3" ]; then pass "$1"; else bad "$1" "want '$3', got '$2'"; fi; }
check() { if eval "$2"; then pass "$1"; else bad "$1"; fi; } # check <what> <shell test>
has() { grep -qF -- "$2" "$1"; }                             # has <file> <text>
called() { grep -qF -- "$1" "$CALLS"; }

# --- a repo with the hook, btrbk's files and two hosts: cabin (local-backup), lantern ----
R="$T/repo"
mkdir -p "$R/system/btrbk" "$R/install/lib" "$R/modules/hosts"
cp "$SRC/system/disks-setup.sh" "$SRC/system/sata-disk.sh" "$R/system/"
cp "$SRC/system/btrbk/btrbk.conf" "$SRC/system/btrbk/btrbk-service.conf" "$R/system/btrbk/"
cp "$SRC/install/lib/roles.sh" "$R/install/lib/"
echo 'roles = [ "desktop" "local-backup" ];' >"$R/modules/hosts/cabin.nix"
echo 'roles = [ "desktop" ];' >"$R/modules/hosts/lantern.nix"
B=11111111-1111-1111-1111-111111111111 K=22222222-2222-2222-2222-222222222222
SYS=15450436-68ce-45ef-85dc-babec8a94f59 DATA=b06f5c36-5aed-4633-a5be-743c9c56a05d
filesystems() { # filesystems <line>...: what lsblk reports
  printf '%s\n' "$SYS btrfs dram-sys" "$DATA btrfs dram-data" "FE23-60FF vfat ESP" "" "$@" >"$LSBLK_FS"
}
export DRAM_FSTAB="$T/fstab" DRAM_ROOT="$T/root" DRAM_HOST=cabin DRAM_USER=nobody
cp "$SRC/inventory/cabin/etc/fstab" "$DRAM_FSTAB"
cp "$DRAM_FSTAB" "$T/fstab.orig"
mkdir -p "$DRAM_ROOT/data"
setup() { # setup [--dry-run]: one run, output in $T/out.txt, exit status in RC
  : >"$CALLS"
  bash "$R/system/disks-setup.sh" "$@" </dev/null >"$T/out" 2>&1
  RC=$?
  sed "s/$(printf '\033')\[[0-9;]*m//g" "$T/out" >"$T/out.txt"
}
ours() { grep -c '^# dram disks-setup: ' "$DRAM_FSTAB"; }
# every line of the original that is not blank is still there, in its order, once this
# script's blocks (marker and entry) are taken out
others_kept() {
  awk '/^# dram disks-setup: / { skip = 2 } skip { skip--; next } NF' "$DRAM_FSTAB" >"$T/others"
  awk NF "$T/fstab.orig" | cmp -s - "$T/others"
}
# the original is the start of the new file, byte for byte: the blocks went at the end
appended() { head -c "$(wc -c <"$T/fstab.orig")" "$DRAM_FSTAB" | cmp -s - "$T/fstab.orig"; }
backups() { find "$T" -maxdepth 1 -name 'fstab.bak-*' | wc -l | tr -d ' '; }

# --- disks-setup.sh: the dry run changes nothing -----------------------------------------
filesystems "$B btrfs dram-bulk" "$K btrfs dram-backup"
setup --dry-run
expect_eq "dry run: exit 0" "$RC" 0
cmp -s "$DRAM_FSTAB" "$T/fstab.orig" && pass "dry run: fstab unchanged" || bad "dry run: fstab unchanged"
has "$T/out.txt" "+UUID=$B	/data/bulk	btrfs	rw,noatime,compress=zstd:1,ssd,discard=async,space_cache=v2,subvol=/@bulk,nofail,x-systemd.device-timeout=10s	0 0" && pass "dry run: the diff shows the /data/bulk line" || bad "dry run: the diff shows the /data/bulk line"
called "mount " && bad "dry run: nothing mounted" || pass "dry run: nothing mounted"
check "dry run: no btrbk.conf installed" '[ ! -e "$DRAM_ROOT/etc/btrbk/btrbk.conf" ]'

# --- the first run: four blocks, every other line kept ------------------------------------
setup
expect_eq "first run: exit 0" "$RC" 0
expect_eq "first run: four marked blocks" "$(ours)" 4
others_kept && pass "first run: every other fstab line is as it was" || bad "first run: every other fstab line is as it was"
appended && pass "first run: the blocks follow the original, which is unchanged byte for byte" || bad "first run: the blocks follow the original, which is unchanged byte for byte"
expect_eq "first run: one blank line between blocks, never two" "$(awk 'NF == 0 { b++; if (b > 1) n++; next } { b = 0 } END { print n + 0 }' "$DRAM_FSTAB")" 0
has "$DRAM_FSTAB" "UUID=$K	/backup	btrfs	rw,noatime,compress=zstd:3,ssd,discard=async,space_cache=v2,subvolid=5,nofail,x-systemd.device-timeout=10s	0 0" && pass "first run: /backup at the top level, zstd:3, nofail" || bad "first run: /backup at the top level, zstd:3, nofail"
has "$DRAM_FSTAB" "UUID=$SYS	/run/btrbk/dram-sys	btrfs	rw,noatime,compress=zstd:1,ssd,discard=async,space_cache=v2,subvolid=5,noauto,x-systemd.automount,x-systemd.idle-timeout=10min	0 0" && pass "first run: dram-sys's top level as an automount" || bad "first run: dram-sys's top level as an automount"
has "$DRAM_FSTAB" "/run/btrbk/dram-data" && pass "first run: dram-data's top level too" || bad "first run: dram-data's top level too"
expect_eq "first run: the old fstab kept once" "$(backups)" 1
called "systemctl daemon-reload" && pass "first run: daemon-reload" || bad "first run: daemon-reload"
called "mount /data/bulk" && called "mount /backup" && pass "first run: /data/bulk and /backup mounted" || bad "first run: /data/bulk and /backup mounted"
called 'systemctl start run-btrbk-dram\x2dsys.automount' && pass "first run: the automount started" || bad "first run: the automount started"
called "chown nobody:" && pass "first run: /data/bulk handed to the main user" || bad "first run: /data/bulk handed to the main user"
check "first run: /backup/cabin made" '[ -d "$DRAM_ROOT/backup/cabin" ]'
check "first run: the snapshot directory on each pool" '[ -d "$DRAM_ROOT/run/btrbk/dram-sys/btrbk_snapshots" ] && [ -d "$DRAM_ROOT/run/btrbk/dram-data/btrbk_snapshots" ]'
cmp -s "$R/system/btrbk/btrbk.conf" "$DRAM_ROOT/etc/btrbk/btrbk.conf" && pass "first run: btrbk.conf installed" || bad "first run: btrbk.conf installed"
cmp -s "$R/system/btrbk/btrbk-service.conf" "$DRAM_ROOT/etc/systemd/system/btrbk.service.d/dram.conf" && pass "first run: btrbk.service's drop-in installed" || bad "first run: btrbk.service's drop-in installed"
called "findmnt --verify --tab-file" && pass "first run: the new table is verified first" || bad "first run: the new table is verified first"

# --- the second run: nothing changes ------------------------------------------------------
cp "$DRAM_FSTAB" "$T/fstab.first"
printf '/data/bulk %s /@bulk\n/backup %s /\n' "$B" "$K" >"$MOUNTED"
UNITS_UP='run-btrbk-dram\x2dsys.automount run-btrbk-dram\x2ddata.automount'
setup
expect_eq "second run: exit 0" "$RC" 0
cmp -s "$DRAM_FSTAB" "$T/fstab.first" && pass "second run: fstab unchanged" || bad "second run: fstab unchanged"
expect_eq "second run: no second backup of fstab" "$(backups)" 1
called "daemon-reload" && bad "second run: no daemon-reload" || pass "second run: no daemon-reload"
called "mount /" && bad "second run: nothing mounted again" || pass "second run: nothing mounted again"
has "$T/out.txt" "/data/bulk is mounted from it" && pass "second run: says the disk is mounted" || bad "second run: says the disk is mounted"

# --- a stale line of ours is replaced where it stands --------------------------------------
B2=33333333-3333-3333-3333-333333333333
filesystems "$B2 btrfs dram-bulk" "$K btrfs dram-backup"
: >"$MOUNTED"
setup
expect_eq "stale: four blocks still" "$(ours)" 4
has "$DRAM_FSTAB" "UUID=$B2	/data/bulk" && pass "stale: the new UUID" || bad "stale: the new UUID"
has "$DRAM_FSTAB" "UUID=$B	" && bad "stale: the old UUID gone" || pass "stale: the old UUID gone"
expect_eq "stale: the line stays where it was" "$(grep -n '/data/bulk' "$DRAM_FSTAB" | cut -d: -f1)" "$(grep -n '/data/bulk' "$T/fstab.first" | cut -d: -f1)"
others_kept && pass "stale: every other line as it was" || bad "stale: every other line as it was"

# --- an absent disk keeps its line ----------------------------------------------------------
cp "$DRAM_FSTAB" "$T/fstab.before"
filesystems "$K btrfs dram-backup"
setup
expect_eq "absent: exit 0" "$RC" 0
cmp -s "$DRAM_FSTAB" "$T/fstab.before" && pass "absent: fstab unchanged, the bulk line kept" || bad "absent: fstab unchanged, the bulk line kept"
has "$T/out.txt" "no disk labelled dram-bulk: skipped" && pass "absent: a note says so" || bad "absent: a note says so"

# --- a label on two filesystems is skipped --------------------------------------------------
filesystems "$B btrfs dram-bulk" "$K btrfs dram-backup" "$B2 btrfs dram-backup"
setup
has "$T/out.txt" "2 btrfs filesystems carry the label dram-backup" && pass "two of a label: a warning" || bad "two of a label: a warning"
grep -q "UUID=$B2	/backup" "$DRAM_FSTAB" && bad "two of a label: /backup not moved to the copy" || pass "two of a label: /backup not moved to the copy"

# --- a mount point with a line of its own is left alone -------------------------------------
cp "$T/fstab.orig" "$DRAM_FSTAB"
printf '\nUUID=%s\t/data/bulk\tbtrfs\tdefaults,subvol=/@bulk\t0 0\n' "$B" >>"$DRAM_FSTAB"
cp "$DRAM_FSTAB" "$T/fstab.hand"
filesystems "$B btrfs dram-bulk" "$K btrfs dram-backup"
setup
has "$T/out.txt" "already mounts /data/bulk on a line of its own" && pass "a line of its own: a warning" || bad "a line of its own: a warning"
expect_eq "a line of its own: kept, and no second /data/bulk line" "$(grep -c '	/data/bulk	' "$DRAM_FSTAB")" 1
has "$DRAM_FSTAB" "defaults,subvol=/@bulk" && pass "a line of its own: unchanged" || bad "a line of its own: unchanged"
has "$DRAM_FSTAB" "# dram disks-setup: backup" && pass "a line of its own: the other disk still added" || bad "a line of its own: the other disk still added"

# --- findmnt --verify rejects the new table: nothing written -------------------------------
cp "$T/fstab.orig" "$DRAM_FSTAB"
VERIFY_FAIL_IF="dram-backup"
setup
VERIFY_FAIL_IF=""
expect_eq "verify fails: exit 1" "$RC" 1
cmp -s "$DRAM_FSTAB" "$T/fstab.orig" && pass "verify fails: fstab as it was" || bad "verify fails: fstab as it was"

# --- a host without the local-backup role: the disks, no btrbk ---------------------------------
rm -rf "${DRAM_ROOT:?}/etc"
cp "$T/fstab.orig" "$DRAM_FSTAB"
DRAM_HOST=lantern setup
expect_eq "no role: two blocks" "$(ours)" 2
has "$DRAM_FSTAB" "/run/btrbk/" && bad "no role: no top-level mounts" || pass "no role: no top-level mounts"
check "no role: no btrbk.conf" '[ ! -e "$DRAM_ROOT/etc/btrbk/btrbk.conf" ]'
filesystems
cp "$T/fstab.orig" "$DRAM_FSTAB"
DRAM_HOST=lantern setup
expect_eq "no role, no disks: exit 0" "$RC" 0
cmp -s "$DRAM_FSTAB" "$T/fstab.orig" && pass "no role, no disks: fstab untouched" || bad "no role, no disks: fstab untouched"

# --- sata-disk.sh: the dry run and its refusals ---------------------------------------------
# row <name> <type> <fstype> <label> <partlabel> <mountpoint> <serial>: one device of the disk
row() { printf '%s\t%s\t%s\t%s\t%s\t%s\t%s' "$@"; }
# disk <row>...: the disk first, then its partitions
disk() { printf '%s\n' "$@" >"$LSBLK_DISK"; }
lay() { # lay <args>...: one sata-disk.sh run
  : >"$CALLS"
  bash "$R/system/sata-disk.sh" "$@" </dev/null >"$T/out" 2>&1
  RC=$?
  sed "s/$(printf '\033')\[[0-9;]*m//g" "$T/out" >"$T/out.txt"
}
D=/dev/sdz
blank="$(row "$D" disk "" "" "" "" SER1)"
disk "$blank"
lay --role backup --disk "$D" --dry-run
expect_eq "blank disk, dry run: exit 0" "$RC" 0
has "$T/out.txt" "start=1MiB, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4, name=dram-backup" && pass "blank disk: one Linux partition named dram-backup from 1 MiB" || bad "blank disk: one Linux partition named dram-backup from 1 MiB"
has "$T/out.txt" "mkfs.btrfs -f -L dram-backup" && pass "blank disk: btrfs labelled dram-backup" || bad "blank disk: btrfs labelled dram-backup"
has "$T/out.txt" "mkdir -m 700 /run/dram-sata.XXXXXX/cabin" && pass "blank disk: the host's directory, 0700" || bad "blank disk: the host's directory, 0700"
called "sfdisk" && bad "blank disk, dry run: sfdisk never runs" || pass "blank disk, dry run: sfdisk never runs"
lay --role bulk --disk "$D" --dry-run
has "$T/out.txt" "btrfs subvolume create /run/dram-sata.XXXXXX/@bulk" && pass "bulk: the @bulk subvolume" || bad "bulk: the @bulk subvolume"
refused() { # refused <what> <its message> <rows>...: a dry run that must stop, and why
  local what="$1" why="$2"
  shift 2
  disk "$@"
  lay --role bulk --disk "$D" --dry-run
  if [ "$RC" -eq 1 ] && has "$T/out.txt" "$why" && ! has "$T/out.txt" "sfdisk --wipe"; then pass "refused: $what"; else bad "refused: $what" "exit $RC: $(tail -1 "$T/out.txt")"; fi
}
refused "a mounted partition" "has something mounted (/mnt/x)" "$blank" "$(row "${D}1" part ext4 "" "" /mnt/x "")"
refused "a partition in use (LUKS open)" "is in use (crypt on it)" "$blank" "$(row "${D}1" part crypto_LUKS "" "" "" "")" "$(row /dev/mapper/x crypt ext4 "" "" "" "")"
refused "a dram-* filesystem label" "carries the label(s) dram-bulk" "$blank" "$(row "${D}1" part btrfs dram-bulk "" "" "")"
refused "a dram-* partition label" "carries the label(s) dram-backup" "$blank" "$(row "${D}1" part "" "" dram-backup "" "")"
refused "an ESP label" "carries the label(s) ESP" "$blank" "$(row "${D}1" part vfat ESP ESP "" "")"
refused "Windows' ESP label" "carries the label(s) WIN-ESP" "$blank" "$(row "${D}1" part vfat WIN-ESP "" "" "")"
refused "NTFS" "holds ntfs" "$blank" "$(row "${D}1" part ntfs Data "" "" "")"
EFI_SOURCE="${D}1"
refused "Arch's ESP" "holds Arch's ESP (/dev/sdz1 at /efi)" "$blank" "$(row "${D}1" part vfat BOOT "" "" "")"
EFI_SOURCE=""
refused "a partition, not a disk" "is a part, not a whole disk" "$(row "${D}1" part "" "" "" "" "")"
lay --role spare --disk "$D" --dry-run
expect_eq "an unknown role: exit 2" "$RC" 2
lay --role bulk --dry-run
expect_eq "no --disk: exit 2" "$RC" 2

# --- the doctor's backup section ---------------------------------------------------------------
export HOME="$T/home"
mkdir -p "$HOME"
# shellcheck source=/dev/null
. "$SRC/dotfiles/.local/bin/dram" || {
  echo "FAIL dotfiles/.local/bin/dram does not source"
  exit 1
}
# shellcheck disable=SC2034 # dram's settings, read by its functions
REPO="$R" HOST=cabin D_BRIEF=0
export DRAM_BTRBK_CONF="$T/btrbk.conf" DRAM_BACKUP_MNT="$T/backup" DRAM_BULK_MNT=/data/bulk
sed "s|/backup/cabin|$T/backup/cabin|" "$SRC/system/btrbk/btrbk.conf" >"$DRAM_BTRBK_CONF"
mkdir -p "$T/backup/cabin"
day() { python3 -I -c 'import datetime, sys; print((datetime.date.today() - datetime.timedelta(days=int(sys.argv[1]))).strftime("%Y%m%d"))' "$1"; }
for s in "home.$(day 0)T0000" "home.$(day 1)T0000" "sbctl.$(day 1)T0002" "sbctl.$(day 1)T0002_1" "emulation.$(day 5)T0000"; do
  mkdir "$T/backup/cabin/$s"
done
UNITS_UP="btrbk.timer"
printf 'Result=success\nLastTriggerUSec=@%s\n' "$(($(date +%s) - 3600))" >"$SYSTEMCTL_SHOW"
# shellcheck disable=SC2016 # the fstab under test, read by the findmnt stand-in
printf 'UUID=%s\t%s\tbtrfs\tdefaults\t0 0\nUUID=%s\t/data/bulk\tbtrfs\tdefaults\t0 0\n' "$K" "$T/backup" "$B" >"$DRAM_FSTAB"
printf '%s %s /\n' "$T/backup" "$K" >"$MOUNTED"
printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/sdz1 100 90 10 90%% /backup\n' >"$DF_OUT"
D_WARN=0
doctor_backup_local >"$T/doc" 2>&1
sed "s/$(printf '\033')\[[0-9;]*m//g" "$T/doc" >"$T/doc.txt"
has "$T/doc.txt" "home: newest backup in $T/backup/cabin from $(day 0)" && pass "doctor: a fresh backup is ok" || bad "doctor: a fresh backup is ok"
has "$T/doc.txt" "sbctl: newest backup in $T/backup/cabin from $(day 1)" && pass "doctor: a numbered second backup of a day reads too" || bad "doctor: a numbered second backup of a day reads too"
has "$T/doc.txt" "the newest backup of emulation in $T/backup/cabin is 5 days old" && pass "doctor: a backup older than 2 days warns" || bad "doctor: a backup older than 2 days warns"
has "$T/doc.txt" "no backup of recordings in $T/backup/cabin yet" && pass "doctor: a source with no backup warns" || bad "doctor: a source with no backup warns"
has "$T/doc.txt" "$T/backup has 10 % free" && pass "doctor: below 15 % free warns" || bad "doctor: below 15 % free warns"
has "$T/doc.txt" "/data/bulk is not mounted" && pass "doctor: an unmounted disk warns" || bad "doctor: an unmounted disk warns"
expect_eq "doctor: four warnings" "$D_WARN" 4
UNITS_UP="" D_WARN=0
printf 'Result=exit-code\nLastTriggerUSec=@%s\n' "$(($(date +%s) - 4 * 86400))" >"$SYSTEMCTL_SHOW"
doctor_backup_local >"$T/doc" 2>&1
sed "s/$(printf '\033')\[[0-9;]*m//g" "$T/doc" >"$T/doc.txt"
has "$T/doc.txt" "btrbk.timer is not enabled" && pass "doctor: a timer that is off warns" || bad "doctor: a timer that is off warns"
has "$T/doc.txt" "btrbk.service's last run ended in exit-code" && pass "doctor: a failed run warns" || bad "doctor: a failed run warns"
has "$T/doc.txt" "btrbk.timer last fired 4 days ago" && pass "doctor: a timer that has not fired warns" || bad "doctor: a timer that has not fired warns"
# shellcheck disable=SC2034 # read by doctor_backup_local
HOST=lantern D_WARN=0
: >"$CALLS"
printf 'UUID=%s\t/data/bulk\tbtrfs\tdefaults\t0 0\n' "$B" >"$DRAM_FSTAB"
printf '/data/bulk %s /@bulk\n' "$B" >"$MOUNTED"
printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/sdy1 100 40 60 40%% /data/bulk\n' >"$DF_OUT"
doctor_backup_local >"$T/doc" 2>&1
expect_eq "doctor, no role: only the mounts, and nothing to warn" "$D_WARN" 0
called "btrbk.timer" && bad "doctor, no role: btrbk not asked about" || pass "doctor, no role: btrbk not asked about"

if [ "$FAILS" -eq 0 ]; then
  echo "sata-disks: all checks passed"
  exit 0
fi
echo "sata-disks: $FAILS check(s) failed"
exit 1
