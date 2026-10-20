#!/usr/bin/env bash
# usage: render-windows.sh [HOST...] [--check] [--lock] [--out DIR [--schema 0.2|0.3]]
#
# Renders each Windows host of windows/hosts/ (default: every one) from the flake into
# windows/build/<HOST>/ (decisions/0020, docs/platforms/windows/renderer.md): its winget
# configuration documents, one per phase and scope, manifest.json (what the converge runs, in
# order, and every file it stages with its sha256) and inputs.json (every repo file the render
# read). Commit the result: install/windows/apply-windows.sh applies a committed build and
# refuses a stale one. Nix evaluates where it is installed (Arch); on the Mac in a throwaway
# nixos/nix container under Colima (decisions/log.md#d26; DOCKER_CONTEXT, default colima), fed
# the tracked files on stdin - what a host's flake sees - with its downloads cached in the
# docker volume dram-nix-cache. When
# install/windows/fonts.pin has moved past install/windows/fonts.lock, the lock is written again
# first (the pinned downloads, cached in ~/.cache/dram/fonts; bsdtar), since Nix downloads
# nothing and the manifest lists every font file.
#
#   --check     no Nix, no network: every committed build is current (each file of its
#               inputs.json hashed again, the directories it read listed again from git, the
#               Markdown pages in them aside) and every host file has a build;
#               bin/check.sh §19 runs it
#   --lock      write install/windows/fonts.lock again even if fonts.pin has not moved
#   --out DIR   write each build to DIR/<HOST>/ instead of windows/build/<HOST>/, and check
#               nothing: a render to read beside the committed one. DIR is outside windows/,
#               and DIR/<HOST>/ empty or an earlier render (it holds a manifest.json)
#   --schema S  with --out: the documents in winget's schema S, 0.2 or 0.3 (DSC 3's document,
#               windows/render-dsc3.nix), whatever the host's windows.schema says;
#               tests/windows-dsc3.sh renders cabin-win with --schema 0.3
#   -h, --help  this text
#
# exit: 0 rendered, or current · 1 a stale build, a failed lock or a failed render · 2 bad usage
# see: windows/default.nix, docs/platforms/windows/renderer.md

usage_error() {
  [ -n "${1:-}" ] && printf 'render-windows.sh: %s\n' "$1" >&2
  sed -n '2s/^# \{0,1\}//p' "$0" >&2
  exit 2
}
CHECK=0 LOCK=0 HOSTS="" OUTDIR="" SCHEMA=""
while [ $# -gt 0 ]; do
  case "$1" in
    --check) CHECK=1 ;;
    --lock) LOCK=1 ;;
    --out | --schema)
      [ $# -ge 2 ] && [ -n "$2" ] || usage_error "$1 takes a value"
      if [ "$1" = --out ]; then OUTDIR="$2"; else SCHEMA="$2"; fi
      shift
      ;;
    -h | --help)
      sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    -* | "") usage_error ;;
    *) HOSTS="$HOSTS $1" ;;
  esac
  shift
