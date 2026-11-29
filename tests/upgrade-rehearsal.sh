#!/usr/bin/env bash
# usage: upgrade-rehearsal.sh [--host NAME] [--date YYYY-MM-DD] [--keep] [--dry-run] [--accel tcg|kvm]
#
# Rehearses today's upgrade on a copy of a host before the host meets it (tests/README.md):
# a replica VM with the host's recorded packages (inventory/<host>/packages/versions.lock,
# its `pacman -Q` at its last harvest), then what `dram update` does at the system level,
# then a boot of the result. On cabin under KVM, where [dram]'s real packages are.
#
# The replica is a fresh install by install/arch-install.sh from the repos of one day of
# the Arch Linux Archive (tests/install-vm-auto.sh, with the Archive as its mirror), so its
# packages only ever move forward, as the host's did. tests/upgrade-rehearsal-guest.sh then
# gives it the record: that day's versions, the recorded version from the Archive's
# packages where that day has another, [dram] as /srv/dram has it (served on QEMU's own
# network, never further), the host's pacman.conf, and the snapper, UKI and Secure Boot
# setup the host's upgrades run through. A name it cannot place is listed, not fatal. The
# replica stays for the next run of the same record and day (VM_DIR/rehearsal/<host>-<day>;
# a newer one replaces it) and each rehearsal runs on an overlay of it: the keyring as
# dram update decides, pacman -Syu against today's mirrors and [dram], a reboot, and the
# checks: up to multi-user, the kernel booted is linux's, each kernel's UKI newer than the
# kernel, Secure Boot as before, and sbctl verify, pacman -Qk, pacman -Dk and the failed
# units against the boot before. One screen gives the verdict: the upgrade resolves,
# blocks (pacman's reason) or breaks boot. Under KVM, estimated on 2026-11-28 for cabin's
# record: the replica once, 15 to 40 minutes, most of it 7 GiB from the Archive, and 25 to
# 35 GiB of disk; each rehearsal 10 to 20 minutes, 5 GiB from the mirrors, and 15 to 20 GiB
# for its overlay until the run ends. It proves packages and boot, not the desktop: the
# guest has no NVIDIA card, and neither gamescope nor Hyprland runs in it (T4).
#
#   --host NAME     whose record to rehearse: cabin (default), lantern, any metal host
#                   with one
#   --date DAY      the Archive day to start from (default: the day the record matches
#                   best, searched from the day it was last committed)
#   --keep          keep this run's disk, an overlay on the replica, for a look
#   --dry-run       print the plan and the record against today's repos; start nothing
#   --accel A       tcg or kvm (default: kvm where /dev/kvm opens, tcg elsewhere)
#   -h, --help      this text
#
# env:    DRAM_VM_DIR    VM_DIR instead of /data/vm/bench (cabin) or ~/vm-bench (the Mac)
#         DRAM_REPO_DIR  the [dram] repo to serve (default /srv/dram)
#         DRAM_ARCHIVE   the Archive (default https://archive.archlinux.org)
# needs:  Linux with qemu-base, edk2-ovmf and swtpm (the sysadmin role), openssh, curl,
#         bsdtar, GNU tar and timeout, python3 3.14; the Archive and the mirrors; 127.0.0.1
#         ports 2225 and 8003 free. --dry-run: python3 3.14 and the network, on the Mac too
# exit:   0 the upgrade resolves and boots, and every check is clean · 1 no verdict: a tool,
#         the network, the replica or the run failed · 2 bad usage · 3 it resolves and boots,
#         and a check or a pacman hook failed · 4 it blocks · 5 it breaks boot
# see:    tests/README.md, docs/records/handbook/04-update-version-rollback.md,
#         tests/upgrade-rehearsal-guest.sh

# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=tests/lib/vm-host.sh
. "$REPO/tests/lib/vm-host.sh"
# shellcheck source=install/lib/roles.sh
. "$REPO/install/lib/roles.sh"
usage() {
  [ -z "${1:-}" ] || echo "upgrade-rehearsal: $1" >&2
  sed -n '2s/^# \{0,1\}//p' "$0" >&2
  exit 2
}
HOST=cabin DAY="" KEEP=0 DRY=0 ACCEL=""
while [ $# -gt 0 ]; do
  case "$1" in
    --host)
      [ $# -ge 2 ] && [[ $2 =~ ^[a-z][a-z0-9-]*$ ]] || usage
      HOST="$2"
      shift
      ;;
    --date)
      [ $# -ge 2 ] && [[ $2 =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || usage
      DAY="$2"
      shift
      ;;
    --keep) KEEP=1 ;;
    --dry-run) DRY=1 ;;
    --accel)
      [ $# -ge 2 ] && vm_accel_ok "$2" || usage
      ACCEL="$2"
      shift
      ;;
    -h | --help)
      sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *) usage ;;
  esac
  shift
done
RECORD="$REPO/inventory/$HOST/packages/versions.lock"
EXPLICIT="$REPO/inventory/$HOST/packages/explicit.txt"
PACCONF="$REPO/inventory/$HOST/etc/pacman.conf"
[ -f "$RECORD" ] && [ -f "$EXPLICIT" ] && [ -f "$PACCONF" ] || usage "no record of $HOST: inventory/$HOST/ needs packages/versions.lock, packages/explicit.txt and etc/pacman.conf"
[ -f "$REPO/modules/hosts/$HOST.nix" ] && [ "$(host_form "$REPO" "$HOST")" = metal ] \
  || usage "$HOST is not a metal host (modules/hosts/$HOST.nix): a WSL clone boots no kernel of its own"

set -uo pipefail
vm_host_init "$ACCEL" 4096 || exit 1
DRAM_DIR="${DRAM_REPO_DIR:-/srv/dram}"
ARCHIVE="${DRAM_ARCHIVE:-https://archive.archlinux.org}"
ARCHIVE="${ARCHIVE%/}"
MIRROR="$(sed -n 's|^Server = \(.*\)/\$repo/os/\$arch$|\1|p' "$REPO/install/mirrorlist" | head -1)"
PLANNER="$REPO/tests/lib/rehearsal-plan.py"
FPR="$(sed -n 's/^EXPECTED_FPR=\([0-9A-F]\{40\}\)$/\1/p' "$REPO/system/pacman-dram-repo.sh")"
SSH_PORT=2225 HTTP_PORT=8003
DISK_GIB=160 SYS_GIB=120 # sparse: the replica writes 25 to 35 GiB of it
FORMAT=1                 # the way a replica is made; a new number rebuilds the old ones
if [ "$VM_ACCEL" = kvm ]; then
  BOOT_LIMIT=600 INSTALL_LIMIT=3600 BUILD_LIMIT=14400 UPGRADE_LIMIT=7200
else
  BOOT_LIMIT=1800 INSTALL_LIMIT=7200 BUILD_LIMIT=28800 UPGRADE_LIMIT=14400
fi
REH="$VM_DIR/rehearsal"
VM="" HTTP="" SOCK="" RUN="" TMPD="" BOOT_WHY="" BOOT_SECS=0
log() { echo "rehearsal: $(date +%T) $*"; }
die() {
  echo "rehearsal: no verdict — $*" >&2
  exit 1
}
sum256() { { sha256sum "$@" 2>/dev/null || shasum -a 256 "$@"; } | cut -d' ' -f1 | paste -sd- -; }
port_busy() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }
cleanup() {
  if [ -n "$VM" ] && kill "$VM" 2>/dev/null; then wait "$VM" 2>/dev/null; fi
  [ -z "$SOCK" ] || pkill -f "$SOCK" 2>/dev/null
  [ -z "$HTTP" ] || kill "$HTTP" 2>/dev/null
  [ -z "$RUN" ] || [ "$KEEP" = 1 ] || rm -f "$RUN/disk.qcow2"
  [ -z "$TMPD" ] || rm -rf "$TMPD"
}
trap cleanup EXIT
[ -n "$FPR" ] && [ -n "$MIRROR" ] || die "no [dram] key pin in system/pacman-dram-repo.sh, or no Server in install/mirrorlist"

