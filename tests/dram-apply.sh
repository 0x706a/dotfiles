#!/usr/bin/env bash
# usage: dram-apply.sh
#
# Test tier T0 for the inputs dram apply plans from (decisions/0008), any machine with bash:
# dotfiles/.local/bin/dram sourced, against a throwaway repo with one host file, three
# packages lists, a stand-in bin/pkgs.sh and the three system/*.tsv tables, and stand-ins
# for pacman, sudo and systemctl first on PATH. apply_declared dies when bin/pkgs.sh list
# --install fails, so no plan is made without the [dram] every-host set; --prune refuses
# when that set comes back empty; a missing table stops the plan, and dram doctor warns
# instead. Then the real bin/pkgs.sh: an empty set exits 0, a missing manifest exits 1.
# Changes nothing outside a temp dir. bin/check.sh runs it.
#
#   -h, --help    this text
#
# exit: 0 every check passed · 1 a check failed · 2 bad usage
# see: dotfiles/.local/bin/dram (cmd_apply), docs/operations/dram/README.md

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

# --- the stand-ins: sudo only records, pacman answers from a fixed host -------------
S="$T/stubs"
mkdir -p "$S"
export CALLS="$T/calls" PKGS_MODE=ok
: >"$CALLS"
printf '#!/bin/sh\necho "sudo $*" >>"$CALLS"\nexit 0\n' >"$S/sudo"
printf '#!/bin/sh\nexit 0\n' >"$S/systemctl" # every declared unit is enabled
cat >"$S/pacman" <<'EOF'
#!/bin/sh
case "$1" in
  -Qqe) printf 'bash\ngit\nlinux\nneovim\nproton-pass-cli\nstray\n' ;; # the explicit packages
  -T) exit 0 ;;                                                         # every declared one installed
  *) exit 1 ;;
