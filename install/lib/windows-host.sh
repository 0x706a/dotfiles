#!/usr/bin/env bash
# Sourced, not run: where a Windows PC is and who the Mac signs in as (decisions/0020,
# docs/operations/releases/pushes.md). bin/push-windows.sh and bin/win.sh read the host files
# through this one function, so the two never disagree about a PC's address.
#
#   win_target_for <repo> <host>     user@address for the PC: `address` and `user` (default pj)
#                                    of windows/hosts/<host>.nix, else the address of the WSL
#                                    clone whose wsl.windowsHost is <host> without -win
#                                    (modules/hosts/*.nix: the clone's address is its PC's);
#                                    '' when no file names one
#
# needs:  bash, sed; install/lib/roles.sh beside it (sourced here, for the WSL clones' files)
# alone:  yes, with host files of the same shape (one `address = "..."` line, quoted)
# here:   sourced by bin/push-windows.sh and bin/win.sh; tests/push-windows.sh covers it
#         (bin/check.sh §19)

# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT

# shellcheck source=install/lib/roles.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/roles.sh"

win_target_for() {
  local repo="$1" host="$2" f h addr
  f="$repo/windows/hosts/$host.nix"
  if [ -f "$f" ]; then
    addr="$(sed -nE 's/^[[:space:]]*(dram\.)?address[[:space:]]*=[[:space:]]*"([^"]+)".*/\2/p' "$f" | head -1)"
    if [ -n "$addr" ]; then
      echo "$(sed -nE 's/^[[:space:]]*(dram\.)?user[[:space:]]*=[[:space:]]*"([^"]+)".*/\2/p' "$f" | head -1 | grep . || echo pj)@$addr"
      return 0
    fi
  fi
  for f in "$repo"/modules/hosts/*.nix; do
    [ -f "$f" ] || continue
    h="$(basename "$f" .nix)"
    [ "$(host_form "$repo" "$h")" = wsl ] || continue
    [ "$(host_wsl "$repo" "$h" windowsHost)" = "${host%-win}" ] || continue
    addr="$(sed -nE 's/^[[:space:]]*(dram\.)?address[[:space:]]*=[[:space:]]*"([^"]+)".*/\2/p' "$f" | head -1)"
    if [ -n "$addr" ]; then
      echo "$(host_user "$repo" "$h")@$addr"
      return 0
    fi
  done
  return 0
}
