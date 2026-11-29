# .local

[Platforms](../../docs/platforms/README.md) › [Arch Linux](../../docs/platforms/README.md#arch-linux) › [User layer](../README.md)

The files Home Manager links into `~/.local`: the commands in `bin/` and the data files in `share/`.
This folder is never linked itself, and neither are `bin/` and `share/`, so each file has its own link line in a module.

## Contents

| Folder | What it holds | Page |
|---|---|---|
| `bin/` | `dram`, its two shims, the other commands and the desktop's scripts, linked into `~/.local/bin` | [.local/bin](bin/README.md) |
| `share/` | the desktop entry override, the `dram` completion, the Flatpak overrides, a font and the account picture | [.local/share](share/README.md) |

## How it is wired here

`modules/cli.nix` links `dram`, `dram-switch` and `sysupdate` on every host, and `modules/shell.nix` links the completion on every host.
The desktop's scripts and data files come from `modules/desktop.nix`, `theme.nix` and `laptop.nix`, and the role commands from `creator.nix`, `office.nix` and `dev.nix`.
