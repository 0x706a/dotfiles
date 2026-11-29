#!/usr/bin/env bash
# usage: mac-switch.sh [--dry-run] [-- <home-manager args>]
#
# Applies the Mac's own user layer, the Mac's `dram switch`: home-manager switch --flake
# ~/git/dotfiles#<user>@<mac> with a dated -b bak-<stamp>, where <mac> is this Mac's
# LocalHostName and modules/macs/<mac>.nix its file. While Home Manager is not installed it
# runs the home-manager that flake.lock pins, through nix run --inputs-from. After the
# switch it applies the current theme again with dram-theme (washi on the first switch),
# for bat, btop and yazi. It never runs a bare `home-manager switch`, which reads
# ~/.config/home-manager/home.nix and once tore down every link on a host.
#
# It refuses on anything but macOS; without Nix, when it prints the pinned install steps
# (Nix comes after the macOS 27 upgrade); when the LocalHostName names no file in
# modules/macs/ (rename the Mac first); when this clone is not ~/git/dotfiles, where the
# links point; and when the login shell is a /nix path, which a store that fails to mount
# after an update would leave with no shell at all.
#
#   --dry-run     build the generation and print its path; switch nothing
#   -- <args>     the rest goes to home-manager, such as -- --show-trace
#   -h, --help    this text
#
# needs:  macOS, Nix (the installer install/nix-install.sha256 pins), the clone at
#         ~/git/dotfiles; bash 3.2
# alone:  no: it builds this flake's homeConfigurations (flake.nix, modules/macs/)
# here:   by hand on the Mac (docs/platforms/macos/README.md, "The user layer")
# exit:   0 switched (or built) · 1 refused, or the build or switch failed · 2 bad usage
# see:    docs/platforms/macos/README.md, decisions/0030-mac-user-layer.md

# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT

DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    -h | --help)
      sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    --dry-run)
      DRY=1
      shift
      ;;
    --)
      shift
      break
      ;;
    *)
      sed -n '2s/^# \{0,1\}//p' "$0" >&2
      exit 2
      ;;
  esac
done

set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
die() {
  printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2
  exit 1
}
say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

[ "$(uname -s)" = Darwin ] || die "mac-switch.sh applies a Mac's own configuration; this is $(uname -s) (a host runs dram switch)"

# Nix: on PATH, or where the multi-user installer puts it (a macOS update can drop the
# hook from /etc/zshrc, which leaves it off PATH in zsh)
NIXBIN=/nix/var/nix/profiles/default/bin
command -v nix >/dev/null 2>&1 || PATH="$NIXBIN:$PATH"
if ! command -v nix >/dev/null 2>&1; then
  read -r sum url <"$REPO/install/nix-install.sha256"
  printf 'No Nix on this Mac (macOS %s). It comes after the macOS 27 upgrade, from the\n' "$(sw_vers -productVersion)" >&2
  printf 'installer the hosts run, pinned by sha256 in install/nix-install.sha256:\n\n' >&2
  printf '  curl -fsSL --proto =https --tlsv1.2 -o /tmp/nix-install %s\n' "$url" >&2
  printf '  echo "%s  /tmp/nix-install" | shasum -a 256 -c -\n' "$sum" >&2
  printf '  sh /tmp/nix-install --daemon --yes --no-channel-add\n\n' >&2
  printf 'then open a new terminal and run bash bin/mac-switch.sh again (docs/platforms/macos/README.md).\n' >&2
  exit 1
fi

# this Mac's own file, by its LocalHostName, as dram switch goes by /etc/hostname
MAC="$(scutil --get LocalHostName 2>/dev/null || true)"
FILE="$REPO/modules/macs/$MAC.nix"
[ -n "$MAC" ] && [ -f "$FILE" ] || die "no modules/macs/$MAC.nix for this Mac's LocalHostName '$MAC': name it lodge first (docs/platforms/macos/README.md, \"Renaming the Mac\")"
ME="$(sed -n 's/^[[:space:]]*user = "\([a-z_][a-z0-9_-]*\)";.*/\1/p' "$FILE" | head -1)"
ME="${ME:-pj}"
[ "$ME" = "$(id -un)" ] || die "modules/macs/$MAC.nix is $ME's, and this is $(id -un)"

# the links point into ~/git/dotfiles (modules/options.nix), whatever clone builds them
HOMEREPO="$(cd "$HOME/git/dotfiles" 2>/dev/null && pwd -P || true)"
[ "$HOMEREPO" = "$REPO" ] || die "this clone is $REPO, but the links point into ~/git/dotfiles: run it from there"

LOGIN="$(dscl . -read "/Users/$ME" UserShell 2>/dev/null | sed -n 's/^UserShell: //p')"
case "$LOGIN" in
  /nix/*) die "the login shell is $LOGIN, a /nix path: chsh -s /bin/zsh first (docs/platforms/macos/README.md)" ;;
esac

NIXF=(--extra-experimental-features 'nix-command flakes')
if command -v home-manager >/dev/null 2>&1; then
  HM=(home-manager)
else
  say "no home-manager on PATH yet: the one flake.lock pins, through nix run"
  HM=(nix "${NIXF[@]}" run --inputs-from "$REPO" home-manager --)
fi

TARGET="$REPO#$ME@$MAC"
if [ "$DRY" -eq 1 ]; then
  say "building $TARGET (nothing is switched)"
  "${HM[@]}" build --flake "$TARGET" "${NIXF[@]}" --no-out-link "$@"
  exit 0
fi
say "home-manager switch --flake $TARGET"
"${HM[@]}" switch --flake "$TARGET" "${NIXF[@]}" -b "bak-$(date +%Y%m%d-%H%M)" "$@"

# the theme's machine-state files (bat, btop, yazi) follow the current theme, which the
# first switch seeds to washi (modules/cli.nix)
cur="$(readlink "$HOME/.config/themes/current" 2>/dev/null || true)"
theme="${cur##*/}"
if [ -x "$HOME/.local/bin/dram-theme" ]; then
  bash "$HOME/.local/bin/dram-theme" "${theme:-washi}" || echo "dram-theme did not run: dram-theme washi"
fi
