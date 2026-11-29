# dotfiles

[Platforms](../docs/platforms/README.md) › [Arch Linux](../docs/platforms/README.md#arch-linux) › User layer

The configuration files of my programs, which Home Manager links into the home folder as the [user layer](../docs/glossary.md#user-layer).
Look here to find where an app's configuration lives, or which files to copy for one app.

Each file sits at the same path below `dotfiles/` as below `~`.
`.config/kitty/kitty.conf` here is `~/.config/kitty/kitty.conf` on each [host](../docs/glossary.md#host) with the desktop [role](../docs/glossary.md#role), and `.local/bin/dram` is `~/.local/bin/dram` on every host.
The modules in `modules/` decide which file each host gets, and their links point into the checkout, not into the Nix store.
So the checkout is the live configuration, as [How it works](../docs/how-it-works.md#the-user-layer) explains.

## Contents

| Folder | What it holds | Page |
|---|---|---|
| `.config/` | each app's configuration, one folder per app, and five loose files | [.config](.config/README.md) |
| `.local/` | `bin/`, the commands and the desktop's scripts, and `share/`, the data files | [.local](.local/README.md) |
| `.librewolf/` | LibreWolf's overrides and its Letterpress chrome | [librewolf](.librewolf/README.md) |
| `.thunderbird-chrome/` | Thunderbird's chrome and the seed of its prefs | [thunderbird-chrome](.thunderbird-chrome/README.md) |
| `.ssh/` | the ssh client's config, and where private host blocks go | [ssh](.ssh/README.md) |
| `.vscode/` | the Letterpress color themes for VSCodium, as a local extension | [letterpress-themes](.vscode/extensions/letterpress-themes/README.md) |
| `obs/` | the OBS scene collections and profiles of the creator and recording roles | [obs](obs/README.md) |

## How it is wired here

`modules/options.nix` defines one helper, `dram.link`, and every module links with it.
`dram.link ".config/kitty"` is `mkOutOfStoreSymlink` to `~/git/dotfiles/dotfiles/.config/kitty`, a path in the checkout, so a link in `$HOME` reaches this tree through the Home Manager generation.
An edit to a linked file reaches `$HOME` at once, with no `dram switch`.
A new link, or a link to a new file, takes a `dram switch`.
`bin/check.sh` §1 checks that each path the modules pass to `dram.link` exists here.

A folder is linked one of two ways:

| Linked | Examples | What follows |
|---|---|---|
| whole | `.config/hypr/`, `.config/kitty/`, `.config/cava/`, `.config/gtk-3.0/`, `.config/themes/`, `.local/share/flatpak/overrides/` | a new file in the folder shows up in `$HOME` at once, and a file the app writes into its folder lands in the checkout |
| file by file | `.config/btop/`, `.config/waybar/`, `.config/yazi/`, `.config/VSCodium/`, `.local/bin/`, `.ssh/` | each file has its own line in a module, and a file the app writes stays in `$HOME` |

A folder is linked file by file when the app rewrites its own config, when a host replaces one file of it, or when the folder in `$HOME` holds files of other programs too.
The [.config](.config/README.md) and [.local](.local/README.md) pages give the module and the way of linking for each folder.

### Seeds and live files

An app that rewrites its config, or a config that `dram theme` edits on each switch, would leave git dirty.
Such a file is tracked as a [seed](../docs/glossary.md#seed), `<name>.default`, and its live copy is machine state:

| Seed | Live copy | Seeded by |
|---|---|---|
| `.config/btop/btop.conf.default` | `~/.config/btop/btop.conf` | `dram theme` |
| `.config/cava/config.default` | `config` beside it, in the checkout | `dram theme` |
| `.config/gtk-3.0/settings.ini.default`, `.config/gtk-4.0/settings.ini.default` | `settings.ini` beside each, in the checkout | `dram theme` |
| `.config/satty/config.toml.default` | `config.toml` beside it, in the checkout | `dram theme` |
| `.config/yazi/theme.toml.default` | `~/.config/yazi/theme.toml` | `dram theme` |
| `.config/VSCodium/User/settings.json.default` | `settings.json` beside it, in the checkout | `modules/theme.nix`, when Home Manager activates |
| `.thunderbird-chrome/user.js.default` | `user.js` in each Thunderbird profile | `dram theme` |

The seeder copies a seed only when its live copy is missing, and a switch then rewrites a few keys of the live copy ([Machine-state files](../docs/design/themes/switcher.md#machine-state-files)).
A change to a seed reaches a host after its live copy is deleted and seeded again.

Each live copy that sits in the checkout is listed in `.gitignore`.
The other files `.gitignore` keeps out of this tree are `dram theme`'s own: the `themes/current` link, the `gtk.css` links in both GTK folders and the leftover `assets` and `gtk-dark.css` in `gtk-4.0/`.
It also keeps out the file manager's bookmarks in `gtk-3.0/` and the private host blocks, `*.conf`, in `.ssh/config.d/`.

### Exceptions to the mirror

| Path | How it differs |
|---|---|
| `obs/` | copied into `~/.config/obs-studio/basic/` by `modules/creator.nix` when a file is missing, never linked, since OBS saves through a rename that would replace a link; `rec templates-save` copies them back |
| `.local/share/dram/` | the account picture; no module links it |
| `.vscode/extensions/letterpress-themes/` | linked as `~/.vscode-oss/extensions/pj.letterpress-themes`, the path and extension id VSCodium reads |
| `.thunderbird-chrome/` | linked as `~/.thunderbird-chrome`, a folder of my own; `dram theme` links its stylesheet into each Thunderbird profile |
| `.config/waybar/config.jsonc` | a live link on a laptop; a desktop host gets a store copy with the battery module taken out (`modules/laptop.nix`) |

### Why the folder is called dotfiles

This folder holds the dotfiles in the narrow sense, the files that mirror `$HOME`, and the repo around it holds the rest of each machine, so the path on a host reads `~/git/dotfiles/dotfiles/`.
The name stays because every link on each Arch host points into that path, `~/.local/bin/dram` included, and the gitignored live copies sit inside it.
A rename would strand those live copies on each host, and a compatibility symlink in their place would make git delete them.
Moving it would take three releases: a `dram` that carries the ignored files across after a checkout, then the move, then the removal of the old name.

## Where a README cannot go

A README in a folder linked whole shows up in `$HOME` beside the app's files, and each app here with such a folder ignores it.
These folders take no README all the same, because a tool reads them whole:

| Folder | Why |
|---|---|
| `.config/themes/<theme>/` | `bin/check-themes.py` holds every theme to one set of files (`bin/check.sh` §14) |
| `.config/yazi/flavors/` and below | `bin/gen-yazi-flavors.py` writes each flavor's README and reports any file it did not write |
| `.vscode/extensions/letterpress-themes/themes/` | `bin/gen-vscode-themes.py` reports any file there it did not write |
| `.local/share/flatpak/overrides/` | Flatpak reads each file there as the override of the app it is named after |

The full list, for the whole repo, is in the module template's [Where a README cannot go](../docs/records/templates/module.md#where-a-readme-cannot-go).
The folders here that a README one level up describes instead are under [Folders their parent's README describes](../docs/records/templates/module.md#folders-their-parents-readme-describes).
