#!/usr/bin/env bash
# Sourced, not run: the only reader of a host's roles and package lists
# (decisions/0009-roles-and-host-shape.md). The installer, `dram apply` / `dram doctor`,
# bin/check.sh, the system scripts and the Mac's tools that walk the hosts (release.sh,
# sync-dram-repo.sh, pull-backups.sh, forget-host.sh) all source it, so they agree on what
# a host installs.
#
# A host's roles live on one line of modules/hosts/<name>.nix, quoted, for example
#   roles = [ "desktop" "gaming" "sysadmin" ];
# Nix reads the same line as the `dram.roles` option (modules/options.nix).
# Hardware lists (cpu-*, gpu-*, laptop) are chosen by detection, not by role.
#
#   roles_of <host.nix>               roles named in the file, one per line
#   role_files <repo> <host>          packages/roles/<r>.txt for each role, one per line
#   known_roles <repo>                every role that has a file in packages/roles/
#   host_package_files <repo> <host> <cpu> <form> <gpu>...
#                                     form laptop|desktop: base + metal + cpu + gpu(s) +
#                                     laptop + roles + host-<host>.txt — every role except
#                                     builder, which system/dram-builder-setup.sh installs itself
#   host_addresses <repo>             name=address for every host file that sets
#                                     dram.address (the Mac's ssh targets)
#   hosts_with_role <repo> <role>     host names whose roles include <role>
#
# needs:  bash 3.2 or later, sed, grep, tr
# alone:  yes, with host files that keep their roles on one line
# see:    install/lib/README.md

roles_of() {
  [ -f "$1" ] || return 0
  sed -nE 's/^[[:space:]]*(dram\.)?roles[[:space:]]*=[[:space:]]*\[([^]]*)\].*/\2/p' "$1" \
    | head -1 | tr -d '"' | tr -s '[:space:]' '\n' | grep -v '^$' || true
}

role_files() {
  local repo="$1" host="$2" r
  for r in $(roles_of "$repo/modules/hosts/$host.nix"); do
    echo "$repo/packages/roles/$r.txt"
  done
}

known_roles() {
  local f
  for f in "$1"/packages/roles/*.txt; do
    [ -f "$f" ] && basename "$f" .txt
  done
  return 0
}

host_package_files() {
  local repo="$1" host="$2" cpu="$3" form="$4" g
  shift 4
  echo "$repo/packages/base.txt"
  echo "$repo/packages/metal.txt"
  [ -n "$cpu" ] && [ "$cpu" != unknown ] && echo "$repo/packages/cpu-$cpu.txt"
  for g in "$@"; do echo "$repo/packages/gpu-$g.txt"; done
  [ "$form" = laptop ] && echo "$repo/packages/laptop.txt"
  role_files "$repo" "$host" | grep -v '/builder\.txt$' || true
  [ -f "$repo/packages/host-$host.txt" ] && echo "$repo/packages/host-$host.txt"
  return 0
}

host_addresses() {
  local f name addr
  for f in "$1"/modules/hosts/*.nix; do
    [ -f "$f" ] || continue
    name=$(basename "$f" .nix)
    # same parse as bin/release.sh: `address = "…"` inside dram = { } or dram.address = "…"
    addr=$(sed -nE 's/^[[:space:]]*(dram\.)?address[[:space:]]*=[[:space:]]*"([^"]+)".*/\2/p' "$f" | head -1)
    [ -n "$addr" ] && echo "$name=$addr"
  done
  return 0
}

# host_user <repo> <host>: the host's login (dram.user in modules/hosts/<host>.nix), default pj
host_user() {
  local u
  u=$(sed -nE 's/^[[:space:]]*(dram\.)?user[[:space:]]*=[[:space:]]*"([^"]+)".*/\2/p' "$1/modules/hosts/$2.nix" 2>/dev/null | head -1)
  echo "${u:-pj}"
}
hosts_with_role() {
  local f
  for f in "$1"/modules/hosts/*.nix; do
    [ -f "$f" ] || continue
    roles_of "$f" | grep -qx "$2" && basename "$f" .nix
  done
  return 0
}
