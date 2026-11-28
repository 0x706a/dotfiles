#!/usr/bin/env bash
# usage: dram-checkpoint.sh
#
# Test tier T0 for dram's checkpoint releases (docs/operations/releases/README.md), any
# machine with bash and git: dram's own next_checkpoint and checkpoint_base, read out of
# dotfiles/.local/bin/dram, against a throwaway repo tagged v1, v2 (checkpoint) and v3 and
# a throwaway release file. A checkpoint counts from the switched build, so a run that
# checked out v2 or v3 and then failed before its switch still passes through v2.
# Changes nothing outside a temp dir. bin/check.sh runs it.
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
DRAM="$ROOT/dotfiles/.local/bin/dram"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
FAILS=0
ok() { echo "ok   $1"; }
bad() {
  echo "FAIL $1${2:+ — $2}"
  FAILS=$((FAILS + 1))
}
expect_eq() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "want '$3', got '$2'"; fi; }

# --- dram's functions, as dram defines them -----------------------------------------
fns="$(sed -n -e '/^g() {/p' -e '/^head_sha() {/p' -e '/^tag_is_checkpoint() {/p' -e '/^release_get() {/p' \
  -e '/^checkpoint_base() {/,/^}/p' -e '/^next_checkpoint() {/,/^}/p' "$DRAM")"
for f in g head_sha tag_is_checkpoint release_get checkpoint_base next_checkpoint; do
  grep -q "^$f() {" <<<"$fns" || bad "dram defines $f()" "not found in $DRAM"
done
[ "$FAILS" -eq 0 ] || exit 1
eval "$fns"

# --- a repo: v1, v2 (checkpoint), v3, and a commit on no tag's way -------------------
REPO="$T/repo"
RELEASE="$T/release"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
git init -q -b master "$REPO"
gc() { git -C "$REPO" -c user.name=t -c user.email=t@t -c commit.gpgsign=false -c tag.gpgsign=false "$@"; }
gc commit -q --allow-empty -m one && gc tag -a v1 -m "v1: plain"
gc commit -q --allow-empty -m two && gc tag -a v2 -m "v2: a migration" -m "checkpoint: every host must pass through this build before a later one."
gc commit -q --allow-empty -m three && gc tag -a v3 -m "v3: plain" -m "mentions the word checkpoint mid-sentence only"
gc checkout -q --orphan other && gc commit -q --allow-empty -m unrelated
UNRELATED="$(git -C "$REPO" rev-parse HEAD)"
sha() { git -C "$REPO" rev-parse "$1^{commit}"; }
at() { git -C "$REPO" checkout -q --detach "$1"; }
switched() { if [ -n "$1" ]; then echo "COMMIT=$1" >"$RELEASE"; else rm -f "$RELEASE"; fi; }
cp_to() { next_checkpoint "$1" || echo none; }

# --- the cases -----------------------------------------------------------------------
tag_is_checkpoint v2 && ok "v2's 'checkpoint:' paragraph marks it" || bad "v2's 'checkpoint:' paragraph marks it"
tag_is_checkpoint v3 && bad "the word inside a sentence does not mark v3" || ok "the word inside a sentence does not mark v3"

at v1 && switched ""
expect_eq "no release file: counted from the checkout (v1 -> v3 via v2)" "$(cp_to v3)" v2
at v1 && switched "$(sha v1)"
expect_eq "switched v1, at v1: v3 goes via v2" "$(cp_to v3)" v2
at v2 && switched "$(sha v1)"
expect_eq "switched v1, a failed run left the checkout at v2: still v2" "$(cp_to v3)" v2
at v3 && switched "$(sha v1)"
expect_eq "switched v1, a failed run left the checkout at v3: still v2" "$(cp_to v3)" v2
expect_eq "the base is the switched build" "$(checkpoint_base "$(sha v3)")" "$(sha v1)"
at v3 && switched "$(sha v2)"
expect_eq "switched v2: nothing left on the way to v3" "$(cp_to v3)" none
at v2 && switched "$(sha v2)"
expect_eq "switched at the checkpoint itself: nothing between" "$(cp_to v3)" none
at v1 && switched "$(sha v1)"
expect_eq "the checkpoint as the target is not 'between'" "$(cp_to v2)" none
at v1 && switched "$UNRELATED"
expect_eq "a switched commit off the way: back to the checkout (v1 -> v3 via v2)" "$(cp_to v3)" v2
expect_eq "a switched commit off the way: the base is HEAD" "$(checkpoint_base "$(sha v3)")" "$(sha v1)"
at v3 && switched "$UNRELATED"
expect_eq "a switched commit off the way, at v3: nothing" "$(cp_to v3)" none

if [ "$FAILS" -eq 0 ]; then
  echo "dram-checkpoint: all checks passed"
  exit 0
fi
echo "dram-checkpoint: $FAILS check(s) failed"
exit 1
