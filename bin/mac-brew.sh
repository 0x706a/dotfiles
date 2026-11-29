#!/usr/bin/env bash
# usage: mac-brew.sh [--apply]
#
# Shows how the Mac's Homebrew differs from packages/brew/Brewfile, the list of what lodge
# needs with or without Nix: each formula and cask the list declares that is not installed,
# and each formula or cask installed on request that the list does not declare. The second
# kind is mine to keep, to add to the list with its register row, or to uninstall by hand;
# this script never removes anything. With --apply it then runs
# `brew bundle install --no-upgrade` on the list, which installs what is missing and upgrades
# nothing. Homebrew runs with HOMEBREW_NO_ANALYTICS=1 here. Runs on the Mac only.
#
#   --apply       install what the list declares and the Mac lacks (brew bundle)
#   -h, --help    this text
#
# needs:  macOS, Homebrew 7 (brew bundle is built in); bash 3.2 and the BSD tools
# alone:  yes: point BREWFILE at a Brewfile of your own that holds brew "<name>" and
#         cask "<name>" lines only
# here:   by hand on the Mac (docs/platforms/macos/README.md, "Rebuild the Mac");
#         bin/check-register.py holds each line of the list to a register row
# exit:   0 every declared name is installed (after --apply: brew bundle succeeded) ·
#         1 a declared name is missing, brew failed, or this is not a Mac · 2 bad usage
# see:    docs/platforms/macos/README.md, packages/brew/README.md

# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT

APPLY=0
case "${1:-}" in
  "") ;;
  --apply) APPLY=1 ;;
  -h | --help)
    sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  *)
    sed -n '2s/^# \{0,1\}//p' "$0" >&2
    exit 2
    ;;
esac
[ $# -le 1 ] || {
  sed -n '2s/^# \{0,1\}//p' "$0" >&2
  exit 2
}

set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BREWFILE="${BREWFILE:-$REPO/packages/brew/Brewfile}"
export HOMEBREW_NO_ANALYTICS=1

[ "$(uname -s)" = Darwin ] || {
  echo "mac-brew.sh runs on the Mac; this is $(uname -s)" >&2
  exit 1
}
command -v brew >/dev/null 2>&1 || {
  echo "no brew on PATH: install Homebrew first (docs/platforms/macos/README.md, \"Rebuild the Mac\")" >&2
  exit 1
}
[ -f "$BREWFILE" ] || {
  echo "no list at $BREWFILE" >&2
  exit 1
}

T="$(mktemp -d "${TMPDIR:-/tmp}/mac-brew.XXXXXX")"
trap 'rm -rf "$T"' EXIT
# the list's names, one file per kind; bin/check-register.py fails any other line shape
sed -n 's/^[[:space:]]*brew "\([^"]*\)"[[:space:]]*$/\1/p' "$BREWFILE" | sort -u >"$T/want.brew"
sed -n 's/^[[:space:]]*cask "\([^"]*\)"[[:space:]]*$/\1/p' "$BREWFILE" | sort -u >"$T/want.cask"
# installed: every formula (one the list names may have come as a dependency) and the ones
# asked for by name; every cask is asked for by name
brew list --formula -1 | sort -u >"$T/have.brew"
brew list --formula --installed-on-request -1 | sort -u >"$T/asked.brew"
brew list --cask -1 | sort -u >"$T/have.cask"

missing=0
for kind in brew cask; do
  case "$kind" in brew) what=formula asked="$T/asked.brew" ;; *) what=cask asked="$T/have.cask" ;; esac
  lack="$(comm -23 "$T/want.$kind" "$T/have.$kind" | tr '\n' ' ')"
  extra="$(comm -13 "$T/want.$kind" "$asked" | tr '\n' ' ')"
  if [ -n "$lack" ]; then
    missing=1
    printf '[missing] %s in the list, not installed: %s\n' "$what" "$lack"
  else
    printf '[ok] every %s in the list is installed (%s)\n' "$what" "$(wc -l <"$T/want.$kind" | tr -d ' ')"
  fi
  [ -z "$extra" ] || printf '[not listed] %s installed by hand, not in the list: %s\n' "$what" "$extra"
done

if [ "$APPLY" -eq 0 ]; then
  [ "$missing" -eq 0 ] || echo "bash bin/mac-brew.sh --apply installs what is missing"
  exit "$missing"
fi
echo "brew bundle install --no-upgrade --file $BREWFILE"
brew bundle install --no-upgrade --file "$BREWFILE"
