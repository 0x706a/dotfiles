# Iconography

[Design](../README.md) › Iconography

In the [Letterpress](../../glossary.md) look, words take the place of icons wherever a surface allows it, as on a printed page.
The icons that remain are tinted to the page.
The bar carries none, and the terminal draws glyphs from one icon font.
The pointer is GNOME's Adwaita, and a "pj" seal stands for me where a system wants a picture.

| Part | What it does | Code | Copy alone |
|---|---|---|---|
| The icon rule | keeps icon glyphs out of the bar and down to one font in the terminal | `bin/check-waybar.py`, `dotfiles/.config/kitty/kitty.conf` | yes, the check is plain Python |
| The pointer | Adwaita's cursors | `dotfiles/.config/hypr/hyprland.lua`, `dotfiles/.local/bin/dram-theme` | yes |
| The seal | the "pj" mark as the account picture | [`dotfiles/.local/share/dram/`](../../../dotfiles/.local/share/dram/README.md), `bin/gen-avatar.sh` | yes, after replacing the letters |
| Boot icons | rEFInd's icons recolored to the house palette | [`system/boot-screens/refind-letterpress/icons/`](../../../system/boot-screens/refind-letterpress/README.md), `system/boot-screens/gen-boot-assets.py` | yes, with the icons' notices |

## The icon rule

The bar has no icons: each readout is a Russian caption and a figure, and each state is a word ([Captions and spacing](../../../dotfiles/.config/waybar/README.md#captions-and-spacing)).
Icon fonts put their glyphs in Unicode's private-use ranges.
`bin/check-waybar.py`, run by `bin/check.sh` §10, fails on a single private-use codepoint in Waybar's configuration or its scripts, so no Nerd Font glyph creeps back.
The prompt follows the same rule: `dotfiles/.config/starship.toml` holds no private-use glyph ([Prompt](../shell-and-bars/prompt.md)).

In the terminal, Symbols Nerd Font Mono is the only icon font.
kitty's `symbol_map` sends the private-use ranges to it, so each glyph is one cell wide.

The desktop icon theme is Adwaita in each of the 17 themes, set by `dram theme` through gsettings.
Papirus was the icon theme until it failed the Origin rule of [the software rules](../../glossary.md) and was swapped out on 2026-10-10.

## The pointer

The pointer is GNOME's Adwaita cursors.
`dram theme` sets the `cursor-theme` gsetting to Adwaita, and `hyprland.lua` sets the cursor size to 24 px.
The cursors come with `adwaita-cursors` (`packages/roles/desktop.txt`), LGPL-3.0 or CC-BY-SA-3.0, as GNOME publishes them.

## The seal

The seal is "pj" in EB Garamond Italic on a vermilion disc ringed in paper.
`bin/gen-avatar.sh` renders it, at 512 px among other sizes, for `~/.face` on Arch, and nothing installs it yet.
The boot screens show the PC's name, set in Fraunces, in place of a seal ([Boot screens](../shell-and-bars/boot-screens.md)).
Its files and how to render it: [the seal's README](../../../dotfiles/.local/share/dram/README.md).

## Boot icons

rEFInd's icons are Catppuccin's mocha set from `system/boot-screens/refind-catppuccin/`, recolored by `system/boot-screens/gen-boot-assets.py`.
The operating systems' icons are printed in ink and the tools' icons in the subtext gray, and the full-color ones are printed in one tone onto paper.
Catppuccin drew 39 of the 90, under MIT.
The other 51 are rEFInd's own stock icons, mostly under CC-BY-SA-3.0, and [the rEFInd theme's README](../../../system/boot-screens/refind-letterpress/README.md) lists each icon's license.

## Operating it

Changing the theme's colors: [handbook chapter 6](../../records/handbook/06-theme-and-look.md).

## Decisions

| Decision | Date | Log |
|---|---|---|
| Papirus swapped out with the other Origin failures | 2026-10-10 | [log](../../../decisions/log.md#d7) |
| The "pj" seal as the account picture | 2026-10-12 | [log](../../../decisions/log.md#d91) |
| The Adwaita pointer | 2026-10-12 | [log](../../../decisions/log.md#d132) |
| The look leaves Windows, where each app's icon was redrawn in the accent | 2026-11-28 | [log](../../../decisions/log.md#d229) |