# --- the plan -------------------------------------------------------------------------------
curl -fsSI -m 30 -o /dev/null "$ARCHIVE/repos/" || die "the Archive does not answer from here: $ARCHIVE (DRAM_ARCHIVE names another)"
TMPD="$(mktemp -d "${TMPDIR:-/tmp}/rehearsal.XXXXXX")" || die "mktemp"
if [ -z "$DAY" ]; then
  hint="$(git -C "$REPO" log -1 --format=%cs --follow --diff-filter=AM -- "inventory/$HOST/packages/versions.lock" 2>/dev/null)"
  [ -n "$hint" ] || hint="$(date +%F)"
  log "the Archive day $HOST's record matches best, searched from $hint (its last commit)"
  line="$(python3 -I "$PLANNER" match --record "$RECORD" --around "$hint" --archive "$ARCHIVE")" || die "no Archive day matches the record"
  DAY="${line%% *}"
fi
BASE="$REH/$HOST-$DAY"
STAMP="format=$FORMAT host=$HOST day=$DAY record=$(sum256 "$RECORD" "$EXPLICIT" "$PACCONF") key=$FPR"
bash "$REPO/tests/host-packages-container.sh" --list "$HOST" | sed -n 's/^  //p' >"$TMPD/declared.txt" \
  || die "tests/host-packages-container.sh --list $HOST failed: no declared set"
dram_db=()
if [ -r "$DRAM_DIR/dram.db" ]; then
  dram_db=(--dram-db "$DRAM_DIR/dram.db")
elif [ "$DRY" = 0 ]; then
  die "no [dram] repo at $DRAM_DIR (DRAM_REPO_DIR names another): dram pkgs publish makes it on the builder"
fi
# prepare_plan <dir>: the planner's lists, and what the guest reads beside them
prepare_plan() {
  python3 -I "$PLANNER" plan --record "$RECORD" --day "$DAY" --out "$1" --explicit "$EXPLICIT" \
    --declared "$TMPD/declared.txt" --archive "$ARCHIVE" --mirror "$MIRROR" ${dram_db[@]+"${dram_db[@]}"} \
    || die "no plan for $HOST at $DAY"
  cp "$PACCONF" "$1/pacman.conf" && cp "$REPO/keys/dram-repo.asc" "$1/dram-repo.asc" \
    && cp "$REPO/tests/upgrade-rehearsal-guest.sh" "$1/guest.sh" && cp "$REPO/install/mirrorlist" "$1/mirrorlist" \
    || die "cannot write the plan into $1"
}
echo
prepare_plan "$TMPD/plan"
echo
if [ -f "$BASE/stamp" ] && [ "$(cat "$BASE/stamp")" = "$STAMP" ]; then
  have="the replica exists ($BASE/replica.qcow2): straight to the upgrade"
else
  have="the replica is made first, once for this record and day ($BASE)"
fi
if [ "$DRY" = 1 ]; then
  [ "${#dram_db[@]}" -gt 0 ] || echo "(no [dram] repo at $DRAM_DIR: [dram] is left out of this plan)"
  cat <<EOF
the run, $(vm_banner):
  1. $have
  2. boot 1 on an overlay of it: the failed units, pacman -Qk and -Dk, Secure Boot, as they are
  3. the keyring as dram update decides it, then pacman -Syu against today's mirrors and [dram]
  4. boot 2: the system up, the kernel and its UKI, Secure Boot, then the checks against boot 1
  5. the verdict: resolves, blocks or breaks boot; the run's disk goes unless --keep
under KVM, estimated: the replica 15 to 40 min and 25 to 35 GiB, each rehearsal 10 to 20 min and 15 to 20 GiB
dry run: nothing started
EOF
  exit 0
fi

