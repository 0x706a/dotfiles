#!/usr/bin/env bash
# usage: win.sh <host> <cmd...>
#
# Runs one command on a Windows PC over its OpenSSH, the way bin/push-windows.sh connects
# (docs/operations/releases/pushes.md): the host key under HostKeyAlias <host>, which is
# Windows' key and never Arch's at the same address, on a connection of its own (ControlMaster
# no, ControlPath none: one multiplexed master to cabin's Arch must never carry a Windows
# command), -n so the command reads no stdin, LogLevel ERROR. The address and the user come
# from windows/hosts/<host>.nix, else from the WSL clone whose wsl.windowsHost is the PC
# (install/lib/windows-host.sh), so no private ~/.ssh/config block is needed. Windows'
# OpenSSH runs cmd.exe: the words are one cmd line there, and `;` is no separator. The
# output's CRs are stripped.
#
#   bin/win.sh cabin-win dram status
#   bin/win.sh cabin-win dram doctor -Brief
#   bin/win.sh cabin-win powershell -File C:\ProgramData\dram\dram.ps1 tidy -DryRun
#   -h, --help    this text
#
# needs:  ssh; windows/hosts/<host>.nix (or a WSL clone's host file) naming the address
# alone:  yes: put user@address in TO and drop the host-file lookup
# here:   by hand on the Mac; tests/windows-push.sh runs it against a stand-in ssh (bin/check.sh §19)
# env:    DRAM_WIN_SSH   extra ssh options, before this script's own (for example -i KEY)
# exit:   the command's exit code (255: ssh could not connect) · 2 bad usage, or no address
# see:    docs/platforms/windows/dram-ps1.md, docs/operations/releases/pushes.md

# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT

case "${1:-}" in
  -h | --help)
    sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
esac
case "${1:-}" in "" | -* | *[!A-Za-z0-9-]*)
  sed -n '2s/^# \{0,1\}//p' "$0" >&2
  exit 2
  ;;
esac
HOST="$1"
shift
[ $# -gt 0 ] || {
  sed -n '2s/^# \{0,1\}//p' "$0" >&2
  exit 2
}
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=install/lib/windows-host.sh
. "$REPO/install/lib/windows-host.sh"
TO="$(win_target_for "$REPO" "$HOST")"
[ -n "$TO" ] || {
  echo "[x] no address for $HOST in windows/hosts/$HOST.nix or a WSL clone's host file" >&2
  exit 2
}
# DRAM_WIN_SSH first: for each option ssh keeps the first value it is given
# shellcheck disable=SC2206 # DRAM_WIN_SSH is a list of options, split into words
O=(${DRAM_WIN_SSH:-} -o "HostKeyAlias=$HOST" -o ControlMaster=no -o ControlPath=none -o LogLevel=ERROR)
ssh -n "${O[@]}" "$TO" "$@" | LC_ALL=C tr -d '\r'
exit "${PIPESTATUS[0]}"
