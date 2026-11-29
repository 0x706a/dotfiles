# Shell & bars

[Design](../README.md) › Shell & bars

The surfaces I work in: the Hyprland session, the bar, the launchers and notes, the terminal and its prompt, and the screens before the desktop.
On the Arch hosts each of them reads the active theme from `~/.config/themes/current`.

| Branch | What it does | Code | Copy alone |
|---|---|---|---|
| [Hyprland](../../../dotfiles/.config/hypr/README.md) | the session: monitors, autostart, motion, the lock screen, the grain shader | `dotfiles/.config/hypr/` | yes, after replacing the monitors |
| [Keybinds](keybinds.md) | each bind, generated from `hyprland.lua` | `dotfiles/.local/bin/keybind-cheatsheet.sh` | with Hyprland |
| [Waybar](../../../dotfiles/.config/waybar/README.md) | the masthead: captions and figures, no icons | `dotfiles/.config/waybar/` | yes |
| [Launchers](../../../dotfiles/.config/rofi/README.md) | rofi's search line and power menu, and the app grid of [nwg-drawer](../../../dotfiles/.config/nwg-drawer/README.md) | `dotfiles/.config/rofi/`, `dotfiles/.config/nwg-drawer/` | yes |
| [Notifications](../../../dotfiles/.config/swaync/README.md) | toasts and the control center as margin notes | `dotfiles/.config/swaync/` | yes |
| [OSD](../../../dotfiles/.config/swayosd/README.md) | the volume and brightness bar | `dotfiles/.config/swayosd/` | yes |
| [Calendar](../../../dotfiles/.config/gsimplecal/README.md) | the card under the clock | `dotfiles/.config/gsimplecal/`, `dotfiles/.local/bin/gsimplecal-dram.sh` | yes |
| [Screenshots](../../../dotfiles/.config/satty/README.md) | satty's annotation palette | `dotfiles/.config/satty/` | yes |
| [Terminal](terminal.md) | kitty, the shell's tools, btop and cava | [`dotfiles/.config/kitty/`](../../../dotfiles/.config/kitty/README.md), `modules/shell.nix`, `modules/cli.nix` | yes |
| [Prompt](prompt.md) | starship, set in words | `dotfiles/.config/starship.toml` | yes |
| [Boot screens](boot-screens.md) | rEFInd, Plymouth and ly in the house palette | [`system/boot-screens/`](../../../system/boot-screens/README.md): [`refind-letterpress/`](../../../system/boot-screens/refind-letterpress/README.md), [`plymouth-letterpress/`](../../../system/boot-screens/plymouth-letterpress/README.md), `house-palette.sh` | yes |
| [Case display](../../../pkgbuilds/dram-case-display/README.md) | the CPU and GPU temperatures on cabin's case panel | `pkgbuilds/dram-case-display/` | with the same panel |

## How the branches fit

`modules/desktop.nix` links each configuration into `~/.config`, and `hyprland.lua` starts the session's pieces: Waybar, swaync, swayosd, the wallpaper and the login toast.
Each piece imports its colors from `themes/current`, so `dram theme` restarts or signals it ([Switcher](../themes/switcher.md)).
The bar's layout is written once, in Waybar's own files.
The boot screens come before any of this and keep the house palette.
The case display is the second status surface beside Waybar: the CPU and GPU temperatures on cabin's case.

## Operating it

Switching themes and the wallpaper: [handbook chapter 6](../../records/handbook/06-theme-and-look.md).
The boot chain itself, applying and recovering it: [Boot chain](../../platforms/arch/boot-chain.md).
