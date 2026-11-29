#!/usr/bin/env bash
# usage: dram-update.sh
#
# Test tier T0 for dram update's order and its failure record (docs/operations/releases/README.md),
# any machine with bash and git: dotfiles/.local/bin/dram sourced, its cmd_update run against
# a throwaway repo tagged v1 and v2, with stand-ins for sudo, pacman, paccache, pacdiff,
# flatpak, checkupdates, arch-audit, home-manager, nix, pkill, hyprctl and sleep first on
# PATH (the reboot check and the closing doctor are stubbed out). A refused pacman -Syu leaves the
# checkout, the build record and the switched build as they were and records the failure
# in last-update-failed; the next run files the record, checks out v2 after pacman, switches
# and clears the failure; a failed switch and uncommitted edits are recorded too. Then
# dram doctor's view of that record, dram update --check's "blocked:" line against its
# private copy of the sync databases; the running Hyprland's reload after a checkout that
# changed dotfiles/.config/hypr/ (and none in performance mode, or in a session that does
# not answer in Lua); and the doctor's Hyprland plugin check. Changes
# nothing outside a temp dir. bin/check.sh runs it.
#
#   -h, --help    this text
#
# exit: 0 every check passed · 1 a check failed · 2 bad usage
# see: dotfiles/.local/bin/dram (cmd_update), docs/operations/dram/README.md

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
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT

# --- the stand-ins: every command the exercised steps would run on a host -------------
S="$T/stubs"
mkdir -p "$S" "$T/tmp" "$T/local"
export CALLS="$T/calls" PACMAN_SYU=ok HM_SWITCH=0 HV="" SV="" FAKE_LOCAL="$T/local"
export HYPR_SIG=testsig HYPR_LUA=1 HYPR_ERRORS="" # the running Hyprland the hyprctl stand-in reports
: >"$CALLS"
touch "$T/local/ALPM_DB_VERSION"
for c in paccache pacdiff flatpak arch-audit nix pkill; do
  printf '#!/bin/sh\necho "%s $*" >>"$CALLS"\nexit 0\n' "$c" >"$S/$c"
done
printf '#!/bin/sh\nexit 1\n' >"$S/sleep" # the sudo keepalive's loop ends at once
cat >"$S/sudo" <<'EOF'
#!/bin/sh
echo "sudo $*" >>"$CALLS"
case "$1" in -v | -n) exit 0 ;; esac
exec "$@"
EOF
cat >"$S/pacman" <<'EOF'
#!/bin/sh
echo "pacman $*" >>"$CALLS"
refuse() {
  echo "error: failed to prepare transaction (could not satisfy dependencies)" >&2
  echo ":: installing hyprland (0.58.0-1) breaks dependency 'hyprland=0.57.2' required by hyprland-plugin-hyprfocus"
  exit 1
}
case "$1" in
  -Q) [ $# -eq 1 ] && printf 'bash 5.3.3-1\ngit 2.52.0-1\nhyprland 0.57.2-1\n' && exit 0
    [ "$2" = hyprland ] && [ -n "$HV" ] && echo "hyprland $HV" && exit 0
    exit 1 ;;
  -Syu | -Sup) [ "$PACMAN_SYU" = ok ] && exit 0
    refuse ;;
  -Si) [ -n "$SV" ] && printf 'Repository      : extra\nName            : hyprland\nVersion         : %s\n' "$SV" && exit 0
    exit 1 ;;
esac
exit 1
EOF
cat >"$S/home-manager" <<'EOF'
#!/bin/sh
echo "home-manager $*" >>"$CALLS"
case "$1" in
  generations) echo "2026-11-01 10:00 : id 5 -> /nix/store/aaaa-home-manager-generation (current)" ;;
  switch) exit "$HM_SWITCH" ;;