# --- the VM's tools -------------------------------------------------------------------------
[ "$(uname -s)" = Linux ] || die "the rehearsal runs on Linux (cabin); here only --dry-run"
vm_need qemu-system-x86_64 qemu-img swtpm ssh ssh-keygen curl bsdtar tar timeout python3 || die "a tool is missing"
for p in "$SSH_PORT" "$HTTP_PORT"; do
  port_busy "$p" && die "127.0.0.1:$p is taken: another rehearsal, or another test's VM"
done
vm_workdir "$REH" || exit 1
KEY="$REH/id_ed25519"
ASKPASS="$REH/askpass"
[ -f "$KEY" ] || ssh-keygen -q -t ed25519 -N '' -C upgrade-rehearsal -f "$KEY" || die "ssh-keygen"
printf '#!/bin/sh\necho test\n' >"$ASKPASS" && chmod 700 "$ASKPASS" || die "cannot write $ASKPASS"
SSH_OPTS=(-F /dev/null -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR
  -o ConnectTimeout=10 -o ServerAliveInterval=30 -o ServerAliveCountMax=10 -p "$SSH_PORT")
vm_ssh() { ssh "${SSH_OPTS[@]}" -o BatchMode=yes -o IdentitiesOnly=yes -i "$KEY" pj@127.0.0.1 "$@"; }

# the files the guest reads over QEMU's network: the installer's two, and /srv/dram as it is
WWW="$REH/www"
rm -rf "$WWW" && mkdir -p "$WWW" && ln -s "$DRAM_DIR" "$WWW/dram" || die "cannot make $WWW"
python3 -I -m http.server "$HTTP_PORT" --bind 127.0.0.1 --directory "$WWW" >"$REH/http.log" 2>&1 &
HTTP=$!
for _ in 1 2 3 4 5; do
  sleep 1
  curl -fsS -o /dev/null "http://127.0.0.1:$HTTP_PORT/dram/dram.db" 2>/dev/null && break
done
curl -fsS -o /dev/null "http://127.0.0.1:$HTTP_PORT/dram/dram.db" || die "the http server on 127.0.0.1:$HTTP_PORT does not serve $DRAM_DIR ($REH/http.log)"

