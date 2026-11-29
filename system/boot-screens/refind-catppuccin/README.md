# refind-catppuccin

[Design](../../../docs/design/README.md) › [Shell & bars](../../../docs/design/README.md#shell-and-bars) › Boot screens

The rEFInd theme from before Letterpress: Catppuccin's theme for rEFInd, in its Mocha flavor only.
It shows Catppuccin's icons on a flat gray `#222222` screen, and its icons are also the source of the Letterpress icons.

| | |
|---|---|
| Needs | rEFInd with theme support (0.14.2 from Arch's `extra` repo here, 2026-10) |
| Copy alone | yes; keep `LICENSE`, and rEFInd's `icons/README` for its 51 stock icons |
| License | MIT (Catppuccin), except rEFInd's own icons: mostly CC-BY-SA-3.0 |

## What it needs

- rEFInd, with this directory on the ESP beside `refind.conf` as `themes/catppuccin/`.
- No fonts and no other file from this repo.
- Not needed: Nix, Home Manager or `dram`.

## Copy it alone

1. Copy this directory into rEFInd's own directory on the ESP as `themes/catppuccin/`: for example `/boot/EFI/refind/themes/catppuccin/`.
   `mocha.conf` names its files as `themes/catppuccin/assets/mocha/…`, so keep that name, or change its four paths to match yours.
2. Add `include themes/catppuccin/mocha.conf` to `refind.conf`, below your own global options.
3. Reboot. The menu shows the icons on the gray screen, with Mocha's blue, `#89b4fa`, marking the selected entry.

## How it is wired here

The directory is catppuccin/refind as of commit e92ad6f (2025-03-01), <https://github.com/catppuccin/refind>, with the Latte, Frappé and Macchiato flavors, the editor settings and the upstream README left out.
Three files differ from that commit: `assets/mocha/icons/os_linux.png` is a copy of `os_arch.png`, `assets/mocha/background.png` is flat gray, and `mocha.conf` no longer hides the labels.

`sudo bash system/refind-setup.sh --theme catppuccin` copies the directory to the ESP and includes `mocha.conf` from `refind.conf`.
`dram apply` installs the Letterpress theme instead, so this one is installed only on request.
`system/boot-screens/gen-boot-assets.py` reads `assets/mocha/icons/` to recolor the Letterpress icons in `system/boot-screens/refind-letterpress/icons/`.
The design notes are in [Boot screens](../../../docs/design/shell-and-bars/boot-screens.md#the-catppuccin-themes).

## Files

| File | What it does |
|---|---|
| `mocha.conf` | the settings: hints, arrows, badges and the single-user, safe-mode and hardware-test options hidden; the icons, the background, the two selection images; a power-off tile as the only tool |
| `assets/mocha/background.png` | 32×32 of `#222222`, which `banner_scale fillscreen` stretches over the screen |
| `assets/mocha/selection_big.png` | the 256 px mark behind a selected entry, in `#89b4fa` on transparent |
| `assets/mocha/selection_small.png` | the same at 64 px, behind a selected tool |
| `assets/mocha/icons/` | the 90 icons |
| `LICENSE` | Catppuccin's MIT license |

## License

The theme is MIT, © 2021 Catppuccin (`LICENSE`).
51 of the 90 icons are rEFInd's own stock icons, unchanged, under rEFInd's licenses: mostly CC-BY-SA-3.0, with `os_devuan` under CC-BY-SA-4.0 and `os_endeavouros` under GPL-3.0.
[The Letterpress theme's README](../refind-letterpress/README.md#license) lists each icon's license, and `REUSE.toml` records them.
This README is MIT, © 2026 Patrick Jordan.