esac
EOF
chmod +x "$S"/*

# --- a repo with one host: base + metal + the dev role, and one [dram] name ----------
R="$T/repo"
mkdir -p "$R/install/lib" "$R/modules/hosts" "$R/packages/roles" "$R/bin" "$R/system"
cp "$ROOT/install/lib/detect.sh" "$ROOT/install/lib/roles.sh" "$R/install/lib/"
echo 'dram.roles = [ "dev" ];' >"$R/modules/hosts/testhost.nix"
printf 'bash\ngit\n' >"$R/packages/base.txt"
printf 'linux\n' >"$R/packages/metal.txt"
printf 'neovim\n' >"$R/packages/roles/dev.txt"
cat >"$R/bin/pkgs.sh" <<'EOF'
#!/bin/sh
case "$PKGS_MODE" in
  fail) echo "[x] no pkgbuilds/manifest.txt: the [dram] names are unknown" >&2 && exit 1 ;;
  empty) exit 0 ;;
esac
echo proton-pass-cli
EOF
printf '# unit\trole\nsshd.service\tbase\n' >"$R/system/units.tsv"
printf '# source\ttarget\trole\thook\n' >"$R/system/files.tsv"
printf '# role\tscript\tmode\twhen\tnote\n' >"$R/system/apply-hooks.tsv"

# --- dram, sourced -------------------------------------------------------------------
export HOME="$T/home" DRAM_FORM=desktop DRAM_CPU=unknown DRAM_GPUS=""
mkdir -p "$HOME"
# shellcheck source=/dev/null
. "$ROOT/dotfiles/.local/bin/dram" || {
  echo "FAIL dotfiles/.local/bin/dram does not source"
  exit 1
}
export PATH="$S:$PATH"
# shellcheck disable=SC2034 # dram's settings, read by its functions
REPO="$R" HOST=testhost
libs_load

FAILS=0
pass() { echo "ok   $1"; }
bad() {
  echo "FAIL $1${2:+ — $2}"
  FAILS=$((FAILS + 1))
}
expect_eq() { if [ "$2" = "$3" ]; then pass "$1"; else bad "$1" "want '$3', got '$2'"; fi; }
has() { grep -qF -- "$2" "$1"; } # has <file> <text>
# apply [args]: one dram apply in a subshell (it exits on die), output in $T/out.txt
apply() {
  : >"$CALLS"
  (cmd_apply "$@") </dev/null >"$T/out" 2>&1
  RC=$?
  sed "s/$(printf '\033')\[[0-9;]*m//g" "$T/out" >"$T/out.txt"
}

# --- the plan with the [dram] set -----------------------------------------------------
declared="$(apply_declared 2>"$T/err")"
expect_eq "the declared set: base, metal, the role, the [dram] every-host set" "$(printf '%s\n' "$declared" | paste -sd' ' -)" "bash git linux neovim proton-pass-cli"
apply --dry-run
expect_eq "dram apply --dry-run exits 0" "$RC" 0
has "$T/out.txt" "stray" && pass "the undeclared package is reported" || bad "the undeclared package is reported"

# --- (b) bin/pkgs.sh list --install fails: no plan -------------------------------------
PKGS_MODE=fail
if declared="$(apply_declared 2>"$T/err")"; then
  bad "apply_declared dies when bin/pkgs.sh list --install fails" "it printed: $(paste -sd' ' - <<<"$declared")"
else pass "apply_declared dies when bin/pkgs.sh list --install fails"; fi
has "$T/err" "bin/pkgs.sh list --install failed" && pass "apply_declared says why" || bad "apply_declared says why"
apply --dry-run
expect_eq "dram apply stops when the [dram] set cannot be read" "$RC" 1
has "$T/out.txt" "declared package names" && bad "no plan is made without the [dram] set" || pass "no plan is made without the [dram] set"
apply --dry-run --prune
expect_eq "dram apply --prune stops when the [dram] set cannot be read" "$RC" 1
# shellcheck disable=SC2034 # the doctor's settings, read by dok and dwarn
D_BRIEF=0 D_WARN=0
doctor_declared >"$T/doc" 2>&1
[ "$D_WARN" -ge 1 ] && pass "dram doctor warns when the declared set cannot be read" || bad "dram doctor warns when the declared set cannot be read"

# --- (b) the [dram] set comes back empty: --prune refuses ------------------------------
PKGS_MODE=empty
apply --dry-run --prune
expect_eq "dram apply --prune refuses an empty [dram] set" "$RC" 1
has "$T/out.txt" "--prune refused: the [dram] every-host set" && pass "the refusal says why" || bad "the refusal says why"
has "$T/out.txt" "will be pruned" && bad "the refusal comes before the plan" || pass "the refusal comes before the plan"
apply --dry-run
expect_eq "without --prune an empty [dram] set still plans" "$RC" 0
has "$T/out.txt" "proton-pass-cli" && pass "and shows the [dram] package as undeclared, which --prune would remove" || bad "and shows the [dram] package as undeclared, which --prune would remove"
expect_eq "nothing ran under sudo" "$(wc -l <"$CALLS" | tr -d ' ')" 0
PKGS_MODE=ok

# --- a table is missing: the plan stops, the doctor warns ------------------------------
mv "$R/system/units.tsv" "$T/units.tsv"
apply --dry-run
expect_eq "dram apply stops when system/units.tsv is missing" "$RC" 1
has "$T/out.txt" "system/units.tsv is missing" && pass "the stop names the table" || bad "the stop names the table"
D_WARN=0
doctor_declared >"$T/doc" 2>&1
[ "$D_WARN" -ge 1 ] && pass "dram doctor warns about the missing table and goes on" || bad "dram doctor warns about the missing table and goes on"
mv "$T/units.tsv" "$R/system/units.tsv"
mv "$R/system/apply-hooks.tsv" "$T/apply-hooks.tsv"
apply --dry-run
expect_eq "dram apply stops when system/apply-hooks.tsv is missing" "$RC" 1
mv "$T/apply-hooks.tsv" "$R/system/apply-hooks.tsv"
printf '# only a comment\n' >"$R/system/files.tsv"
apply --dry-run
expect_eq "a table with no rows is not a missing one" "$RC" 0

# --- the real bin/pkgs.sh list: an empty set is an answer, a missing manifest is not ---
P="$T/pk"
mkdir -p "$P/bin" "$P/pkgbuilds" "$P/packages"
cp "$ROOT/bin/pkgs.sh" "$P/bin/"
printf '# name=version\nfoo=1.0\nbar=2.0\n' >"$P/pkgbuilds/manifest.txt"
printf 'foo\nbar\n' >"$P/packages/base.txt"
out="$(bash "$P/bin/pkgs.sh" list --install 2>&1)"
expect_eq "pkgs.sh list --install: every name claimed is an empty set, exit 0" "$?:$out" "0:"
rm "$P/packages/base.txt"
out="$(bash "$P/bin/pkgs.sh" list --install 2>&1)"
expect_eq "pkgs.sh list --install: none claimed lists both" "$?:$(paste -sd' ' - <<<"$out")" "0:foo bar"
rm "$P/pkgbuilds/manifest.txt"
bash "$P/bin/pkgs.sh" list --install >/dev/null 2>&1
expect_eq "pkgs.sh list --install: a missing manifest exits 1" "$?" 1

if [ "$FAILS" -eq 0 ]; then
  echo "dram-apply: all checks passed"
  exit 0
fi
echo "dram-apply: $FAILS check(s) failed"
exit 1
