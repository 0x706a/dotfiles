#!/usr/bin/env bash
# usage: host-packages-container.sh [--list] [host...]
#
# Test tier T1 for every Arch host's packages against today's Arch, inside a throwaway
# amd64 Arch container as root: it rewrites /etc/pacman.conf and refuses to run anywhere
# else. It upgrades the container from the mirror, builds a stand-in [dram] from
# pkgbuilds/*/.SRCINFO (bin/check-pkgdeps.py --stubs, makepkg as an unprivileged user,
# repo-add: each package's name, version, depends, provides, conflicts and replaces, no
# files) and puts it above [core], as system/pacman-dram-repo.sh places the real one.
# Then, for each host of modules/hosts/ or each host named, `pacman -Sp` resolves the
# host's whole declared set in one transaction, from an empty package database. The set
# is what `dram apply` declares there: install/lib/roles.sh's host_package_files with
# the form and GPU of the host file and the CPU vendor of inventory/<h>/hardware.txt
# (none without one), the builder role's list, and `bin/pkgs.sh list --install`. A WSL
# clone leaves out packages/wsl-skip.tsv's names and resolves without [dram], which it
# does not have. One line per host, "ok <host>: ...", or a "FAIL <host>: ..." line per
# error pacman gave. The upgrade canary (.github/workflows/canary.yml) runs it daily;
# from the Mac (tests/README.md, Colima profile t1):
#   docker --context colima-t1 run --rm --platform linux/amd64 -v "$PWD:/repo:ro" \
#     archlinux:base bash /repo/tests/host-packages-container.sh
#
#   --list        print each host's hardware and declared names; change nothing (anywhere)
#   -h, --help    this text
#
# env:  MIRROR   the mirror base (default https://geo.mirror.pkgbuild.com)
# exit: 0 every host's set resolves · 1 a set does not, a step failed, or not a
#       container · 2 bad usage
# see: docs/operations/quality/README.md, docs/toolchain/packaging/README.md

LIST=0 HOSTS=""
while [ $# -gt 0 ]; do
  case "$1" in
    --list) LIST=1 ;;
    -h | --help)
      sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    -*)
      sed -n '2s/^# \{0,1\}//p' "$0" >&2
      exit 2
      ;;
    *) HOSTS="$HOSTS $1" ;;
  esac
  shift
done

set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=install/lib/roles.sh
. "$REPO/install/lib/roles.sh"
[ -n "$HOSTS" ] || HOSTS="$(for f in "$REPO"/modules/hosts/*.nix; do basename "$f" .nix; done)"
for h in $HOSTS; do
  [ -f "$REPO/modules/hosts/$h.nix" ] || {
    echo "host-packages: no modules/hosts/$h.nix" >&2
    exit 2
  }
done

# host_hw <host>: "<cpu> <form> [<gpu>]" as dram apply would detect them on the host: the
# form and GPU the host file declares (dram.form, dram.isLaptop, dram.gpu: modules/options.nix
# has them agree with the hardware), the CPU vendor of the host's last harvest
host_hw() {
  local f="$REPO/modules/hosts/$1.nix" cpu=unknown form=desktop gpu
  if [ "$(host_form "$REPO" "$1")" = wsl ]; then
    echo "unknown wsl"
    return 0
  fi
  grep -qE '^[[:space:]]*(dram\.)?isLaptop[[:space:]]*=[[:space:]]*true' "$f" && form=laptop
  gpu="$(sed -nE 's/^[[:space:]]*(dram\.)?gpu[[:space:]]*=[[:space:]]*"([a-z]+)".*/\2/p' "$f" | head -1)"
  [ "$gpu" = none ] && gpu=""
  case "$(grep -im1 '^[[:space:]]*cpu' "$REPO/inventory/$1/hardware.txt" 2>/dev/null | tr '[:upper:]' '[:lower:]')" in
    *amd*) cpu=amd ;;
    *intel*) cpu=intel ;;
  esac
  echo "$cpu $form${gpu:+ $gpu}"
}

EVERY_HOST="$(bash "$REPO/bin/pkgs.sh" list --install)" || {
  echo "FAIL bin/pkgs.sh list --install"
  exit 1
}
# declared <host> <cpu> <form> [<gpu>...]: the names dram apply declares on the host (its
# apply_declared): the host's lists, the builder role's, the [dram] every-host set; a WSL
# clone without packages/wsl-skip.tsv's names
declared() {
  local h="$1" cpu="$2" form="$3" f
  shift 3
  {
    for f in $(host_package_files "$REPO" "$h" "$cpu" "$form" "$@"); do
      grep -hvE '^[[:space:]]*(#|$)' "$f" 2>/dev/null
    done
    for f in $(role_files "$REPO" "$h" | grep '/builder\.txt$'); do
      grep -hvE '^[[:space:]]*(#|$)' "$f"
    done
    printf '%s\n' "$EVERY_HOST"
  } | awk 'NF { print $1 }' | sort -u | if [ "$form" = wsl ]; then
    grep -vxF -f <(wsl_skip_names "$REPO") || true
  else cat; fi
}

if [ "$LIST" -eq 1 ]; then
  for h in $HOSTS; do
    hw="$(host_hw "$h")"
    # shellcheck disable=SC2086 # cpu, form and the GPU, split on purpose
    names="$(declared "$h" $hw)"
    printf '== %s (cpu form gpu: %s): %s names\n' "$h" "$hw" "$(grep -c . <<<"$names")"
    printf '%s\n' "$names" | sed 's/^/  /'
  done
  exit 0
fi

