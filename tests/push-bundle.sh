#!/usr/bin/env bash
# usage: push-bundle.sh
#
# Test tier T0 for what a push and an installer's clone carry (docs/operations/releases/pushes.md),
# any machine with bash and git: install/lib/bundle.sh, bin/push-host.sh against a stand-in ssh,
# and bin/serve-clone.sh --out, all in a throwaway repo whose master carries the tags v1 and v2
# and whose other tags (one annotated, one lightweight) reach a history master does not. Only
# master and v1 and v2 may travel, and none of the other history's objects; a bundle made the
# old way (`--tags`) or carrying a second branch is refused. Changes nothing outside a temp dir.
# bin/check.sh runs it.
#
#   -h, --help    this text
#
# exit: 0 every check passed · 1 a check failed · 2 bad usage
# see: install/lib/bundle.sh, bin/push-host.sh, bin/serve-clone.sh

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

# --- a repo: master tagged v1 and v2; tags on a history master never reaches --------
R="$T/repo"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
git init -q -b master "$R"
gc() { git -C "$R" -c user.name=t -c user.email=t@t -c commit.gpgsign=false -c tag.gpgsign=false "$@"; }
mkdir -p "$R/bin" "$R/install/lib"
cp "$ROOT/bin/push-host.sh" "$ROOT/bin/serve-clone.sh" "$R/bin/"
cp "$ROOT/install/lib/bundle.sh" "$ROOT/install/lib/roles.sh" "$R/install/lib/"
gc add -A && gc commit -q -m one && gc tag -a v1 -m "v1"
echo two >"$R/two" && gc add two && gc commit -q -m two && gc tag -a v2 -m "v2"
gc checkout -q --orphan archive
echo private >"$R/private" && gc add private && gc commit -q -m private
PRIV="$(git -C "$R" rev-parse HEAD)"
gc tag -a v0.1 -m "an archive tag" && gc tag v0.2
gc checkout -q -f master && gc branch -q -D archive
gc branch -q other v1
want="refs/heads/master refs/tags/v1 refs/tags/v2"
# the refs a bundle carries, sorted, on one line
heads() { git -C "$R" bundle list-heads "$1" | awk '{print $2}' | sort | tr '\n' ' ' | sed 's/ $//'; }
# no_private <what> <bundle>: the bundle, fetched whole into an empty bare repo, holds no
# object of the archive's history
no_private() {
  rm -rf "$T/u" && git init -q --bare "$T/u"
  if ! git -C "$T/u" fetch -q "$2" 'refs/*:refs/*' 2>"$T/err"; then
    bad "$1: no object of the archive's history" "the bundle does not fetch: $(cat "$T/err")"
  elif git -C "$T/u" cat-file -e "$PRIV^{commit}" 2>/dev/null; then
    bad "$1: no object of the archive's history" "it holds $PRIV"
  else
    ok "$1: no object of the archive's history"
  fi
}

# --- install/lib/bundle.sh -----------------------------------------------------------
# shellcheck source=install/lib/bundle.sh
. "$ROOT/install/lib/bundle.sh"
if bundle_history "$R" master "$T/new.bundle" 2>"$T/err"; then
  expect_eq "bundle_history: master and the tags merged into it" "$(heads "$T/new.bundle")" "$want"
  no_private bundle_history "$T/new.bundle"
else
  bad "bundle_history makes a bundle" "$(cat "$T/err")"
fi
git -C "$R" bundle create -q "$T/old.bundle" master --tags
if bundle_check "$R" master "$T/old.bundle" 2>"$T/err"; then
  bad "bundle_check refuses a --tags bundle (it carries v0.1 and v0.2)"
else
  case "$(cat "$T/err")" in
    *v0.1*v0.2* | *v0.2*v0.1*) ok "bundle_check refuses a --tags bundle and names v0.1 and v0.2" ;;
    *) bad "bundle_check names the tags it refuses" "$(cat "$T/err")" ;;
  esac
fi
git -C "$R" bundle create -q "$T/two.bundle" master other
if bundle_check "$R" master "$T/two.bundle" 2>/dev/null; then bad "bundle_check refuses a second branch"; else ok "bundle_check refuses a second branch"; fi
if bundle_check "$R" master "$T/new.bundle" 2>"$T/err"; then ok "bundle_check passes bundle_history's bundle"; else bad "bundle_check passes bundle_history's bundle" "$(cat "$T/err")"; fi

# --- bin/push-host.sh, through a stand-in ssh that keeps what it is sent -------------
mkdir "$T/stub"
cat >"$T/stub/ssh" <<'EOF'
#!/bin/sh
# the bundle arrives as `ssh <target> 'cat > /tmp/dotfiles.bundle'`; the host side is skipped
for a; do last="$a"; done
case "$last" in
  *"cat > /tmp/dotfiles.bundle"*) cat >"$PUSHED" ;;
  *) cat >/dev/null ;;
esac
exit 0
EOF
chmod +x "$T/stub/ssh"
if PUSHED="$T/pushed.bundle" PATH="$T/stub:$PATH" bash "$R/bin/push-host.sh" t@host master >"$T/out" 2>&1; then
  expect_eq "push-host.sh: the bundle sent is master and the tags merged into it" "$(heads "$T/pushed.bundle")" "$want"
  no_private push-host.sh "$T/pushed.bundle"
else
  bad "push-host.sh pushes through the stand-in ssh" "$(tr '\n' ' ' <"$T/out")"
fi

# --- bin/serve-clone.sh --out: the installer's tar -----------------------------------
if bash "$R/bin/serve-clone.sh" --out "$T/clone.tar" >"$T/out" 2>&1; then
  mkdir "$T/clone" && tar -xf "$T/clone.tar" -C "$T/clone"
  expect_eq "serve-clone.sh: the clone's tags are v1 and v2" "$(git -C "$T/clone" tag -l | tr '\n' ' ' | sed 's/ $//')" "v1 v2"
  expect_eq "serve-clone.sh: the clone's one branch is master" "$(git -C "$T/clone" for-each-ref --format='%(refname)' refs/heads refs/remotes | tr '\n' ' ' | sed 's/ $//')" "refs/heads/master"
  if git -C "$T/clone" cat-file -e "$PRIV^{commit}" 2>/dev/null; then bad "serve-clone.sh: no object of the archive's history"; else ok "serve-clone.sh: no object of the archive's history"; fi
  if grep -q 'with 2 tag(s)' "$T/out"; then ok "serve-clone.sh counts the tags it carries"; else bad "serve-clone.sh counts the tags it carries" "$(head -1 "$T/out")"; fi
else
  bad "serve-clone.sh --out writes the tar" "$(tr '\n' ' ' <"$T/out")"
fi

if [ "$FAILS" -eq 0 ]; then
  echo "push-bundle: all checks passed"
  exit 0
fi
echo "push-bundle: $FAILS check(s) failed"
exit 1
