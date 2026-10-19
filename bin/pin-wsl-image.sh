#!/usr/bin/env bash
# usage: pin-wsl-image.sh <version> [--verify-only]
#
# Pins the official Arch Linux WSL image the clones are made from (decisions/0021,
# docs/platforms/wsl/README.md): downloads archlinux-<version>.wsl and its Sigstore bundle from
# the Arch mirror into ~/.cache/dram/wsl, verifies the signature with cosign (the bundle is
# signed by the archlinux-wsl project's GitLab CI: issuer https://gitlab.archlinux.org,
# identity https://gitlab.archlinux.org/archlinux/archlinux-wsl/...), computes the sha256 and
# writes the archlinux line of install/windows/wsl-image.pin. Without cosign it prints the
# command to run and still writes the pin, so the signature check is yours to do. Runs on the
# Mac; the image stays in the cache, never in the repo (118 MB). The wsl role stages the pin
# on the PC, where dram-windows/wsl.ps1 downloads the same URL and refuses it unless its sha256
# is the pinned one. The version is the mirror's directory name: 2026.10.01.179549 (monthly;
# https://geo.mirror.pkgbuild.com/wsl/ lists them).
#
#   <version>        the image to pin (a directory of https://geo.mirror.pkgbuild.com/wsl/)
#   --verify-only    download and verify, print the sha256, write nothing
#   -h, --help       this text
#
# needs:  curl, cosign (sigstore/cosign 2.5 or newer, for the v0.3 bundle format; brew install cosign),
#         sha256sum or shasum
# alone:  yes: it writes one line of a pin file whose format is "<id> <url> <sha256>"
# here:   by hand on the Mac at the monthly image, then bin/render-windows.sh and a commit
# exit:   0 pinned (or verified) · 1 a download, the signature or the pin write failed · 2 bad usage
# see:    docs/platforms/wsl/README.md, install/windows/wsl-image.pin

# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT

VERSION="" VERIFY_ONLY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --verify-only) VERIFY_ONLY=1 ;;
    -h | --help)
      sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    -* | "")
      sed -n '2s/^# \{0,1\}//p' "$0" >&2
      exit 2
      ;;
    *)
      [ -z "$VERSION" ] || {
        sed -n '2s/^# \{0,1\}//p' "$0" >&2
        exit 2
      }
      VERSION="$1"
      ;;
  esac
  shift
done
[ -n "$VERSION" ] || {
  sed -n '2s/^# \{0,1\}//p' "$0" >&2
  exit 2
}
case "$VERSION" in
  *[!0-9.]*)
    echo "version '$VERSION' is not a mirror directory name (digits and dots: 2026.10.01.179549)" >&2
    exit 2
    ;;
esac

set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PIN="$REPO/install/windows/wsl-image.pin"
MIRROR="https://geo.mirror.pkgbuild.com/wsl"
URL="$MIRROR/$VERSION/archlinux-$VERSION.wsl"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/dram/wsl"
IMAGE="$CACHE/archlinux-$VERSION.wsl"
BUNDLE="$IMAGE.bundle"
ISSUER="https://gitlab.archlinux.org"
IDENTITY='^https://gitlab.archlinux.org/archlinux/archlinux-wsl/'
say() { printf '\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
ok() { printf '\033[1;32m[ok]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die() {
  printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2
  exit 1
}
sha256() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1"; else shasum -a 256 "$1"; fi | awk '{print $1}'; }

# --- the image and its bundle, once ---------------------------------------------------------
say "archlinux-$VERSION.wsl from $MIRROR/$VERSION"
mkdir -p "$CACHE" || die "cannot create $CACHE"
for f in "$IMAGE" "$BUNDLE"; do
  if [ -s "$f" ]; then
    ok "$(basename "$f") cached in $CACHE"
    continue
  fi
  curl -fsSL --retry 3 -o "$f.part" "$MIRROR/$VERSION/$(basename "$f")" || {
    rm -f "$f.part"
    die "could not download $MIRROR/$VERSION/$(basename "$f") (is $VERSION a directory of $MIRROR/?)"
  }
  mv "$f.part" "$f"
  ok "$(basename "$f") downloaded"
done
# the mirror's own checksum file, when it has one: a mismatch is a broken download, not a pin
if curl -fsSL -o "$IMAGE.SHA256" "$URL.SHA256" 2>/dev/null; then
  listed="$(awk '{print $1}' "$IMAGE.SHA256" | head -1)"
  [ "$listed" = "$(sha256 "$IMAGE")" ] || die "the mirror's .SHA256 ($listed) is not the download's: download again"
  ok "the mirror's .SHA256 matches the download"
fi

# --- the signature: the archlinux-wsl CI through Sigstore -----------------------------------
say "the Sigstore signature (cosign verify-blob)"
if command -v cosign >/dev/null 2>&1; then
  cosign verify-blob --bundle "$BUNDLE" --certificate-oidc-issuer "$ISSUER" --certificate-identity-regexp "$IDENTITY" "$IMAGE" \
    || die "cosign refused the signature of $IMAGE: do not pin it (a changed CI, a tampered mirror, or a cosign too old for the v0.3 bundle format)"
  ok "signed by the archlinux-wsl CI (issuer $ISSUER)"
else
  warn "cosign is not installed (brew install cosign): the signature is not checked here. To check it yourself:"
  echo "    cosign verify-blob --bundle $BUNDLE \\"
  echo "      --certificate-oidc-issuer $ISSUER --certificate-identity-regexp '$IDENTITY' $IMAGE"
fi

# --- the pin --------------------------------------------------------------------------------
SUM="$(sha256 "$IMAGE")"
say "sha256 $SUM"
if [ "$VERIFY_ONLY" -eq 1 ]; then
  echo "archlinux  $URL  $SUM"
  ok "verified only; $PIN unchanged"
  exit 0
fi
[ -f "$PIN" ] || die "no $PIN (its header describes the format)"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
awk -v line="archlinux  $URL  $SUM" '$1 == "archlinux" { print line; done = 1; next } { print } END { if (!done) print line }' "$PIN" >"$TMP" || die "could not rewrite $PIN"
if cmp -s "$TMP" "$PIN"; then
  ok "$PIN already pins $VERSION"
else
  cp "$TMP" "$PIN" || die "could not write $PIN"
  ok "$PIN: archlinux $VERSION ($SUM)"
  echo "    next: bin/render-windows.sh (the wsl role stages the pin), then commit; wsl.ps1 on the PC downloads the pinned file"
fi
exit 0