vm_kill() {
  if [ -n "$VM" ] && kill "$VM" 2>/dev/null; then wait "$VM" 2>/dev/null; fi
  VM=""
  [ -z "$SOCK" ] || pkill -f "$SOCK" 2>/dev/null
}
# vm_boot <disk> <vars> <tpm-dir> <serial-log>: the replica's firmware (Secure Boot, in Setup
# Mode until the replica enrolls its keys) and a TPM; 0 once sshd answers, else BOOT_WHY says
# why. The QEMU line is kept beside the log, to boot a kept disk again by hand.
vm_boot() {
  local t=0 why start
  local -a qemu
  SOCK="$3.sock"
  pkill -f "$SOCK" 2>/dev/null
  rm -f "$SOCK" "$4"
  swtpm socket --tpm2 --tpmstate "dir=$3" --ctrl "type=unixio,path=$SOCK" --daemon || {
    BOOT_WHY="swtpm did not start"
    return 1
  }
  # shellcheck disable=SC2054 # QEMU's options are comma-separated
  qemu=(qemu-system-x86_64 -name dram-rehearsal -machine q35,smm=on "${VM_QEMU_ACCEL[@]}" -smp "$VM_SMP" -m "$VM_MEM"
    "${VM_FW_SECURE_ARGS[@]}"
    -drive "if=pflash,format=raw,readonly=on,file=$VM_FW_SECURE" -drive "if=pflash,format=raw,file=$2"
    -drive "file=$1,if=none,id=d0,discard=unmap" -device "virtio-blk-pci,drive=d0,serial=VMTEST1"
    -chardev "socket,id=chrtpm,path=$SOCK" -tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis,tpmdev=tpm0
    -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$SSH_PORT-:22" -device virtio-net-pci,netdev=n0
    -display none -no-reboot -serial "file:$4")
  printf '%q ' "${qemu[@]}" >"${4%.log}.qemu"
  "${qemu[@]}" 2>"${4%.log}.err" &
  VM=$!
  start="$(date +%s)"
  until grep -aq 'login:' "$4" 2>/dev/null; do
    kill -0 "$VM" 2>/dev/null || {
      BOOT_WHY="the VM stopped while booting$(head -c 300 "${4%.log}.err" 2>/dev/null | tr '\n' ' ' | sed 's/^./: &/')"
      VM=""
      pkill -f "$SOCK" 2>/dev/null
      return 1
    }
    if why="$(grep -a -m1 -oE 'Kernel panic[^[:cntrl:]]*|You are in emergency mode|Cannot open access to console|Security [Vv]iolation|Failed to mount /sysroot' "$4" 2>/dev/null)"; then
      BOOT_WHY="$why"
      vm_kill
      return 1
    fi
    [ "$t" -lt "$BOOT_LIMIT" ] || {
      BOOT_WHY="no login prompt within $((BOOT_LIMIT / 60)) min"
      vm_kill
      return 1
    }
    sleep 5
    t=$((t + 5))
  done
  BOOT_SECS=$(($(date +%s) - start))
  # the login prompt can come before sshd listens: a refused key is an answer, a reset is not
  for t in $(seq 60); do
    why="$(vm_ssh true 2>&1)" && return 0
    case "$why" in *"Permission denied"*) return 0 ;; esac
    kill -0 "$VM" 2>/dev/null || break
    sleep 5
  done
  BOOT_WHY="a login prompt after ${BOOT_SECS} s, but sshd does not answer"
  vm_kill
  return 1
}
# vm_login <log>: the key, or on a fresh install the test password once, which puts the key
# in and lets pj sudo without a password from then on
vm_login() {
  local pub
  vm_ssh true >/dev/null 2>&1 && return 0
  pub="$(cat "$KEY.pub")" || return 1
  # the remote bash reads the script from stdin and takes the public key as its $1
  SSH_ASKPASS="$ASKPASS" SSH_ASKPASS_REQUIRE=force ssh "${SSH_OPTS[@]}" -o PubkeyAuthentication=no \
    -o PreferredAuthentications=password,keyboard-interactive -o NumberOfPasswordPrompts=1 \
    pj@127.0.0.1 "bash -s $(printf '%q' "$pub")" >"$1" 2>&1 <<'EOF'
set -e
umask 077
mkdir -p ~/.ssh
printf '%s\n' "$1" >>~/.ssh/authorized_keys
printf 'test\n' | sudo -S -p '' sh -c 'echo "pj ALL=(ALL:ALL) NOPASSWD: ALL" >/etc/sudoers.d/90-rehearsal && chmod 440 /etc/sudoers.d/90-rehearsal'
EOF
  vm_ssh 'sudo -n true' >>"$1" 2>&1
}
# vm_halt: a clean poweroff, then whatever is left is stopped
vm_halt() {
  timeout --foreground 60 ssh "${SSH_OPTS[@]}" -o BatchMode=yes -o IdentitiesOnly=yes -i "$KEY" pj@127.0.0.1 'sudo -n systemctl poweroff' >/dev/null 2>&1
  for _ in $(seq 60); do
    kill -0 "$VM" 2>/dev/null || break
    sleep 2
  done
  vm_kill
}
# send_plan <dir>: /root/rehearsal in the VM becomes a copy of <dir>
send_plan() {
  tar -C "$1" -cf - . | vm_ssh 'sudo -n sh -c "rm -rf /root/rehearsal && mkdir -m 700 /root/rehearsal && tar -x -C /root/rehearsal"'
}
# guest <seconds> <log> <step> [args]: a step of tests/upgrade-rehearsal-guest.sh in the VM as
# root; everything into <log>, its progress lines on the terminal; its exit, 124 on the timeout
guest() {
  local limit="$1" logf="$2" cmd
  shift 2
  cmd="sudo -n bash /root/rehearsal/guest.sh$(printf ' %q' "$@")"
  timeout --foreground "$limit" ssh "${SSH_OPTS[@]}" -o BatchMode=yes -o IdentitiesOnly=yes -i "$KEY" pj@127.0.0.1 "$cmd" 2>&1 \
    | tee "$logf" | grep --line-buffered -E '^(==> |== |\[x\] |\[!\] |FAIL )'
  return "${PIPESTATUS[0]}"
}
# field <log> <name>: the values of the guest's "== <name>: <value>" lines
field() { sed -n "s/^== $2: //p" "$1" 2>/dev/null; }

