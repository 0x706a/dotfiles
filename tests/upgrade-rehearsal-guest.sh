#!/usr/bin/env bash
# usage: upgrade-rehearsal-guest.sh <replica|baseline|upgrade|check> [--dram-url URL --fpr FPR --archive URL]
#
# Runs INSIDE the VM of tests/upgrade-rehearsal.sh, as root: the host copies it with the
# plan to /root/rehearsal and runs one step at a time over ssh. Each step prints `==> `
# progress lines and `== <name>: <value>` lines the host reads for its verdict; pacman's
# own output goes to stdout too and to /var/log/dram-rehearsal/. What a step keeps for the
# next one is in /var/lib/dram-rehearsal.
#   replica   once, on the fresh install from the Archive day, to make it the host's
#             record: the host's own pacman.conf (the plan's pacman.conf), [dram] over http
#             from the host (--dram-url; its key from keys/dram-repo.asc, locally signed when
#             its fingerprint is --fpr), then the plan's lists: official.txt from that day's
#             repos, exact.txt at the recorded version from the Archive's packages
#             (--archive), gone.txt tried from there too, dram.txt from [dram], the install
#             reasons of explicit.txt and deps.txt. A name that will not go in is listed,
#             not fatal; a [dram] name that will not go in at that day's versions is left
#             for the upgrade. Then what dram apply leaves on a metal host that an upgrade
#             runs through: system/maintenance.sh (the pacman hooks), snapshots-setup.sh
#             where the record has snapper, uki-presets.sh, secureboot-setup.sh --yes where
#             it has sbctl (the firmware is in Setup Mode, so the next boot enforces). Last,
#             the package cache goes, so the replica keeps no download
#   baseline  before the upgrade: the boot's state, the failed units, pacman -Qk and -Dk,
#             the kernel, Secure Boot, the files sbctl verify finds unsigned, pacman -Q
#   upgrade   what dram update does at the system level: the plan's mirrorlist (today's
#             mirrors), the keyring first when pacman -Qu says archlinux-keyring is behind,
#             then pacman -Syu, with the [dram] names the replica left for it
#   check     after the reboot, each against the baseline: the system up, the kernel booted
#             is linux's, each kernel's UKI or initramfs in place and newer than the kernel,
#             Secure Boot as it was, sbctl verify, pacman -Qk, pacman -Dk, the failed units
#
#   -h, --help    this text
#
# exit: 0 the step went through, every check passed · 1 the step failed · 2 bad usage ·
#       3 check: a check failed · 4 upgrade: pacman refused the upgrade · 6 upgrade: a
#       download failed
# see: tests/upgrade-rehearsal.sh, tests/README.md

# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT

usage() {
  sed -n '2s/^# \{0,1\}//p' "$0" >&2
  exit 2
}
STEP="${1:-}"
case "$STEP" in
  -h | --help)
    sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  replica | baseline | upgrade | check) shift ;;
  *) usage ;;
esac
DRAM_URL="" FPR="" ARCHIVE=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dram-url | --fpr | --archive)
      [ $# -ge 2 ] || usage
      case "$1" in
        --dram-url) DRAM_URL="$2" ;;
        --fpr) FPR="$2" ;;
        --archive) ARCHIVE="${2%/}" ;;
      esac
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
if [ "$STEP" = replica ]; then
  [ -n "$DRAM_URL" ] && [[ $FPR =~ ^[0-9A-F]{40}$ ]] && [ -n "$ARCHIVE" ] || usage
fi

set -uo pipefail
PLAN=/root/rehearsal
STATE=/var/lib/dram-rehearsal
RUN="$STATE/run"
LOGS=/var/log/dram-rehearsal
# a download that failed is the network's or a mirror's doing, not the upgrade's
DOWNLOAD_ERR='failed retrieving file|failed to retrieve some files|Could not resolve host|Operation too slow|Connection timed out|Failed to connect'
say() { printf '==> %s\n' "$*"; }
ok() { printf '[ok] %s\n' "$*"; }
warn() { printf '[!] %s\n' "$*"; }
die() {
  printf '[x] %s\n' "$*"
  exit 1
}
# pac <args>: pacman as the steps run it, answering its questions with their defaults
pac() { LC_ALL=C pacman --noconfirm --noprogressbar --color never "$@"; }
# put <file> [line...]: the lines into <file>, none for an empty file
put() {
  local f="$1" x
  shift
  : >"$f"
  for x in "$@"; do printf '%s\n' "$x" >>"$f"; done
}
# joined <file>: its lines on one line, at most 8 of them
joined() {
  local n s
  n="$(grep -c . "$1" 2>/dev/null)"
  [ "${n:-0}" -gt 0 ] || return 0
  s="$(head -8 "$1" | paste -sd, - | sed 's/,/, /g')"
  [ "$n" -le 8 ] || s="$s and $((n - 8)) more"
  printf '%s\n' "$s"
}
[ "$(id -u)" -eq 0 ] || die "run as root (sudo)"
mkdir -p "$STATE" "$LOGS"

