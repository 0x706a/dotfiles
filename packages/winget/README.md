# winget

[Toolchain](../../docs/toolchain/README.md) › [Packaging](../../docs/toolchain/packaging/README.md) › Windows lists

The Windows PCs' package lists, under Arch's role names, plus one list per PC for what concerns that PC alone.
A Windows host installs each name of the lists its roles name, through the render, unless its host file holds the name back.

| | |
|---|---|
| Needs | winget 1.28 or later on the PC, and the Microsoft Store for the `msstore:` names; a reader such as `windows/lib.nix`; tested 2026-10 |
| Copy alone | yes: each list is plain text, one prefixed name per line, comments on their own lines |
| License | MIT |

## What it needs

- winget on the PC, which installs the `winget:` names from its community repository and the `msstore:` names from the Microsoft Store.
- A row in `packages/register.tsv` for every name, which `bin/check.sh` §15 enforces ([decision 0013](../../decisions/0013-software-rules-and-waivers.md)).
- Not needed: Nix to read a list, or to install one by hand.

## Copy it alone

1. Copy the lists you want, and keep one name per line with its prefix.
2. Replace `host-cabin-win.txt` and `host-thermos.txt` with a list per PC of yours, named `host-<host>.txt`.
3. Install a list by hand in PowerShell: `Get-Content base.txt | Where-Object { $_ -match '^winget:' } | ForEach-Object { winget install --id $_.Substring(7) --exact }`.

## List format

A line is one prefixed name:

| Prefix | Meaning | Example |
|---|---|---|
| `winget:<id>` | a winget package | `winget:Valve.Steam` |
| `msstore:<id>` | a Microsoft Store product | `msstore:9NCBCSZSJRSB` (Spotify) |
| `manual:<name>` | installed by a Script unit, or by hand as `windows/packages.nix` says | `manual:nvidia-app` |

Each name is in one list only, with comments on lines of their own.
`windows/packages.nix` says what a line cannot: a unit id, a description, a pinned version, how a manual app arrives.
A register row whose note starts `= <name> (Arch)` keeps that Arch row's verdict and date, so renewing a waiver renews both rows in one commit.

## How it is wired here

| File | Who installs it |
|---|---|
| `base.txt` | every Windows PC, as on Arch |
| `<role>.txt` | each PC whose roles line names the role: chat, college, creator, desktop, dev, gaming, office, re-lab, sysadmin, wsl |
| `host-cabin-win.txt` | cabin-win alone: the case panel's driver and library, and the NVIDIA App |
| `host-thermos.txt` | thermos alone; empty so far |

`windows/lib.nix` reads every `*.txt` here: a role exists when its list does, and a role with settings also has a file in `windows/roles/`.
`bin/check-register.py` reads the same files, and fails a line that is not one prefixed name and a rendered package that no list names.
The render stamps this folder, so a new or changed list makes each build stale until `bin/render-windows.sh` renders it again.
Markdown is not a list, so this README is no render input.
The renderer's page has the documents the lists become: [Renderer](../../docs/platforms/windows/renderer.md).

## License

MIT, Patrick Jordan.