esac
exit 0
EOF
cat >"$S/checkupdates" <<'EOF'
#!/bin/sh
echo "checkupdates db=${CHECKUPDATES_DB:-}" >>"$CALLS"
if [ -n "${CHECKUPDATES_DB:-}" ]; then
  mkdir -p "$CHECKUPDATES_DB/sync"
  ln -s "$FAKE_LOCAL" "$CHECKUPDATES_DB/local"
fi
echo "hyprland 0.57.2-1 -> 0.58.0-1"
exit 0
EOF
cat >"$S/hyprctl" <<'EOF'
#!/bin/sh
echo "hyprctl $*" >>"$CALLS"
case "$*" in
  instances) [ -n "$HYPR_SIG" ] && printf 'instance %s:\n\ttime: 1\n\tpid: 1\n\twl socket: wayland-1\n\n' "$HYPR_SIG"
    exit 0 ;;
  *" repl "*) [ "$HYPR_LUA" = 1 ] && echo 2
    exit 0 ;;
  *" reload") exit 0 ;;
  *" configerrors") printf '%s\n\n' "$HYPR_ERRORS"
    exit 0 ;;
esac
exit 1
EOF
chmod +x "$S"/*

# --- dram, sourced: its settings follow HOME, the rest is set here -------------------
export HOME="$T/home" XDG_CACHE_HOME="$T/cache" TMPDIR="$T/tmp" DRAM_FORM=desktop XDG_RUNTIME_DIR="$T/run"
unset XDG_STATE_HOME CHECKUPDATES_DB
mkdir -p "$HOME/.config/dram" "$XDG_RUNTIME_DIR"
# shellcheck source=/dev/null
. "$ROOT/dotfiles/.local/bin/dram" || {
  echo "FAIL dotfiles/.local/bin/dram does not source"
  exit 1
}
export PATH="$S:$PATH"
# shellcheck disable=SC2034 # dram's settings, read by its functions
REPO="$T/repo" HOST=testhost PACMAN_LOCK="$T/db.lck"
reboot_needed() { return 1; } # the running kernel and Hyprland are the host's own
cmd_doctor() { :; }           # its sections read the host; doctor_updates is tested below

FAILS=0
pass() { echo "ok   $1"; }
bad() {
  echo "FAIL $1${2:+ — $2}"
  FAILS=$((FAILS + 1))
}
expect_eq() { if [ "$2" = "$3" ]; then pass "$1"; else bad "$1" "want '$3', got '$2'"; fi; }
has() { grep -qF -- "$2" "$1"; } # has <file> <text>
called() { grep -qF -- "$1" "$CALLS"; }
nth_line() { grep -nF -- "$2" "$1" | head -1 | cut -d: -f1; } # the line <text> first appears on
field() { sed -n "s/^$1=//p" "$UPDATE_FAILED" 2>/dev/null; }
records() { find "$BUILDS" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' '; }
update() { # update [args]: one dram update in a subshell (it exits on die), output in $T/out
  : >"$CALLS"
  (cmd_update "$@") </dev/null >"$T/out" 2>&1
  RC=$?
  sed "s/$(printf '\033')\[[0-9;]*m//g" "$T/out" >"$T/out.txt"
}

# --- a repo: v1 (switched and checked out), v2 (the target) --------------------------
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
git init -q -b master "$REPO"
gc() { git -C "$REPO" -c user.name=t -c user.email=t@t -c commit.gpgsign=false -c tag.gpgsign=false "$@"; }
mkdir -p "$REPO/install/lib"
cp "$ROOT/install/lib/detect.sh" "$ROOT/install/lib/roles.sh" "$REPO/install/lib/"
echo one >"$REPO/file"
gc add -A && gc commit -q -m one && gc tag -a v1 -m "v1: plain"
echo two >"$REPO/file"
gc commit -q -am two && gc tag -a v2 -m "v2: plain"
gc checkout -q --detach v1
sha() { git -C "$REPO" rev-parse "$1^{commit}"; }
printf 'ID=dram\nVERSION_ID=v1\nBUILD_ID=20261101.v1\nCOMMIT=%s\nHM_GENERATION=5\n' "$(sha v1)" >"$RELEASE"
cp "$RELEASE" "$T/release.v1"
echo stable >"$CHANNEL_FILE"

# --- (a) pacman refuses: nothing moves, the failure is recorded ----------------------
PACMAN_SYU=refuse
update
expect_eq "a refused pacman -Syu: dram update exits 1" "$RC" 1
expect_eq "a refused pacman -Syu: the checkout stays at v1" "$(git -C "$REPO" rev-parse HEAD)" "$(sha v1)"
cmp -s "$RELEASE" "$T/release.v1" && pass "a refused pacman -Syu: the switched build is unchanged" || bad "a refused pacman -Syu: the switched build is unchanged"
expect_eq "a refused pacman -Syu: no build record is filed" "$(records)" 0
[ ! -e "$BUILD_STAGE" ] && pass "a refused pacman -Syu: the record taken before it is dropped" || bad "a refused pacman -Syu: the record taken before it is dropped" "$BUILD_STAGE is left"
called "home-manager switch" && bad "a refused pacman -Syu: no switch" || pass "a refused pacman -Syu: no switch"
called "flatpak" && bad "a refused pacman -Syu: nothing below it runs" "flatpak ran" || pass "a refused pacman -Syu: nothing below it runs"
has "$T/out.txt" "the checkout, the build record and the switched build are unchanged" && pass "a refused pacman -Syu: the message says what stayed" || bad "a refused pacman -Syu: the message says what stayed"
expect_eq "the failure record names the step" "$(field step)" pacman
expect_eq "the failure record holds pacman's first error line" "$(field error)" "failed to prepare transaction (could not satisfy dependencies)"
expect_eq "the failure record holds the dependency pacman could not satisfy" "$(field detail)" "installing hyprland (0.58.0-1) breaks dependency 'hyprland=0.57.2' required by hyprland-plugin-hyprfocus"
[ -n "$(field when)" ] && pass "the failure record says when" || bad "the failure record says when"
[ ! -e "$STATE/last-update" ] && pass "a refused pacman -Syu writes no last-update" || bad "a refused pacman -Syu writes no last-update"

# --- the next run goes through: pacman first, then the record, the checkout, the switch
PACMAN_SYU=ok
update
expect_eq "the run after: dram update exits 0" "$RC" 0
expect_eq "the run after: the checkout is at v2" "$(git -C "$REPO" rev-parse HEAD)" "$(sha v2)"
expect_eq "the run after: the switched build is v2" "$(release_get COMMIT)" "$(sha v2)"
expect_eq "the run after: one build record, filed" "$(records)" 1
expect_eq "the record is the build that ran before (v1)" "$(cat "$BUILDS"/*/commit 2>/dev/null)" "$(sha v1)"
syu="$(nth_line "$T/out.txt" '$ sudo pacman -Syu')" co="$(nth_line "$T/out.txt" '==> Checkout')" sw="$(nth_line "$T/out.txt" '==> Rebuilding the dram')"
if [ -n "$syu" ] && [ -n "$co" ] && [ -n "$sw" ] && [ "$syu" -lt "$co" ] && [ "$co" -lt "$sw" ]; then
  pass "the order: pacman -Syu, then the checkout, then the switch"