# --- the replica, once per record and day ------------------------------------------------------
build_replica() {
  local uuid append rc
  # shellcheck source=install/iso.pin
  . "$REPO/install/iso.pin"
  local iso="$VM_DIR/iso/archlinux-$VERSION-x86_64.iso"
  log "making the replica of $HOST at $DAY in $BASE; an older replica of $HOST goes"
  rm -rf "$REH/$HOST"-[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]
  vm_workdir "$BASE/kernel" || exit 1
  bash "$REPO/install/get-iso.sh" "$(dirname "$iso")" >/dev/null || die "the ISO is not verified (install/get-iso.sh)"
  bsdtar -xf "$iso" -C "$BASE/kernel" arch/boot/x86_64/vmlinuz-linux arch/boot/x86_64/initramfs-linux.img || die "cannot extract the ISO's kernel"
  uuid="$(bsdtar -xOf "$iso" loader/entries/01-archiso-linux.conf | sed -n 's/.*archisosearchuuid=\([^ ]*\).*/\1/p')"
  [ -n "$uuid" ] || die "no archisosearchuuid in the ISO"
  # the installer's mirror is the Archive's day: the tarball's install/mirrorlist is
  # replaced by a later member of the same name, which tar extracts over the first
  cp "$REPO/tests/install-vm-auto.sh" "$WWW/vm-auto.sh" && vm_tar_repo "$REPO" "$WWW/dotfiles.tar" || die "tar"
  mkdir -p "$BASE/mirror/install"
  # shellcheck disable=SC2016 # $repo and $arch are pacman's
  printf 'Server = %s/repos/%s/$repo/os/$arch\n' "$ARCHIVE" "$(printf '%s' "$DAY" | tr - /)" >"$BASE/mirror/install/mirrorlist"
  tar -rf "$WWW/dotfiles.tar" -C "$BASE/mirror" ./install/mirrorlist || die "tar -r"
  qemu-img create -q -f qcow2 "$BASE/replica.qcow2" "${DISK_GIB}G" || die "qemu-img"
  cp "$VM_FW_VARS" "$BASE/install-vars.fd" || die "no $VM_FW_VARS"
  append="archisobasedir=arch archisosearchuuid=$uuid script=http://10.0.2.2:$HTTP_PORT/vm-auto.sh console=ttyS0,115200"
  append="$append dram.preset=vm-test dram.disk=/dev/disk/by-id/virtio-VMTEST1 dram.host=vmtest dram.roles=sysadmin dram.wipe=VMTEST1 dram.sys-gib=$SYS_GIB"
  log "installing from the Archive of $DAY, unattended — tail -f $BASE/install.log"
  timeout --foreground "$INSTALL_LIMIT" qemu-system-x86_64 -name dram-rehearsal-install -machine q35 "${VM_QEMU_ACCEL[@]}" -smp "$VM_SMP" -m "$VM_MEM" \
    -drive "if=pflash,format=raw,readonly=on,file=$VM_FW_CODE" -drive "if=pflash,format=raw,file=$BASE/install-vars.fd" \
    -drive "file=$BASE/replica.qcow2,if=none,id=d0,discard=unmap" -device "virtio-blk-pci,drive=d0,serial=VMTEST1" \
    -cdrom "$iso" -kernel "$BASE/kernel/arch/boot/x86_64/vmlinuz-linux" -initrd "$BASE/kernel/arch/boot/x86_64/initramfs-linux.img" \
    -append "$append" -netdev user,id=n0 -device virtio-net-pci,netdev=n0 -display none -no-reboot -serial "file:$BASE/install.log"
  rc=$?
  [ "$rc" -ne 124 ] || die "the install did not end within $((INSTALL_LIMIT / 60)) min — $BASE/install.log"
  [ "$rc" -eq 0 ] || die "qemu (install) exited $rc — $BASE/install.log"
  grep -aq '== vm-auto: DONE' "$BASE/install.log" || die "the install did not finish — $BASE/install.log"
  rm -f "$WWW/vm-auto.sh" "$WWW/dotfiles.tar"

  cp "$VM_FW_VARS" "$BASE/vars.fd" && rm -rf "$BASE/tpm" && mkdir -p "$BASE/tpm" || die "cannot write $BASE"
  log "boot 0: the fresh install, its firmware in Setup Mode — tail -f $BASE/boot-build.log"
  vm_boot "$BASE/replica.qcow2" "$BASE/vars.fd" "$BASE/tpm" "$BASE/boot-build.log" || die "the fresh install does not boot: $BOOT_WHY — $BASE/boot-build.log"
  vm_login "$BASE/login.log" || die "no login with the test password and then the key — $BASE/login.log"
  send_plan "$1" || die "cannot copy the plan into the VM"
  log "the record into the replica — tail -f $BASE/build.log"
  guest "$BUILD_LIMIT" "$BASE/build.log" replica --dram-url "http://10.0.2.2:$HTTP_PORT/dram" --fpr "$FPR" --archive "$ARCHIVE"
  rc=$?
  [ "$rc" -eq 0 ] || die "the record did not go into the replica (exit $rc) — $BASE/build.log"
  grep -E '^== (replica|kept|missing|deferred): ' "$BASE/build.log" >"$BASE/replica.txt"
  vm_halt
  log "the finished replica's own boot, Secure Boot enforcing where the record has sbctl"
  vm_boot "$BASE/replica.qcow2" "$BASE/vars.fd" "$BASE/tpm" "$BASE/boot-verify.log" || die "the replica does not boot at $DAY: $BOOT_WHY — $BASE/boot-verify.log"
  vm_halt
  printf '%s\n' "$STAMP" >"$BASE/stamp"
}

