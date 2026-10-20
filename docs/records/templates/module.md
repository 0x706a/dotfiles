# Module README

[Office of Records](../README.md) › [Templates](README.md) › Module README

A module is anything someone could copy on its own: a directory, or a single file.
A directory module gets this README; a single-file module carries the same facts in its header comment.

The fact box under the lead is fixed: three rows with the labels Needs, Copy alone and License, in that order.
`bin/gen-catalogue.py` reads it from every module README into [the catalogue](../../catalogue.md), and `bin/check.sh` §23 fails when the catalogue is stale or a box breaks the shape.
Before adding a README inside a directory that an app reads whole (some of `dotfiles/.config/`, as [dotfiles](../../../dotfiles/README.md) lists them), check that the app ignores a stray `README.md`, and check the list under [Where a README cannot go](#where-a-readme-cannot-go).
A folder that is not a part someone would copy alone takes a [folder README](folder.md) instead.

````markdown
# <name>

[<Directorate>](…) › [<Division>](…) › <Branch>

<What it is, in one sentence under 120 characters.
What it looks like or does, in one or two more.>

| | |
|---|---|
| Needs | <software and the version tested, with the month; fonts; files from elsewhere in this repo> |
| Copy alone | <yes / yes, after one change / no, and why> |
| License | <MIT, or the licenses of the files that differ> |

## What it needs

<Each dependency with the version tested and the month.
Files from elsewhere in this repo, by path, and what each provides.
What it does not need (Nix, Home Manager, dram), when a reader might assume it does.>

## Copy it alone

<Numbered steps that work on a machine without this repo: where the files go, what to replace,
what to delete, and how to tell it worked.>

## How it is wired here

<Which module links it, which script generates or checks it, which hosts and roles get it.
A copier can skip this section.>

## Files

| File | What it does |
|---|---|

## License

<SPDX identifiers and holders; third-party files by name.>
````

A single-file module keeps the shell header that `--help` prints and adds three lines after its options, then the SPDX lines after the first blank line:

```bash
# needs:  nftables, openssh, systemd-resolved, sudo; root unless --dry-run
# alone:  set `define LAN` in nftables.conf to your subnet first, or lose SSH
# here:   an `ask` hook of `dram apply` on metal hosts (system/apply-hooks.tsv)
# see:    docs/security/network/README.md

# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT
```

## Where a README cannot go

A README is a file like any other to the tools that read a folder whole, copy it, or delete what they did not write.
These folders take none:

| Folder | Why |
|---|---|
| `.github/` | GitHub shows `.github/README.md` in place of the repo's own front page; `.github/workflows/` is fine, since Actions reads only `*.yml` |
| `LICENSES/` | REUSE expects only license texts named by their SPDX identifier there |
| `dotfiles/.config/themes/<theme>/` | `bin/check-themes.py` holds every theme to one set of files (`bin/check.sh` §14) |
| `dotfiles/.config/yazi/flavors/` and below | `bin/gen-yazi-flavors.py` writes each flavor's README and reports any file it did not write |
| `dotfiles/.vscode/extensions/letterpress-themes/themes/` | `bin/gen-vscode-themes.py` reports any file there it did not write |
| `dotfiles/.local/share/flatpak/overrides/` | Flatpak reads each file there as the override of the app it is named after |
| `templates/office/vault/`, `templates/office/finance/` and below | `office-init` copies each folder into the user's documents, where a README becomes a file of a new repo |
| `inventory/<host>/etc/`, `inventory/<host>/packages/`, `inventory/<host>/systemd/` | `dram harvest` and `bin/harvest.sh` empty and rewrite them |
| `windows/build/<host>/` and below | `bin/render-windows.sh` deletes each file it did not render; `windows/build/` itself is fine |
| `install/windows/letterpress/` and below | `bin/gen-windows-look.py` writes the folder's README and deletes each file it did not write |
| `install/windows/upstream/<app>/` | vendored files, pinned by sha256 in `bin/gen-windows-look.py` and licensed by path in `REUSE.toml` |
| `tests/schemas/dsc/` and below | `tests/windows-dsc3.sh` refuses a file `schemas.pin` does not name; `tests/schemas/` itself is fine |
| `pkgbuilds/<name>/` of a vendored recipe | its `REVIEW.md` is the page, and the catalogue reads it; my own packages have a module README beside it, and `pkgbuilds/game-devices-udev/keys/` holds only the vendored signing keys |
| `system/boot-screens/refind-letterpress/icons/` | `system/boot-screens/gen-boot-assets.py` writes each icon there and checks each file it finds as one of its outputs |

A folder the Windows render reads or stages whole (`packages/winget/`, `dotfiles/.local/share/dram/avatar/`) can hold a README: `windows/lib.nix` stages no Markdown, and `bin/render-windows.sh --check` reads no Markdown page as an input.
A Plymouth theme in `system/boot-screens/` can hold one too: `system/plymouth-setup.sh` installs the theme without its Markdown, so the README never reaches a UKI.

## Folders their parent's README describes

These folders could hold a README, and need none: the README one level up names their files, and their readers take files by name or pattern.

| Folder | Described by | Its reader |
|---|---|---|
| `system/boot-screens/host-marks/<name>/` | [host-marks](../../../system/boot-screens/host-marks/README.md) | `gen-boot-assets.py --check` checks the two PNGs of each name, and `system/refind-setup.sh`, `system/plymouth-setup.sh` and `windows/roles/desktop.nix` copy them by name |
| `system/boot-screens/refind-catppuccin/assets/` and below | [refind-catppuccin](../../../system/boot-screens/refind-catppuccin/README.md) | vendored as Catppuccin ships it; `system/refind-setup.sh` copies the theme whole to the ESP and drops its Markdown on the way |
| `tests/fixtures/cabin-win/` and below | [fixtures](../../../tests/fixtures/README.md) | `tests/windows-push.sh` reads `manifest.json` by name and copies the `*.winget` documents |
| `dotfiles/obs/<role>/` and below | [obs](../../../dotfiles/obs/README.md) | `modules/creator.nix` copies only `scenes/*.json` and `profiles/*/basic.ini` |
| `dotfiles/.config/hypr/shaders/` | [hypr](../../../dotfiles/.config/hypr/README.md) | one file, `grain.frag`, which `hyprland.lua` and `gamemode.sh` name by path |
| `dotfiles/.config/VSCodium/User/` | [VSCodium](../../../dotfiles/.config/VSCodium/README.md) | `modules/desktop.nix` links its two files by name |
| `dotfiles/.librewolf/chrome/` | [LibreWolf](../../../dotfiles/.librewolf/README.md) | one sheet, `userChrome.css`, which `dram-theme` links into each profile and the Windows desktop role stages by name |
| `dotfiles/.local/share/applications/`, `bash-completion/` and below, `flatpak/` | [.local/share](../../../dotfiles/.local/share/README.md) | `modules/desktop.nix` and `modules/shell.nix` link each file by name; `flatpak/` holds only `overrides/`, which takes no README |
| `dotfiles/.vscode/`, `dotfiles/.vscode/extensions/` | [dotfiles](../../../dotfiles/README.md) | none: they only lead to `letterpress-themes/`, which has its own README |
| `install/windows/dram-windows/shell/` | [dram-windows](../../../install/windows/dram-windows/README.md) | one file, `profile.ps1`, which the base role stages by name |