else bad "the order: pacman -Syu, then the checkout, then the switch" "lines $syu, $co, $sw"; fi
[ ! -e "$UPDATE_FAILED" ] && pass "a run that goes through clears the failure record" || bad "a run that goes through clears the failure record"
[ -s "$STATE/last-update" ] && pass "a run that goes through writes last-update" || bad "a run that goes through writes last-update"
called "hyprctl" && bad "a checkout that leaves dotfiles/.config/hypr/ alone: no Hyprland reload" || pass "a checkout that leaves dotfiles/.config/hypr/ alone: no Hyprland reload"

# --- a failed switch counts as a failure too ----------------------------------------
HM_SWITCH=1
update
HM_SWITCH=0
expect_eq "a failed switch: dram update exits 1" "$RC" 1
expect_eq "a failed switch: the failure record names the step" "$(field step)" switch

# --- uncommitted edits stop the run before pacman ------------------------------------
# v3 on a commit after the checkout, which stays at v2
gc tag -a v3 -m "v3: plain" "$(gc commit-tree -p HEAD -m three "$(gc rev-parse 'HEAD^{tree}')")"
echo edited >"$REPO/file"
update
expect_eq "uncommitted edits: dram update exits 1" "$RC" 1
called "pacman -Syu" && bad "uncommitted edits: pacman never runs" || pass "uncommitted edits: pacman never runs"
expect_eq "uncommitted edits: the failure record names the step" "$(field step)" plan
git -C "$REPO" checkout -q -- file