if [ ! -f "$BASE/stamp" ] || [ "$(cat "$BASE/stamp")" != "$STAMP" ]; then
  build_replica "$TMPD/plan"
else
  log "$have"
fi

# --- the rehearsal, on an overlay -----------------------------------------------------------
RUN="$BASE/run-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$RUN" && cp -R "$TMPD/plan" "$RUN/plan" || die "cannot write $RUN"
qemu-img create -q -f qcow2 -b "$BASE/replica.qcow2" -F qcow2 "$RUN/disk.qcow2" || die "qemu-img overlay"
cp "$BASE/vars.fd" "$RUN/vars.fd" && cp -R "$BASE/tpm" "$RUN/tpm" || die "cannot copy the firmware variables and the TPM"
log "boot 1: the replica as recorded — $(vm_banner)"
vm_boot "$RUN/disk.qcow2" "$RUN/vars.fd" "$RUN/tpm" "$RUN/boot-before.log" || die "the replica does not boot: $BOOT_WHY — $RUN/boot-before.log"
vm_login "$RUN/login.log" || die "no login — $RUN/login.log"
send_plan "$RUN/plan" || die "cannot copy the plan into the VM"
guest 900 "$RUN/baseline.log" baseline || die "the baseline failed — $RUN/baseline.log"
log "the upgrade: the keyring, then pacman -Syu against today's mirrors and [dram] — tail -f $RUN/upgrade.log"
guest "$UPGRADE_LIMIT" "$RUN/upgrade.log" upgrade
urc=$?
vm_ssh 'sudo -n cat /var/lib/dram-rehearsal/run/pkgs.before' >"$RUN/pkgs.before" 2>/dev/null
vm_halt
crc="" boot2=""
if [ "$urc" -eq 0 ]; then
  log "boot 2: after the upgrade — tail -f $RUN/boot-after.log"
  if vm_boot "$RUN/disk.qcow2" "$RUN/vars.fd" "$RUN/tpm" "$RUN/boot-after.log"; then
    boot2="a login prompt after $BOOT_SECS s"
    if vm_login "$RUN/login.log"; then
      guest 900 "$RUN/check.log" check
      crc=$?
      vm_ssh 'sudo -n cat /var/lib/dram-rehearsal/run/pkgs.after' >"$RUN/pkgs.after" 2>/dev/null
    else
      crc=1
    fi
    vm_halt
  else
    boot2="$BOOT_WHY"
  fi
