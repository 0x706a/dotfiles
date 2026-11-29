# .config

[Platforms](../../docs/platforms/README.md) › [Arch Linux](../../docs/platforms/README.md#arch-linux) › [User layer](../README.md)

Each app's configuration, linked into `~/.config`: one folder per app, and five loose files.
This folder is never linked itself, so this README stays in the repo, and each app folder's README says how to copy that app's files without the rest.

## Contents

| Folder | Linked by | Linked | Page |
|---|---|---|---|
| `btop/` | `modules/cli.nix`, every host | the seed only | [btop](btop/README.md) |
| `cava/` | `modules/desktop.nix` | whole | [cava](cava/README.md) |
| `gsimplecal/` | `modules/desktop.nix` | whole | [gsimplecal](gsimplecal/README.md) |
| `gtk-3.0/` | `modules/desktop.nix` | whole | [gtk-3.0](gtk-3.0/README.md) |
| `gtk-4.0/` | `modules/desktop.nix` | whole | [gtk-4.0](gtk-4.0/README.md) |
| `halloy/` | `modules/theme.nix`, hosts with the chat role | `themes/` whole | [halloy](halloy/README.md) |
| `hypr/` | `modules/desktop.nix` | whole | [hypr](hypr/README.md) |
| `kitty/` | `modules/desktop.nix` | whole | [kitty](kitty/README.md) |
| `nwg-drawer/` | `modules/desktop.nix` | whole | [nwg-drawer](nwg-drawer/README.md) |
| `quote-wallpaper/` | `modules/desktop.nix` | whole | [quote-wallpaper](quote-wallpaper/README.md) |
| `qutebrowser/` | `modules/desktop.nix` | `config.py` | [qutebrowser](qutebrowser/README.md) |
| `rofi/` | `modules/desktop.nix` | whole | [rofi](rofi/README.md) |
| `satty/` | `modules/desktop.nix` | whole | [satty](satty/README.md) |
| `swaync/` | `modules/desktop.nix` | whole | [swaync](swaync/README.md) |
| `swayosd/` | `modules/desktop.nix` | whole | [swayosd](swayosd/README.md) |
| `themes/` | `modules/cli.nix`, every host | whole | [themes](themes/README.md) |
| `VSCodium/` | `modules/desktop.nix` | `User/settings.json` and its seed | [VSCodium](VSCodium/README.md) |
| `waybar/` | `modules/desktop.nix`, `modules/laptop.nix` | file by file | [waybar](waybar/README.md) |
| `yazi/` | `modules/cli.nix`, every host | file by file, `flavors/` whole | [yazi](yazi/README.md) |

`modules/desktop.nix` links on the hosts with the desktop role: cabin, lantern and campfire.
`modules/cli.nix` links on every host.

| File | Linked by | What it sets | Page |
|---|---|---|---|
| `chromium-flags.conf` | `modules/desktop.nix` | Chromium's flags: Wayland, VA-API video decoding and the input method | [Toolchain](../../docs/toolchain/README.md) |
| `codium-flags.conf` | `modules/desktop.nix` | the Electron flags the `codium` launcher reads, one per line | [The editor](../../docs/toolchain/development/README.md#the-editor) |
| `gamemode.ini` | `modules/gpu.nix`, NVIDIA hosts | Feral GameMode's settings: the performance profile, and split-lock detection off while a game runs | [Profiles](../../docs/toolchain/README.md#profiles) |
| `spotify-launcher.conf` | `modules/desktop.nix` | spotify-launcher's TOML config, in place of a flags file | [Toolchain](../../docs/toolchain/README.md) |
| `starship.toml` | `modules/cli.nix`, every host | the prompt | [Prompt](../../docs/design/shell-and-bars/prompt.md) |

## How it is wired here

Each path the modules link here is relative to `dotfiles/`, as `dram.link ".config/kitty"`, and lands at the same path below `~` ([dotfiles](../README.md)).
A folder linked whole takes a new file at once, and the app's own writes into it land in the checkout, where `.gitignore` keeps the live copies out.
A folder linked file by file needs a line in its module for each new file, then a `dram switch`.
A new app folder needs its link line, a README beside its files, and a row here.