# --- dram doctor's view of the record ------------------------------------------------
# shellcheck disable=SC2034 # the doctor's settings, read by dok and dwarn
D_BRIEF=0 D_WARN=0
doctor_updates >"$T/doc" 2>&1
expect_eq "the doctor warns about a recorded failure" "$D_WARN" 1
has "$T/doc" "dram update stopped at its plan step" && pass "the doctor's warning names the step" || bad "the doctor's warning names the step"
rm -f "$UPDATE_FAILED"
echo $(($(date +%s) - 11 * 86400)) >"$STATE/last-update"
D_WARN=0
doctor_updates >"$T/doc" 2>&1
expect_eq "the doctor warns when the last update is 11 days old" "$D_WARN" 1
date +%s >"$STATE/last-update"
D_WARN=0
doctor_updates >"$T/doc" 2>&1
expect_eq "the doctor is quiet after a run that went through" "$D_WARN" 0

# --- dram update --check: the upgrade resolved against a private copy ----------------
PACMAN_SYU=refuse
update --check
expect_eq "--check, blocked: still pending, exit 0" "$RC" 0
has "$T/out.txt" "blocked: failed to prepare transaction (could not satisfy dependencies)" && pass "--check prints blocked: and pacman's reason" || bad "--check prints blocked: and pacman's reason"
has "$T/out.txt" "    installing hyprland (0.58.0-1) breaks dependency" && pass "--check prints the broken dependency" || bad "--check prints the broken dependency"
grep -q 'pacman -Sup.*--dbpath' "$CALLS" && pass "--check resolves against its own copy (--dbpath)" || bad "--check resolves against its own copy (--dbpath)"
expect_eq "--check removes its copy" "$(find "$TMPDIR" -name 'dram-check.*' | wc -l | tr -d ' ')" 0
[ -e "$T/local/ALPM_DB_VERSION" ] && pass "--check leaves the local database the copy linked to" || bad "--check leaves the local database the copy linked to"
PACMAN_SYU=ok
update --check
has "$T/out.txt" "pacman -Syu resolves" && pass "--check, resolvable: says so" || bad "--check, resolvable: says so"

# --- the running Hyprland after a checkout that changed dotfiles/.config/hypr/ ---------
hypr_release() { # hypr_release <tag>: a release on the newest tag that changes hyprland.lua; the checkout stays
  local here
  here="$(git -C "$REPO" rev-parse HEAD)"
  gc checkout -q --detach "$(latest_tag)"
  mkdir -p "$REPO/dotfiles/.config/hypr"
  echo "-- $1" >>"$REPO/dotfiles/.config/hypr/hyprland.lua"
  gc add -A && gc commit -q -m "hypr $1" && gc tag -a "$1" -m "$1: plain"
  gc checkout -q --detach "$here"
}
hypr_release v4
update
expect_eq "a checkout that changed dotfiles/.config/hypr/: dram update exits 0" "$RC" 0
called "hyprctl -i testsig reload" && pass "a checkout that changed dotfiles/.config/hypr/: the running Hyprland reloads" || bad "a checkout that changed dotfiles/.config/hypr/: the running Hyprland reloads"
sw="$(nth_line "$T/out.txt" '==> Rebuilding the dram')" hy="$(nth_line "$T/out.txt" '==> Hyprland')"
if [ -n "$sw" ] && [ -n "$hy" ] && [ "$sw" -lt "$hy" ]; then
  pass "the order: the switch, then the Hyprland reload"
