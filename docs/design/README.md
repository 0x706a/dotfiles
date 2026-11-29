# Design

[Docs](../README.md) › Design

[Letterpress](../glossary.md) is the look of the Arch desktops: each screen is set like a printed page, with one accent color and words where other desktops put icons.
Type does the work that pills, blur and icons do elsewhere.
Twenty-three color [themes](../glossary.md) share the design, and one command, `dram theme`, moves every app to another theme at once.

| Topic | Covers |
|---|---|
| [Themes](#themes) | the 17 themes, their generators, `dram theme` with day and night, the wallpaper |
| [Typography](typography/README.md) | the house fonts, the size of each surface, fontconfig, Russian text |
| [Iconography](iconography/README.md) | the bar without icons, the pointer, the "pj" seal, the boot icons |
| [Shell and bars](#shell-and-bars) | Hyprland, Waybar, launchers and notifications, the terminal and the prompt, the boot screens, the keybinds |

## The look

Each theme has a paper color, a body ink and one accent ink.
The accent appears only as a rule, a numeral or a cursor, and never fills a surface.

The chrome, meaning the window frames, buttons and fields, is flat and nearly square, with a 3 to 4 px radius.
Its parts are separated by 1 px hairlines of the body ink at 18 %, written `alpha(@text, .18)` in GTK's CSS.

Four faces set the type: Fraunces for display, Literata for text and the interface, Monaspace for code, and EB Garamond Italic for the large italic voice ([Typography](typography/README.md)).

Windows settle on `jiggle`, a soft spring, and a dragged window trails the pointer through the same spring: the jello drag.

Not used: Material You color extraction (matugen), neon or CRT effects, 20 px rounded bubbles, Nerd Font glyphs in the bar, all-caps labels, redaction bars.

The Arch hosts carry all of it.
The boot chain keeps one fixed house palette, taken from washi ([Boot screens](shell-and-bars/boot-screens.md)).

### Signature

Four things mark a Letterpress desktop:

- a large Fraunces clock over a 1 px accent rule on the lock screen;
- the bar as a masthead, like the title band of a newspaper: the theme's name as its nameplate, the workspace as "№ 4" and a Russian date in EB Garamond Italic;
- readouts as small-cap captions and figures (`цп 8 %`, `бат 85 %`), with no icon in the bar;
- paper grain under the terminal's text and over the whole screen.

## Rules

1. The bar has no icons: each readout is a word and a figure.
   `bin/check-waybar.py`, run by `bin/check.sh` §10, fails on a private-use codepoint in Waybar's configuration or its scripts.
2. The 17 theme directories hold the same files and the same color names, and each theme states its accent in each slot.
   An app reads the same file name in whichever theme is current, so a missing file or color would break it under one theme only.
   `bin/check-themes.py`, run by `bin/check.sh` §14, fails otherwise.
3. Generated files are regenerated, never edited by hand.
   A hand edit differs from what the generator writes, so the next run would undo it.
   Each generator's `--check` fails while its output is stale, and `bin/check.sh` §14 runs them ([Generators](themes/generators.md)).
4. The boot chain does not follow `dram theme`.
   rEFInd, Plymouth and ly keep the house palette, so the screen I debug a broken desktop from looks the same on each host ([Boot screens](shell-and-bars/boot-screens.md)).
   Nothing checks this.

## Themes

A theme is one set of colors for every app, and switching it is one command that needs no root.
Each theme's colors are written by hand in four files, and generators turn them into the files the other apps read.
The Arch hosts switch between all 17, and the boot chain keeps a palette of its own.

| Part | What it does | Code | Copy alone |
|---|---|---|---|
| [Palettes](../../dotfiles/.config/themes/README.md) | the 23 themes, 15 files each, and the accent contract | `dotfiles/.config/themes/` | yes |
| [Generators](themes/generators.md) | write the GTK, rofi, kitty, btop, cava, browser, VSCodium, yazi and Halloy files from the palettes, and check the palettes' schema and contrast | `bin/gen-*.py`, `bin/check-themes.py`, `bin/new-theme.py` | yes, with Python 3 |
| [Switcher](themes/switcher.md) | `dram theme`, day and night, the night light | `dotfiles/.local/bin/dram-theme`, `dram-theme-auto`, `nightlight.sh` | yes |
| [Wallpaper](themes/wallpaper.md) | the quote wallpaper | `dotfiles/.local/bin/quote-wallpaper.sh`, [`dotfiles/.config/quote-wallpaper/`](../../dotfiles/.config/quote-wallpaper/README.md) | yes |
| [Editor](../../dotfiles/.vscode/extensions/letterpress-themes/README.md) | VSCodium's 23 Letterpress themes as one local extension | `dotfiles/.vscode/extensions/letterpress-themes/` | yes |
| [Browser and mail](../../dotfiles/.librewolf/README.md) | LibreWolf's and Thunderbird's chrome on paper | `dotfiles/.librewolf/`, `dotfiles/.thunderbird-chrome/` | yes |
| [yazi](../../dotfiles/.config/yazi/README.md) | the file manager's 23 flavors | `dotfiles/.config/yazi/` | yes |
| [Halloy](../../dotfiles/.config/halloy/README.md) | the IRC client's themes, one per palette, with the chat role | `dotfiles/.config/halloy/` | yes |

```text
themes/<id>/waybar.css, palette.lua, meta.sh, kitty.conf     hand-written
  └─► bin/gen-*.py ─► themes/<id>/gtk.css, gtk3.css, rofi.rasi, browser.css, btop.theme, cava.theme
                      the tab lines of themes/<id>/kitty.conf, the yazi flavors, the Halloy themes,
                      the VSCodium extension
dram theme <id> ─► ~/.config/themes/current ─► each app reads current/*, and dram theme reloads it
```

The generators run on the Mac or on a host when a palette changes, and their output is committed: a host only reads it.
`dram theme` repoints one link and reloads the apps, needs no root, and leaves the boot chain alone ([Switcher](themes/switcher.md)).
`dram-theme-auto` moves between washi and washi-day with the sun, and leaves a theme picked by hand where it is.
The typefaces are the same in every theme ([Typography](typography/README.md)).
Switching, day and night, the wallpaper, adding a theme and changing one color everywhere: [handbook chapter 6](../records/handbook/06-theme-and-look.md).

### The themes

Each theme is named for a drink on the bar and keeps its palette's name as its id.
`dram theme` takes either ([Switcher](themes/switcher.md)), and [the theme files](../../dotfiles/.config/themes/README.md) say where each palette came from.
washi is the house theme: the boot chain's palette comes from it.

| On the bar | id | Paper | Accent |
|---|---|---|---|
| Aperol Spritz | `terracotta` | light, `#f4cfb2` | `#a23817` |
| Aviation | `tokyo-night` | dark, `#1a1b26` | `#7aa2f7` |
| Bellini | `washi-day` | light, `#f3ead9` | `#c0442b` |
| Blue Lagoon | `aqua` | dark, `#0d1117` | `#5ac8fa` |
| Boulevardier | `washi` | dark, `#1c140f` | `#c0442b` |
| Brandy Alexander | `parchment` | light, `#f0e3c6` | `#98430a` |
| Café au Lait | `sepia` | light, `#e3d9c6` | `#7a4529` |
| Clover Club | `soft-color` | dark, `#2b304d` | `#ff9a8b` |
| Dry Martini | `oxocarbon` | dark, `#161616` | `#33b1ff` |
| Espresso Martini | `catppuccin-mocha` | dark, `#1e1e2e` | `#fab387` |
| Gin and Tonic | `crt` | dark, `#050a0a` | `#22dddd` |
| Gold Rush | `solarized-paper` | light, `#fdf6e3` | `#b58900` |
| Hot Toddy | `ember` | dark, `#14100d` | `#eb9a3a` |
| Irish Coffee | `walnut` | dark, `#4b2821` | `#e8aa4f` |
| Jack Rose | `rose-pine` | dark, `#191724` | `#c4a7e7` |
| Last Word | `everforest` | dark, `#2d353b` | `#a7c080` |
| Old Fashioned | `cassette` | dark, `#0b0906` | `#9a8a5a` |
| Paper Plane | `kraft` | dark, `#3d2b1c` | `#ff7f2a` |
| Rob Roy | `mountains` | dark, `#1a1814` | `#b98962` |
| Rusty Nail | `gruvbox-dark` | dark, `#282828` | `#fe8019` |
| Umeshu | `kanagawa` | dark, `#181616` | `#c4746e` |
| Vesper | `nord` | dark, `#2e3440` | `#88c0d0` |
| White Russian | `catppuccin-latte` | light, `#eff1f5` | `#ac4001` |

## Shell and bars

These are the surfaces I work in: the Hyprland session, the bar, the launchers and notes, the terminal and its prompt, and the screens before the desktop.
On the Arch hosts each of them reads the active theme from `~/.config/themes/current`.

| Part | What it does | Code | Copy alone |
|---|---|---|---|
| [Hyprland](../../dotfiles/.config/hypr/README.md) | the session: monitors, autostart, motion, the lock screen, the grain shader | `dotfiles/.config/hypr/` | yes, after replacing the monitors |
| [Keybinds](shell-and-bars/keybinds.md) | each bind, generated from `hyprland.lua` | `dotfiles/.local/bin/keybind-cheatsheet.sh` | with Hyprland |
| [Waybar](../../dotfiles/.config/waybar/README.md) | the masthead: captions and figures, no icons | `dotfiles/.config/waybar/` | yes |
| [Launchers](../../dotfiles/.config/rofi/README.md) | rofi's search line and power menu, and the app grid of [nwg-drawer](../../dotfiles/.config/nwg-drawer/README.md) | `dotfiles/.config/rofi/`, `dotfiles/.config/nwg-drawer/` | yes |
| [Notifications](../../dotfiles/.config/swaync/README.md) | toasts and the control center as margin notes | `dotfiles/.config/swaync/` | yes |
| [OSD](../../dotfiles/.config/swayosd/README.md) | the volume and brightness bar | `dotfiles/.config/swayosd/` | yes |
| [Calendar](../../dotfiles/.config/gsimplecal/README.md) | the card under the clock | `dotfiles/.config/gsimplecal/`, `dotfiles/.local/bin/gsimplecal-dram.sh` | yes |
| [Screenshots](../../dotfiles/.config/satty/README.md) | satty's annotation palette | `dotfiles/.config/satty/` | yes |
| [Terminal](shell-and-bars/terminal.md) | kitty, the shell's tools, btop and cava | [`dotfiles/.config/kitty/`](../../dotfiles/.config/kitty/README.md), `modules/shell.nix`, `modules/cli.nix` | yes |
| [Prompt](shell-and-bars/prompt.md) | starship, set in words | `dotfiles/.config/starship.toml` | yes |
| [Boot screens](shell-and-bars/boot-screens.md) | rEFInd, Plymouth and ly in the house palette | [`system/boot-screens/`](../../system/boot-screens/README.md): [`refind-letterpress/`](../../system/boot-screens/refind-letterpress/README.md), [`plymouth-letterpress/`](../../system/boot-screens/plymouth-letterpress/README.md), `house-palette.sh` | yes |
| [Case display](../../pkgbuilds/dram-case-display/README.md) | the CPU and GPU temperatures on cabin's case panel | `pkgbuilds/dram-case-display/` | with the same panel |

`modules/desktop.nix` links each configuration into `~/.config`.
`hyprland.lua` starts the session's pieces: Waybar, swaync, swayosd, the wallpaper and the login toast.
Each piece imports its colors from `themes/current`, so `dram theme` restarts or signals it ([Switcher](themes/switcher.md)).
The bar's layout is written once, in Waybar's own files.
The boot screens come before any of this and keep the house palette; applying and recovering them is the [boot chain](../platforms/arch/boot-chain.md).
The case display is the second status surface beside Waybar: the CPU and GPU temperatures on cabin's case.

## Decisions

| Decision | Date | Log |
|---|---|---|
| The "pj" seal as the account picture | 2026-10-12 | [log](../../decisions/log.md#d91) |
| The Adwaita pointer | 2026-10-12 | [log](../../decisions/log.md#d132) |
| Each display runs at its highest refresh rate | 2026-10-12 | [log](../../decisions/log.md#d137) |
| The PC's name in the corner of the boot screens | 2026-10-20 | [log](../../decisions/log.md#d215) |
| The look leaves Windows and stays on Arch; GlazeWM withdrawn | 2026-11-28 | [log](../../decisions/log.md#d229) |

Windows took the same palette wherever an app let it until it left on 2026-11-28; the tag `windows-final` keeps that half.