[ -f /.dockerenv ] || [ -f /run/.containerenv ] || {
  echo "host-packages: not inside a container — refusing (it rewrites /etc/pacman.conf)" >&2
  exit 1
}
[ "$(id -u)" -eq 0 ] || {
  echo "host-packages: run as root inside the container" >&2
  exit 1
}

MIRROR="${MIRROR:-https://geo.mirror.pkgbuild.com}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
chmod 755 "$WORK" # pacman's download user reads the stand-in repo from here
STAND_IN="$WORK/dram"
say() { printf '==> %s\n' "$*"; }
broke() { # a step failed; nothing after it can run
  printf 'FAIL %s\n' "$*"
  exit 1
}

say "pacman: today's packages from $MIRROR, [multilib] as on every host, no download sandbox (a container has none)"
# shellcheck disable=SC2016 # $repo and $arch are pacman's, not the shell's
printf 'Server = %s/$repo/os/$arch\n' "$MIRROR" >/etc/pacman.d/mirrorlist
grep -q '^DisableSandbox' /etc/pacman.conf || sed -i '/^\[options\]/a DisableSandbox' /etc/pacman.conf
# the stanza's blank line ends the range, as install/bootstrap.sh enables it
grep -q '^\[multilib\]' /etc/pacman.conf || sed -i '/^#\[multilib\]/,/^$/ s/^#\(\[multilib\]\|Include\)/\1/' /etc/pacman.conf
grep -q '^\[multilib\]' /etc/pacman.conf || broke "container: /etc/pacman.conf has no [multilib] to enable"
# the keyring first, so a packager key newer than the image cannot fail the upgrade
pacman -Sy --noconfirm --noprogressbar --needed archlinux-keyring || broke "container: pacman -Sy archlinux-keyring failed"
pacman -Su --noconfirm --noprogressbar --needed python fakeroot || broke "container: pacman -Syu failed"

say "a stand-in [dram] from pkgbuilds/*/.SRCINFO"
id dram-stand-in >/dev/null 2>&1 || useradd --create-home dram-stand-in || broke "stand-in [dram]: useradd failed"
python3 -I "$REPO/bin/check-pkgdeps.py" --stubs "$WORK/stubs" || broke "stand-in [dram]: bin/check-pkgdeps.py --stubs failed"
chown -R dram-stand-in "$WORK/stubs"
for d in "$WORK"/stubs/*/; do
  (cd "$d" && runuser -u dram-stand-in -- env HOME=/home/dram-stand-in makepkg --nodeps --noconfirm --nocolor >makepkg.log 2>&1) \
    || broke "stand-in [dram]: makepkg $(basename "$d"): $(tail -3 "$d/makepkg.log" | paste -sd' ' -)"
done
mkdir -p "$STAND_IN"
cp "$WORK"/stubs/*/*.pkg.tar* "$STAND_IN"/ || broke "stand-in [dram]: makepkg built nothing"
repo-add -q "$STAND_IN/dram.db.tar.gz" "$STAND_IN"/*.pkg.tar* || broke "stand-in [dram]: repo-add failed"
chmod -R a+rX "$WORK"
DRAM_CONF="$WORK/pacman-dram.conf"
awk -v server="file://$STAND_IN" '/^\[core\]/ && !done {
    print "[dram]"; print "SigLevel = Never"; print "Server = " server; print ""; done = 1 }
  { print }' /etc/pacman.conf >"$DRAM_CONF"
grep -q '^\[dram\]' "$DRAM_CONF" || broke "stand-in [dram]: /etc/pacman.conf has no [core] to put it above"
pacman --config "$DRAM_CONF" -Sy --noconfirm --noprogressbar || broke "stand-in [dram]: pacman -Sy failed"
echo "$(find "$STAND_IN" -name '*.pkg.tar*' | wc -l | tr -d ' ') stand-in packages in [dram]"

# an empty package database beside the synced ones: each set resolves as a whole, not
# against what the container happens to have installed
DB="$WORK/db"
mkdir -p "$DB/local"
ln -s /var/lib/pacman/sync "$DB/sync"
say "each host's declared set, in one transaction (pacman -Sp)"
FAILS=0 N=0
for h in $HOSTS; do
  N=$((N + 1))
  hw="$(host_hw "$h")"
  # shellcheck disable=SC2086 # cpu, form and the GPU, split on purpose
  names="$(declared "$h" $hw)"
  conf="$DRAM_CONF" via="the stand-in [dram]"
  case " $hw " in *" wsl "*) conf=/etc/pacman.conf via="no [dram], as in the clone" ;; esac
  # shellcheck disable=SC2086 # one package name per line
  if out="$(pacman --config "$conf" --dbpath "$DB" -Sp --noconfirm --print-format %n $names 2>&1)"; then
    printf 'ok %s: %s declared names resolve together into %s packages (%s; %s)\n' "$h" \
      "$(grep -c . <<<"$names")" "$(grep -cE '^[a-z0-9@_+][a-z0-9@._+-]*$' <<<"$out")" "$hw" "$via"
  else
    FAILS=$((FAILS + 1))
    why="$(grep -E '^(error:|:: unable|warning: cannot resolve)' <<<"$out" | head -15)"
    [ -n "$why" ] || why="$(tail -5 <<<"$out")"
    printf '%s\n' "$why" | sed "s/^/FAIL $h: /"
  fi
done
if [ "$FAILS" -gt 0 ]; then
  echo "host-packages: $FAILS of $N host(s) do not resolve against today's repos"
  exit 1
fi
echo "host-packages: all $N host(s) resolve against today's repos"
