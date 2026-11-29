#!/usr/bin/env bash
# usage: register-waivers.sh
#
# Test tier T0 for the waiver dates of packages/register.tsv (decisions/0013), any machine
# with bash and python3: bin/check-register.py, copied into a throwaway tree with a register
# of its own, run with --today on the days around its waivers' dates. A waiver warns from 30
# days before its date, with the date, and still passes on the day itself; from the day after,
# it fails. Changes nothing outside a temp dir. bin/check.sh runs it.
#
#   -h, --help    this text
#
# exit: 0 every check passed · 1 a check failed · 2 bad usage
# see: bin/check-register.py, docs/security/software-supply/register.md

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
FAILS=0
ok() { echo "ok   $1"; }
bad() {
  echo "FAIL $1${2:+ — $2}"
  FAILS=$((FAILS + 1))
}
expect_eq() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "want '$3', got '$2'"; fi; }

# --- a tree: five Arch names and one Windows name, four waivers on three dates ---------
R="$T/repo"
mkdir -p "$R/bin" "$R/packages/roles" "$R/packages/winget" "$R/pkgbuilds" "$R/modules"
cp "$ROOT/bin/check-register.py" "$R/bin/"
printf '%s\n' alpha bravo charlie delta echo >"$R/packages/base.txt"
printf 'winget:Example.App\n' >"$R/packages/winget/base.txt"
: >"$R/pkgbuilds/manifest.txt"
: >"$R/pkgbuilds/BUILD-ONLY"
: >"$R/packages/ghidra-extensions.tsv"
{
  printf 'alpha\tpass\t-\tthe rules met\n'
  printf 'bravo\twaiver\t2027-10-10\ta test waiver\n'
  printf 'charlie\twaiver\t2027-10-12\ta test waiver\n'
  printf 'delta\twaiver\t2027-12-01\ta test waiver\n'
  printf 'echo\twaiver\t2027-10-10\ta test waiver\n'
  printf 'winget:Example.App\twaiver\t2027-10-10\ta test waiver\n'
} >"$R/packages/register.tsv"

# run <day>: the checker's output as of <day> in $T/out, its exit status in RC
run() {
  python3 -I "$R/bin/check-register.py" --today "$1" >"$T/out" 2>&1
  RC=$?
}
# the WARN line about waivers falling due ("" when none), and the expired waivers' names
due() { grep -E '^WARN [0-9]+ waiver\(s\) fall due' "$T/out" | sed 's/ Each fails.*//'; }
wdue() { grep -E '^WARN Windows: [0-9]+ waiver\(s\) fall due' "$T/out" | sed 's/ Each fails.*//'; }
expired() { sed -n 's/^FAIL waiver for \([^ ]*\) expired .*/\1/p' "$T/out" | tr '\n' ' ' | sed 's/ $//'; }

run 2027-09-09
expect_eq "31 days before: no waiver falls due" "$(due)$(wdue)" ""
expect_eq "31 days before: exit 0" "$RC" 0
run 2027-09-10
expect_eq "30 days before: bravo and echo warn, with their date" "$(due)" \
  "WARN 2 waiver(s) fall due within 30 days — 2027-10-10 (in 30 days): bravo echo."
expect_eq "30 days before: the Windows waiver warns on its own line" "$(wdue)" \
  "WARN Windows: 1 waiver(s) fall due within 30 days — 2027-10-10 (in 30 days): winget:Example.App."
expect_eq "30 days before: a warning, not a failure (exit 0)" "$RC" 0
run 2027-10-10
expect_eq "on the date: still in date, listed by date" "$(due)" \
  "WARN 3 waiver(s) fall due within 30 days — 2027-10-10 (today): bravo echo; 2027-10-12 (in 2 days): charlie."
expect_eq "on the date: nothing expired" "$(expired)" ""
expect_eq "on the date: exit 0" "$RC" 0
run 2027-10-11
expect_eq "the day after: bravo, echo and the Windows waiver fail" "$(expired)" "bravo echo winget:Example.App"
expect_eq "the day after: charlie still only warns" "$(due)" \
  "WARN 1 waiver(s) fall due within 30 days — 2027-10-12 (in 1 day): charlie."
expect_eq "the day after: exit 1" "$RC" 1
run 2027-11-01
expect_eq "delta, 30 days ahead, warns as the others fail" "$(due)" \
  "WARN 1 waiver(s) fall due within 30 days — 2027-12-01 (in 30 days): delta."
python3 -I "$R/bin/check-register.py" --today 2027-13-01 >/dev/null 2>&1
expect_eq "--today with no date in it: exit 2" "$?" 2

if [ "$FAILS" -eq 0 ]; then
  echo "register-waivers: all checks passed"
  exit 0
fi
echo "register-waivers: $FAILS check(s) failed"
exit 1