# archive_url <name> <version> [<arch>]: that build's file in the Archive's packages, when it is there
archive_url() {
  local n="$1" v="${2//:/%3A}" a u
  for a in ${3:-} x86_64 any; do
    u="$ARCHIVE/packages/${n:0:1}/$n/$n-$v-$a.pkg.tar.zst"
    curl -fsSIL -m 30 -o /dev/null "$u" 2>/dev/null && {
      printf '%s\n' "$u"
      return 0
    }
  done
  return 1
}

# add_urls <log> <url>...: pacman -U them together, else one at a time; prints the files
# that did not go in
add_urls() {
  local logf="$1" u
  shift
  [ $# -gt 0 ] || return 0
  pac -U "$@" 2>&1 | tee -a "$logf" >&2 && return 0
  warn "together they do not go in: one at a time" >&2
  for u in "$@"; do
    pac -U "$u" 2>&1 | tee -a "$logf" >&2 || basename "$u"
  done
}

replica() {
  local n v a u try count same exact
  local -a urls=() kept=() missing=() deferred=()
  [ -s "$PLAN/official.txt" ] || die "no plan in $PLAN"

  say "pacman as the host has it: its pacman.conf, [dram] from the host at $DRAM_URL"
  printf '[dram]\nSigLevel = Required DatabaseRequired\nServer = %s\n' "$DRAM_URL" >/etc/pacman.d/dram.conf
  install -m644 "$PLAN/pacman.conf" /etc/pacman.conf || die "cannot write /etc/pacman.conf"
  grep -qxF 'Include = /etc/pacman.d/dram.conf' /etc/pacman.conf \
    || sed -i '/^\[core\]/i Include = /etc/pacman.d/dram.conf\n' /etc/pacman.conf
  { pacman-key --add "$PLAN/dram-repo.asc" && pacman-key --lsign-key "$FPR"; } >"$LOGS/key.log" 2>&1 \
    || die "the [dram] key $FPR did not go into pacman's keyring ($LOGS/key.log)"
  ok "[dram]'s key $FPR, locally signed"
  say "that day's databases from $(sed -n 's/^Server = //p' /etc/pacman.d/mirrorlist | head -1), and [dram]'s"
  pac -Syy 2>&1 | tee "$LOGS/sync.log" || die "pacman -Syy failed: the Archive or the host's [dram] did not answer"

  count="$(grep -c . "$PLAN/official.txt")"
  say "the record at that day's versions: $count names; the Archive's download takes the longest"
  for try in 1 2; do
    # shellcheck disable=SC2046 # one name per line
    pac -S --needed --asdeps $(cat "$PLAN/official.txt") 2>&1 | tee "$LOGS/official.log" && break
    if [ "$try" = 1 ] && grep -qE "$DOWNLOAD_ERR" "$LOGS/official.log"; then
      warn "a download failed: once more, with what came already in the cache"
      continue
    fi
    grep -E '^(error|:: )' "$LOGS/official.log" | head -8
    die "the record does not install at that day's versions ($LOGS/official.log)"
  done
  ok "$count names from that day's repos"

  while read -r n v a; do
    [ -n "$n" ] || continue
    if u="$(archive_url "$n" "$v" "$a")"; then urls+=("$u"); else kept+=("$n $v"); fi
  done <"$PLAN/exact.txt"
  if [ "${#urls[@]}" -gt 0 ]; then
    say "${#urls[@]} at the recorded version, from the Archive's packages"
    while read -r u; do kept+=("$u"); done < <(add_urls "$LOGS/exact.log" "${urls[@]}")
  fi
  put "$STATE/kept.txt" ${kept[@]+"${kept[@]}"}

  urls=()
  while read -r n v; do
    [ -n "$n" ] || continue
    if u="$(archive_url "$n" "$v")"; then urls+=("$u"); else missing+=("$n $v"); fi
  done <"$PLAN/gone.txt"
  if [ "${#urls[@]}" -gt 0 ]; then
    say "${#urls[@]} no longer in that day's repos, from the Archive's packages"
    while read -r u; do missing+=("$u"); done < <(add_urls "$LOGS/gone.log" "${urls[@]}")
  fi
  put "$STATE/missing.txt" ${missing[@]+"${missing[@]}"}

  if [ -s "$PLAN/dram.txt" ]; then
    say "$(grep -c . "$PLAN/dram.txt") from [dram], as the host builds them today"
    # shellcheck disable=SC2046 # one name per line
    if ! pac -S --needed --asdeps $(cat "$PLAN/dram.txt") 2>&1 | tee "$LOGS/dram.log"; then
      warn "together they do not go in at that day's versions: one at a time"
      while read -r n; do
        [ -n "$n" ] || continue
        pac -S --needed --asdeps "$n" 2>&1 | tee -a "$LOGS/dram.log" || deferred+=("$n")
      done <"$PLAN/dram.txt"
    fi
  fi
  put "$STATE/deferred.txt" ${deferred[@]+"${deferred[@]}"}

  say "the install reasons as recorded"
  pacman -Qq | LC_ALL=C sort >"$STATE/installed.txt"
  LC_ALL=C sort "$PLAN/explicit.txt" | LC_ALL=C comm -12 "$STATE/installed.txt" - | xargs -r pacman -D --asexplicit >/dev/null \
    || warn "pacman -D --asexplicit failed"
  LC_ALL=C sort "$PLAN/deps.txt" | LC_ALL=C comm -12 "$STATE/installed.txt" - | xargs -r pacman -D --asdeps >/dev/null \
    || warn "pacman -D --asdeps failed"

  local home dir
  home="$(getent passwd "${SUDO_USER:-pj}" | cut -d: -f6)"
  dir="${home:-/home/pj}/git/dotfiles"
  [ -f "$dir/system/maintenance.sh" ] || die "no checkout at $dir"
  say "the system layer as dram apply leaves a metal host: system/maintenance.sh"
  bash "$dir/system/maintenance.sh" 2>&1 | tee "$LOGS/maintenance.log" \
    || warn "maintenance.sh exited non-zero; nothing in it is boot-critical ($LOGS/maintenance.log)"
  if pacman -Q snapper >/dev/null 2>&1; then
    say "system/snapshots-setup.sh: snapper, the pre and post hooks, a boot entry per snapshot"
    bash "$dir/system/snapshots-setup.sh" 2>&1 | tee "$LOGS/snapshots.log" || die "snapshots-setup.sh failed ($LOGS/snapshots.log)"
  else
    warn "no snapper in the record: no snapshots, as on that host"
  fi
  say "system/uki-presets.sh: a UKI for every kernel"
  bash "$dir/system/uki-presets.sh" 2>&1 | tee "$LOGS/uki.log" || die "uki-presets.sh failed ($LOGS/uki.log)"
  if pacman -Q sbctl >/dev/null 2>&1; then
    say "system/secureboot-setup.sh --yes: the keys, the signed boot files, enrolled in Setup Mode"
    bash "$dir/system/secureboot-setup.sh" --yes 2>&1 | tee "$LOGS/secureboot.log" || die "secureboot-setup.sh failed ($LOGS/secureboot.log)"
  else
    warn "no sbctl in the record: no Secure Boot, as on that host"
  fi

  say "the package cache emptied: the replica keeps no download"
  find /var/cache/pacman/pkg -mindepth 1 -delete
  fstrim -a >/dev/null 2>&1 || true
  sync
  exact="$(grep -c . "$PLAN/exact.txt")"
  same=$((count - exact))
  printf "== replica: %s as recorded from that day's repos, %s at the recorded version from the Archive's packages, %s from [dram]; %s left at that day's version, %s missing, %s [dram] names left for the upgrade\n" \
    "$same" "$((exact - ${#kept[@]}))" "$(($(grep -c . "$PLAN/dram.txt") - ${#deferred[@]}))" \
    "${#kept[@]}" "${#missing[@]}" "${#deferred[@]}"
  [ "${#kept[@]}" -eq 0 ] || echo "== kept: $(joined "$STATE/kept.txt")"
  [ "${#missing[@]}" -eq 0 ] || echo "== missing: $(joined "$STATE/missing.txt")"
  [ "${#deferred[@]}" -eq 0 ] || echo "== deferred: $(joined "$STATE/deferred.txt")"
  return 0
}

# facts <before|after>: what the checks compare, into $RUN
facts() {
  local t="$1"
  systemctl --failed --no-legend --plain 2>/dev/null | awk '{print $1}' | LC_ALL=C sort >"$RUN/failed.$t"
  LC_ALL=C pacman -Qk 2>&1 | sed -n 's/^warning: //p' | LC_ALL=C sort >"$RUN/qk.$t"
  LC_ALL=C pacman -Dk 2>&1 | grep -v '^No database errors have been found' | LC_ALL=C sort >"$RUN/dk.$t"
  pacman -Q >"$RUN/pkgs.$t"
  uname -r >"$RUN/kernel.$t"
  bootctl status 2>/dev/null | sed -n 's/^ *Secure Boot: \([a-z]*\).*/\1/p' | head -1 >"$RUN/sb.$t"
  if command -v sbctl >/dev/null 2>&1; then
    sbctl verify 2>&1 | grep 'not signed' | sed 's|^[^/]*||' | LC_ALL=C sort >"$RUN/unsigned.$t"
  else
    : >"$RUN/unsigned.$t"
  fi
}

baseline() {
  local state
  rm -rf "$RUN"
  mkdir -p "$RUN"
  state="$(timeout 300 systemctl is-system-running --wait 2>/dev/null)"
  facts before
  echo "== baseline: ${state:-unknown}, kernel $(cat "$RUN/kernel.before"), Secure Boot $(cat "$RUN/sb.before"), $(grep -c . "$RUN/failed.before") failed units, pacman -Qk $(grep -c . "$RUN/qk.before"), pacman -Dk $(grep -c . "$RUN/dk.before")"
}

upgrade() {
  local rc start secs first n
  local -a also=() args=()
  [ -s "$PLAN/mirrorlist" ] && [ -d "$RUN" ] || die "no mirrorlist in $PLAN, or no baseline in $RUN"
  install -m644 "$PLAN/mirrorlist" /etc/pacman.d/mirrorlist || die "cannot write /etc/pacman.d/mirrorlist"
  say "Keyring, as dram update decides it: refreshed first only when pacman -Qu says it is behind"
  if pacman -Qu archlinux-keyring >/dev/null 2>&1; then
    if pac -Sy --needed archlinux-keyring 2>&1 | tee "$LOGS/keyring.log"; then
      echo "== keyring: behind the synced databases, refreshed first"
    else
      echo "== keyring: behind, and its refresh failed; dram update goes on, as here"
    fi
  else
    echo "== keyring: current by the databases synced last, so dram update leaves it to pacman -Syu"
  fi
  if [ -f "$STATE/deferred.txt" ]; then
    while read -r n; do [ -z "$n" ] || also+=("$n"); done <"$STATE/deferred.txt"
  fi
  args=(-Syu)
  [ "${#also[@]}" -eq 0 ] || args+=(--needed "${also[@]}")
  say "pacman -Syu against today's mirrors and [dram]${also[*]:+, with ${also[*]}}"
  start="$(date +%s)"
  pac "${args[@]}" 2>&1 | tee "$LOGS/upgrade.log"
  rc=${PIPESTATUS[0]}
  secs=$(($(date +%s) - start))
  if [ "$rc" -ne 0 ]; then
    if grep -qE "$DOWNLOAD_ERR" "$LOGS/upgrade.log"; then
      echo "== download: $(grep -m1 -E "$DOWNLOAD_ERR" "$LOGS/upgrade.log")"
      return 6
    fi
    first="$(grep -m1 '^error:' "$LOGS/upgrade.log" | sed 's/^error: //')"
    echo "== blocked: ${first:-pacman -Syu exited $rc without an error line}"
    {
      grep -E '^:: .*(conflict|breaks dependency|unable to satisfy|required by)| exists in filesystem$' "$LOGS/upgrade.log"
      LC_ALL=C pacman -Sup --print-format '%n' --color never --logfile /dev/null 2>&1 | grep -E '^(error|::)'
    } | awk '!seen[$0]++' | head -8 | sed 's/^:* *//; s/^/== detail: /'
    return 4
  fi
  echo "== upgrade: went through in $((secs / 60)) min $((secs % 60)) s"
  awk '/^\([0-9]+\/[0-9]+\) / { last = $0 } /^error: command failed to execute correctly/ { print "== hook-error: " last }' \
    "$LOGS/upgrade.log" | awk '!seen[$0]++'
  echo "== pacnew: $(grep -c 'installed as .*\.pacnew' "$LOGS/upgrade.log")"
  return 0
}

# preset_value <preset> <key>: a value of a mkinitcpio preset, its quotes dropped
preset_value() {
  sed -n "s/^[[:space:]]*$2=[\"']\{0,1\}\([^\"']*\)[\"']\{0,1\}[[:space:]]*\$/\1/p" "$1" | head -1
}
# fresh <image> <kernel>: the image is there, not empty, and not older than the kernel
fresh() { [ -s "$1" ] && [ -e "$2" ] && ! [ "$1" -ot "$2" ]; }
# kernel_of <pkgbase>: the kernel version whose modules that package owns
kernel_of() {
  local f
  for f in /usr/lib/modules/*/pkgbase; do
    [ "$(cat "$f" 2>/dev/null)" = "$1" ] && basename "$(dirname "$f")"
  done | tail -1
}

check() {
  local fails=0 state kv p k img kimg
  [ -d "$RUN" ] || die "no baseline in $RUN"
  state="$(timeout 300 systemctl is-system-running --wait 2>/dev/null)"
  facts after
  chk() { # chk <what> <command...>
    local what="$1"
    shift
    if "$@" >/dev/null 2>&1; then echo "ok   $what"; else
      echo "FAIL $what"
      fails=$((fails + 1))
    fi
  }
  # since <name> <what>: a FAIL for lines the boot after has and the boot before had not
  since() {
    local new old
    new="$(LC_ALL=C comm -13 "$RUN/$1.before" "$RUN/$1.after")"
    old="$(LC_ALL=C comm -12 "$RUN/$1.before" "$RUN/$1.after" | grep -c .)"
    if [ -n "$new" ]; then
      echo "FAIL $2: $(grep -c . <<<"$new") new: $(head -5 <<<"$new" | paste -sd, - | sed 's/,/, /g')"
      fails=$((fails + 1))
    else
      echo "ok   $2: none new$([ "$old" -gt 0 ] && echo ", $old as before the upgrade")"
    fi
  }
  chk "up to multi-user.target (is-system-running: ${state:-unknown})" systemctl is-active -q multi-user.target
  kv="$(kernel_of linux)"
  chk "the kernel booted is linux's ${kv:-(none found)}" test "$kv" = "$(uname -r)"
  for p in /etc/mkinitcpio.d/*.preset; do
    [ -f "$p" ] || continue
    k="$(basename "$p" .preset)"
    img="$(preset_value "$p" default_uki)"
    [ -n "$img" ] || img="$(preset_value "$p" default_image)"
    kimg="$(preset_value "$p" ALL_kver)"
    chk "$k: ${img:-(no image in its preset)} in place, newer than ${kimg:-its kernel}" fresh "$img" "$kimg"
  done
  if [ "$(cat "$RUN/sb.before")" = enabled ]; then
    chk "Secure Boot still enforcing" grep -qx enabled "$RUN/sb.after"
  fi
  since unsigned "files sbctl verify finds unsigned"
  since qk "pacman -Qk, missing files"
  since dk "pacman -Dk, database problems"
  since failed "failed units"
  while read -r u; do
    systemctl status --no-pager -n 5 "$u" 2>&1 | sed 's/^/    /'
  done < <(LC_ALL=C comm -13 "$RUN/failed.before" "$RUN/failed.after")
  journalctl -b -p 3 --no-pager 2>/dev/null >"$LOGS/journal-errors.log"
  echo "== checks: $fails failed"
  [ "$fails" -eq 0 ] || return 3
  return 0
}

case "$STEP" in
  replica) replica ;;
  baseline) baseline ;;
  upgrade) upgrade ;;
  check) check ;;
esac
