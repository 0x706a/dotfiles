# boot-screens

[Design](../../docs/design/README.md) › [Shell & bars](../../docs/design/shell-and-bars/README.md) › Boot screens

The boot screens' look: the house palette, the rEFInd and Plymouth themes, and the script that renders their images.
The setup scripts that install them sit one level up in `system/`, and [Boot screens](../../docs/design/shell-and-bars/boot-screens.md) has the design.

## Contents

| File | What it holds |
|---|---|
| `house-palette.sh` | the boot chain's five colors as `HP_NAME=rrggbb` lines, which `system/ly-setup.sh` sources and `gen-boot-assets.py` reads |
| `gen-boot-assets.py` | renders the PNGs of the two Letterpress themes from the palette and a serif font, and recolors the icons; run by hand, its output committed |
| [`refind-letterpress/`](refind-letterpress/README.md) | the rEFInd theme in the house palette |
| [`plymouth-letterpress/`](plymouth-letterpress/README.md) | the Plymouth splash in the house palette |
| [`refind-catppuccin/`](refind-catppuccin/README.md) | the rEFInd theme from before Letterpress, vendored from Catppuccin; the source of the Letterpress icons |
| [`plymouth-catppuccin/`](plymouth-catppuccin/README.md) | the Plymouth splash from before Letterpress |

## How it is wired here

`system/refind-setup.sh` copies `refind-<theme>/` whole to `<ESP>/EFI/refind/themes/<theme>/`, its README with it.
`system/plymouth-setup.sh` installs the files of `plymouth-<theme>/` without its README into `/usr/share/plymouth/themes/<theme>/`, so a README edit never rebuilds the UKIs.
`system/ly-setup.sh` sources `house-palette.sh`, and `system/boot-screens-setup.sh` runs the three as the `dram apply` hook for the boot look.
The destinations take their names from the theme, not from this folder.
`gen-boot-assets.py` finds the palette, the themes and the source icons from its own path, so the folder moves as one.
`windows/roles/desktop.nix` stages `refind-letterpress/background.png` as cabin-win's wallpaper, so a new render is a Windows render input too.