fi

# --- the verdict ----------------------------------------------------------------------------
show() { # show <label> <text>...: each line of the texts, the label before the first only
  local label="$1" l
  shift
  while IFS= read -r l; do
    [ -n "$l" ] || continue
    printf '  %-9s %s\n' "$label" "$l"
    label=""
  done < <(printf '%s\n' "$@")
}
echo
echo "== the upgrade rehearsal of $HOST: its record at the Archive of $DAY, then today's repos and [dram] ($VM_ACCEL)"
show replica "$(sed 's/^== replica: //; s/^== \(kept\|missing\|deferred\): /\1: /' "$BASE/replica.txt")"
show keyring "$(field "$RUN/upgrade.log" keyring)"
code=1 summary=""
case "$urc" in
  0)
    moved=""
    [ -s "$RUN/pkgs.before" ] && [ -s "$RUN/pkgs.after" ] && moved="$(python3 -I "$PLANNER" moved --before "$RUN/pkgs.before" --after "$RUN/pkgs.after")"
    hooks="ok   no pacman hook failed"
    [ -z "$(field "$RUN/upgrade.log" hook-error)" ] || hooks="$(field "$RUN/upgrade.log" hook-error | sed 's/^/FAIL /')"
    show upgrade "pacman -Syu $(field "$RUN/upgrade.log" upgrade)" "$moved"
    show hooks "$hooks" "$(field "$RUN/upgrade.log" pacnew) new .pacnew files"
    ;;
  4)
    show upgrade "pacman -Syu refused: $(field "$RUN/upgrade.log" blocked)"
    show "" "$(field "$RUN/upgrade.log" detail)"
    code=4 summary="the upgrade blocks: $(field "$RUN/upgrade.log" blocked)"
    ;;
  6) summary="a download failed, so pacman's answer is unknown: $(field "$RUN/upgrade.log" download)" ;;
  124) summary="pacman -Syu did not end within $((UPGRADE_LIMIT / 60)) min" ;;
  *) summary="the upgrade step failed (exit $urc)" ;;
esac
if [ "$urc" -eq 0 ]; then
  show boot "$boot2"
  if [ -z "$crc" ]; then
    code=5 summary="the upgrade breaks boot: $boot2"
    tail -c 4000 "$RUN/boot-after.log" | tr -d '\r' | sed 's/\x1b\[[0-9;]*m//g' | grep -a . | tail -6 | sed 's/^/            | /'
  else
    show checks "$(grep -E '^(ok|FAIL) ' "$RUN/check.log" 2>/dev/null)"
    nfail="$(grep -c '^FAIL ' "$RUN/check.log" 2>/dev/null)"
    nhook="$(field "$RUN/upgrade.log" hook-error | grep -c .)"
    case "$crc" in
      0 | 3)
        if [ "${nfail:-0}" -eq 0 ] && [ "${nhook:-0}" -eq 0 ]; then
          code=0 summary="the upgrade resolves and boots, and every check is clean"
        else
          code=3 summary="the upgrade resolves and boots, with problems: ${nfail:-0} checks and ${nhook:-0} pacman hooks failed"
        fi
        ;;
      *) summary="the checks did not run (exit $crc) — $RUN/check.log" ;;
    esac
  fi
fi
echo "verdict: $summary (exit $code)"
if [ "$KEEP" = 1 ]; then
  echo "kept: $RUN/disk.qcow2 on $BASE/replica.qcow2, with vars.fd and tpm/; each boot's QEMU line in $RUN/boot-*.qemu (swtpm on tpm/ first)"
else
  echo "logs: $RUN (the disk is gone; --keep keeps it)"
fi
exit "$code"