else bad "the order: the switch, then the Hyprland reload" "lines $sw, $hy"; fi
has "$T/out.txt" "Hyprland reloaded the new config, no errors" && pass "a clean reload says so" || bad "a clean reload says so"
HYPR_ERRORS="hyprland.lua:12: attempt to call a nil value (field 'nope')"
hypr_release v5
update
HYPR_ERRORS=""
expect_eq "a reload with config errors: dram update still exits 0" "$RC" 0
has "$T/out.txt" "    hyprland.lua:12: attempt to call a nil value (field 'nope')" && pass "a reload with config errors prints them" || bad "a reload with config errors prints them"
touch "$XDG_RUNTIME_DIR/hypr-gamemode"
hypr_release v6
update
rm -f "$XDG_RUNTIME_DIR/hypr-gamemode"
called "hyprctl -i testsig reload" && bad "performance mode: no reload" || pass "performance mode: no reload"
has "$T/out.txt" "performance mode is on: SUPER+SHIFT+G turns it off" && pass "performance mode: the message names its key" || bad "performance mode: the message names its key"
HYPR_LUA=0
hypr_release v7
update
HYPR_LUA=1
called "hyprctl -i testsig reload" && bad "a session that does not answer in Lua: no reload" || pass "a session that does not answer in Lua: no reload"
has "$T/out.txt" "log out and in to load the new config" && pass "a session that does not answer in Lua: log out and in" || bad "a session that does not answer in Lua: log out and in"
HYPR_SIG=""
hypr_release v8
update
HYPR_SIG=testsig
has "$T/out.txt" "no Hyprland is running" && pass "no Hyprland running: says so" || bad "no Hyprland running: says so"

# --- the doctor's Hyprland plugin check -----------------------------------------------
PLUGINS_BUILT_FOR="$T/built-for"
mkdir -p "$PLUGINS_BUILT_FOR" "$REPO/pkgbuilds"
echo 0.57.2 >"$PLUGINS_BUILT_FOR/hyprland-plugin-hyprfocus.built-for"
plugins() { # plugins <installed> <offered>: D_WARN after doctor_plugins
  HV="$1" SV="$2" D_WARN=0
  doctor_plugins >"$T/doc" 2>&1
}
plugins 0.57.2-1 0.57.2-1
expect_eq "plugins built for the installed and the offered hyprland: no warning" "$D_WARN" 0
plugins 0.57.2-1 0.58.0-1
expect_eq "Arch offers a newer hyprland: a warning before the upgrade" "$D_WARN" 1
has "$T/doc" "Arch has hyprland 0.58.0-1; plugin package hyprland-plugin-hyprfocus is built for 0.57.2" && pass "the warning names the version Arch has" || bad "the warning names the version Arch has"
plugins 0.58.0-1 0.58.0-1
expect_eq "hyprland upgraded past the plugin: a stale warning" "$D_WARN" 1
has "$T/doc" "is built for hyprland 0.57.2, hyprland is 0.58.0-1" && pass "the stale warning names both versions" || bad "the stale warning names both versions"
rm -f "$PLUGINS_BUILT_FOR/hyprland-plugin-hyprfocus.built-for"
mkdir -p "$REPO/pkgbuilds/hyprland-plugin-hyprfocus"
printf "pkgname=hyprland-plugin-hyprfocus\ndepends=('hyprland=0.57.2')\n" >"$REPO/pkgbuilds/hyprland-plugin-hyprfocus/PKGBUILD"
plugins 0.58.0-1 0.58.0-1
expect_eq "a package without the file: read by its pin" "$D_WARN" 1

if [ "$FAILS" -eq 0 ]; then
  echo "dram-update: all checks passed"
  exit 0
fi
echo "dram-update: $FAILS check(s) failed"
exit 1