done
case "$SCHEMA" in "" | 0.2 | 0.3) ;; *) usage_error "--schema is 0.2 or 0.3, not $SCHEMA" ;; esac
[ -z "$SCHEMA" ] || [ -n "$OUTDIR" ] || usage_error "--schema needs --out: windows/build holds each host's own schema"
[ "$CHECK" = 0 ] || [ -z "$OUTDIR" ] || usage_error "--check reads windows/build; it takes no --out"
# a relative DIR is the caller's, read before the cd below
case "$OUTDIR" in "" | /*) ;; *) OUTDIR="$PWD/$OUTDIR" ;; esac

set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO" || exit 1
# colour only on a terminal, and never under NO_COLOR
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  say() { printf '\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
  die() {
    printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2
    exit 1
  }
else
  say() { printf '\n==> %s\n' "$*"; }
  die() {
    printf '[x] %s\n' "$*" >&2
    exit 1
  }
fi
ALL="$(for f in windows/hosts/*.nix; do [ -f "$f" ] && basename "$f" .nix; done)"
[ -n "$HOSTS" ] || HOSTS="$ALL"
for h in $HOSTS; do
  printf '%s\n' "$ALL" | grep -qxF "$h" || die "no windows/hosts/$h.nix"
done
# --out: anywhere outside windows/, so neither a committed build nor the render's inputs move
ROOT=windows/build
if [ -n "$OUTDIR" ]; then
  real() { python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$1"; }
  OUTDIR="$(real "$OUTDIR")"
  case "$OUTDIR/" in "$(real "$REPO/windows")/"*) usage_error "--out $OUTDIR is inside windows/: give a directory outside it" ;; esac
  mkdir -p "$OUTDIR" || die "could not make $OUTDIR"
  ROOT="$OUTDIR"
fi

# --- the check: no Nix, no network ------------------------------------------------------
# inputs.json lists every file the render read with its sha256, and the directories it read
# whole; git ls-files is what the flake sees of them (tracked files only)
check() {
  # shellcheck disable=SC2086 # host names have no spaces
  python3 - "$@" <<'EOF'
import hashlib, json, os, subprocess, sys

def sha(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()

tracked = [p for p in subprocess.run(["git", "ls-files", "-z"], capture_output=True, check=True,
           text=True).stdout.split("\0") if p and os.path.lexists(p)]
hosts = sys.argv[1:]
# no windows/hosts/ at all once the last Windows PC is forgotten (bin/forget-host.sh --windows)
known = sorted(f[:-4] for f in os.listdir("windows/hosts") if f.endswith(".nix")) \
    if os.path.isdir("windows/hosts") else []
built = sorted(d for d in os.listdir("windows/build") if os.path.isdir(os.path.join("windows/build", d))) \
    if os.path.isdir("windows/build") else []
bad = 0
for h in sorted(set(built) - set(known)):
    print("windows/build/%s has no windows/hosts/%s.nix (remove it)" % (h, h))
    bad += 1
for h in hosts:
    path = "windows/build/%s/inputs.json" % h
    if not os.path.isfile(path):
        print("%s: not rendered (bin/render-windows.sh %s)" % (h, h))
        bad += 1
        continue
    inputs = json.load(open(path))
    excl = inputs.get("exclude", [])
    why = []
    for p, s in sorted(inputs["files"].items()):
        if not os.path.isfile(p):
            why.append("%s (gone)" % p)
        elif sha(p) != s:
            why.append("%s (changed)" % p)
    for d in inputs["dirs"]:
        for p in tracked:
            # a Markdown page in a directory read whole is documentation: windows/render.nix
            # never reads one, and windows/lib.nix stages none
            if p.endswith(".md"):
                continue
            if p.startswith(d + "/") and p not in inputs["files"] \
                    and not any(p == e or p.startswith(e + "/") for e in excl):
                why.append("%s (new)" % p)
    if why:
        print("%s: stale since %s; bin/render-windows.sh %s" % (h, ", ".join(why[:8]) + (" and %d more" % (len(why) - 8) if len(why) > 8 else ""), h))
        bad += 1
    else:
        print("%s: current (%d inputs)" % (h, len(inputs["files"])))
sys.exit(1 if bad else 0)
EOF
}

if [ "$CHECK" = 1 ]; then
  # shellcheck disable=SC2086 # host names have no spaces
  check $HOSTS
  exit $?
fi

# --- fonts.lock: the files fonts.pin stages, with their sha256 ---------------------------
pins_of() { awk '!/^#/ && NF >= 3 {print $1, $3}' "$1" | sort -u; }
if [ "$LOCK" = 1 ] || [ "$(pins_of install/windows/fonts.pin)" != "$(awk '!/^#/ && NF >= 4 {print $1, $2}' install/windows/fonts.lock 2>/dev/null | sort -u)" ]; then
  say "install/windows/fonts.lock (the pinned downloads)"
  # shellcheck source=install/lib/windows-stage.sh
  . install/lib/windows-stage.sh
  T="$(mktemp -d)"
  trap 'rm -rf "$T"' EXIT
  WIN_PIN_MEMBERS="$T/members" win_fetch_pin "$REPO" fonts.pin fonts "$T/fonts" ttf otf
  {
    cat <<'EOF'
# install/windows/fonts.lock - the files install/windows/fonts.pin stages, one per line:
#   <pin id> <the pin's sha256> <the file's sha256> <the file's name>
# Written by bin/render-windows.sh from the pinned downloads, since Nix downloads nothing: the
# render lists each file in manifest.json, install/windows/apply-windows.sh refuses a staged
# font that differs, and a pin whose sha256 is not the one here stops the render (lock again).
EOF
    while read -r id psum name; do
      printf '%s %s %s %s\n' "$id" "$psum" "$(win_sha256 "$T/fonts/$name")" "$name"
    done <"$T/members"
  } >install/windows/fonts.lock || die "could not write install/windows/fonts.lock"
  echo "   install/windows/fonts.lock: $(grep -vc '^#' install/windows/fonts.lock) files"
fi

# --- the render: the flake's windowsConfigurations.<host>.files ---------------------------
# (with --schema, .withSchema "<S>": the same host with its windows.schema forced)
say "render:$HOSTS${SCHEMA:+ in schema $SCHEMA}${OUTDIR:+ into $OUTDIR}"
OUT="$(mktemp)"
trap 'rm -f "$OUT"; [ -n "${T:-}" ] && rm -rf "$T"' EXIT
VALUE="cs.\${h}.files"
[ -z "$SCHEMA" ] || VALUE="cs.\${h}.withSchema \"$SCHEMA\""
APPLY="cs: builtins.listToAttrs (map (h: { name = h; value = $VALUE; }) [$(for h in $HOSTS; do printf ' "%s"' "$h"; done) ])"
if command -v nix >/dev/null 2>&1; then
  nix --extra-experimental-features 'nix-command flakes' eval --json "$REPO#windowsConfigurations" --apply "$APPLY" >"$OUT" \
    || die "nix could not render (above)"
else
  command -v docker >/dev/null 2>&1 || die "neither nix nor docker: render on Arch, or start Colima on the Mac"
  # the tracked files that exist, NUL-separated, as one tar on the container's stdin (without
  # macOS's ._ AppleDouble members and extended attributes, which would become files there)
  python3 -c 'import os, subprocess, sys
fs = subprocess.run(["git", "ls-files", "-z"], capture_output=True, check=True).stdout.split(b"\0")
sys.stdout.buffer.write(b"".join(f + b"\0" for f in fs if f and os.path.lexists(f)))' \
    | COPYFILE_DISABLE=1 tar --no-xattrs --null -T - -cf - \
    | docker --context "${DOCKER_CONTEXT:-colima}" run --rm -i -v dram-nix-cache:/root/.cache/nix nixos/nix:latest \
      sh -c 'mkdir -p /repo && tar -xf - -C /repo && nix --extra-experimental-features "nix-command flakes" eval --json "path:/repo#windowsConfigurations" --apply "$1"' \
      sh "$APPLY" >"$OUT" || die "the nixos/nix container could not render (above; is Colima running?)"
fi

# write each build exactly as rendered; a file the render no longer makes goes (a generated
# file may sit in a subdirectory of the build, which goes with its last file). Under --out, a
# host's directory that holds files but no manifest.json is no render, and is left alone.
python3 - "$OUT" "$ROOT" <<'EOF' || die "could not write $ROOT"
import json, os, sys
for host, files in sorted(json.load(open(sys.argv[1])).items()):
    d = os.path.join(sys.argv[2], host)
    if sys.argv[2] != os.path.join("windows", "build") and os.path.isdir(d) and os.listdir(d) \
            and not os.path.isfile(os.path.join(d, "manifest.json")):
        sys.exit("%s holds files but no manifest.json: not a render to replace" % d)
    os.makedirs(d, exist_ok=True)
    for sub, dirs, names in os.walk(d, topdown=False):
        for n in names:
            old = os.path.relpath(os.path.join(sub, n), d).replace(os.sep, "/")
            if old not in files:
                os.remove(os.path.join(sub, n))
                print("   %s/%s: removed" % (d, old))
        if sub != d and not os.listdir(sub):
            os.rmdir(sub)
    for name, text in sorted(files.items()):
        p = os.path.join(d, *name.split("/"))
        os.makedirs(os.path.dirname(p), exist_ok=True)
        cur = open(p, encoding="utf-8", newline="").read() if os.path.exists(p) else None
        if cur != text:
            with open(p, "w", encoding="utf-8", newline="") as f:
                f.write(text)
        print("   %s: %s" % (p, "unchanged" if cur == text else "written"))
EOF
# a render beside the build is no build: --check reads windows/build only
[ -z "$OUTDIR" ] || exit 0
# shellcheck disable=SC2086 # host names have no spaces
check $HOSTS
