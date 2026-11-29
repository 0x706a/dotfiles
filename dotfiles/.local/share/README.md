# .local/share

[Platforms](../../../docs/platforms/README.md) › [Arch Linux](../../../docs/platforms/README.md#arch-linux) › [User layer](../../README.md)

The data files Home Manager links into `~/.local/share`, each where the program that reads it looks.
This folder is never linked itself, so this README stays in the repo.

## Contents

| Folder | Linked by | Linked | What it holds | Page |
|---|---|---|---|---|
| `applications/` | `modules/desktop.nix`; `modules/gaming.nix` for `battlenet.desktop` | `proton-pass.desktop`, `battlenet.desktop` | Proton Pass's desktop entry with `--password-store=gnome-libsecret`, so its session token lives in gnome-keyring, not a plain file; on a gaming host, Battle.net's entry, which runs `battlenet` | [Identity](../../../docs/security/README.md#identity), [Toolchain › Profiles](../../../docs/toolchain/README.md#profiles) |
| `bash-completion/completions/` | `modules/shell.nix`, every host | `dram` | the completion for `dram`, which the bash-completion package loads the first time `dram` is completed | [dram CLI](../../../docs/operations/dram/README.md) |
| `flatpak/overrides/` | `modules/desktop.nix` | whole | one sandbox override per Flatpak app, the file named for its app id | [flatpak](../../../packages/flatpak/README.md) |
| `fonts/` | `modules/desktop.nix` | `EBGaramond-Italic.ttf` | EB Garamond Italic and its license | [fonts](fonts/README.md) |
| `dram/` | not linked | - | the account picture at 12 sizes, which nothing installs since Windows left | [Account picture](dram/README.md) |

## How it is wired here

`applications/proton-pass.desktop` keeps the packaged entry's `Name` and `StartupWMClass` and adds the flag to `Exec`, so the token sits in gnome-keyring, which ly unlocks at login through PAM.
The completion is written by hand: a new `dram` subcommand needs its word in the completion's list.

`flatpak/overrides/` is linked whole because `flatpak override` and Flatseal save by writing a temp file and renaming it over the target.
Over a per-file link that rename would put a plain file in `$HOME`, while inside the linked folder it lands in the checkout and shows in `git status`.
The folder holds no README, since Flatpak would read a `README.md` there as the override of an app by that name.
`system/flatpak-setup.sh` copies each override to `/var/lib/flatpak/overrides/` for the system scope.
