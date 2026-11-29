# Generators

[Design](../README.md) › [Themes](../README.md#themes) › Generators

Each [theme](../../glossary.md) is written once, as a hand-written palette, and the generators turn it into the files other apps read, each in its own format.
Without them, one color change would mean the same edit by hand in GTK's CSS, rofi's theme, btop's theme and the rest.
Eight Python scripts in `bin/` do the writing, `bin/gen-themes.py` runs them in order, and `bin/check-themes.py` checks the palettes themselves, their contrast included.
`bin/new-theme.py` starts a new theme from the closest one.

The outputs are committed, so a host only reads them: change a palette on the Mac, run the generators, and commit what they wrote.
Each generator's `--check` fails while its output is stale, and `bin/check.sh` runs all eight.

| | |
|---|---|
| Code | `bin/gen-rofi-themes.py`, `bin/gen-gtk-css.py`, `bin/gen-kitty-tabs.py`, `bin/gen-tui-themes.py`, `bin/gen-browser-css.py`, `bin/gen-yazi-flavors.py`, `bin/gen-halloy-themes.py`, `bin/gen-vscode-themes.py`, `bin/gen-themes.py`, `bin/check-themes.py`, `bin/new-theme.py` |
| Runs on | the Mac or a host with the repo, by hand; `bin/check.sh` runs the checker and each generator's `--check` wherever it runs |
| Needs | Python 3 with its standard library (3.14.8 on cabin, tested 2026-10); bash, which `bin/check-themes.py` uses to source each `meta.sh` |
| Decided in | no record of their own; an earlier generator, `gen-windows-look.py`, fed the Windows look ([D84](../../../decisions/log.md#d84)) and left with Windows on 2026-11-28 ([D229](../../../decisions/log.md#d229)) |

## How it works

A theme is 15 files in `dotfiles/.config/themes/<id>/`.
Nine are written by hand: `waybar.css` holds the palette and `palette.lua` the accent.
The generators write the other six and five lines of `kitty.conf`.
They also write the theme files that live elsewhere: the yazi flavors, the Halloy themes and the VSCodium themes.
[What each theme file controls](../../../dotfiles/.config/themes/README.md#what-each-theme-file-controls) says which file is which.

A generator takes theme ids as arguments and renders each theme when it gets none.
It writes a file only when the content changed and prints `wrote <path>` for it, so a second run is silent.
`--check` writes nothing: it renders to memory, prints `<path>: differs` or `<path>: missing` for each output that is not what its theme renders now, and exits 1 if there is one.
With no ids it renders the themes git tracks.
`bin/check-themes.py` also reads only the tracked themes, so a theme a host keeps untracked under `dotfiles/.config/themes/` does not fail `dram check` there; `--all` reads every theme directory on disk, which is how `bin/gen-themes.py` checks a theme before it is committed.
`gen-yazi-flavors.py`, `gen-halloy-themes.py` and `gen-vscode-themes.py` also print `<path>: not generated any more` for a tracked output that no theme renders, which `git rm` removes.
A palette that lacks a color the generator reads stops it with exit 1, and the message names the theme, the file and the missing names.
`--help` prints the script's inputs and its full color mapping.
How each output looks, and why, is on the app's own page, linked from the table.

| Script | Reads, from each theme | Writes | Check | Run |
|---|---|---|---|---|
| `gen-rofi-themes.py` | `waybar.css`: `base`, `surface0`, `surface1`, `text`, `subtext`, `red`, `accent`; the template `dotfiles/.config/rofi/theme.rasi.tmpl` | `rofi.rasi` ([rofi](../../../dotfiles/.config/rofi/README.md#the-generated-theme)) | `--check`; `bin/check.sh` §14 runs it | `python3 bin/gen-rofi-themes.py [--check] [<id> ...]` |
| `gen-gtk-css.py` | `waybar.css`: eight colors; `palette.lua`: `accent`; `meta.sh`: `COLOR_SCHEME` | `gtk.css` and `gtk3.css` ([GTK](#gtk)) | `--check`; `bin/check.sh` §14 runs it | `python3 bin/gen-gtk-css.py [--check] [<id> ...]` |
| `gen-kitty-tabs.py` | `kitty.conf`: `background`, `cursor_trail_color`; `waybar.css`: `subtext` | the five tab-bar lines of `kitty.conf`, in place ([kitty](../../../dotfiles/.config/kitty/README.md#the-running-head)) | `--check`; `bin/check.sh` §14 runs it | `python3 bin/gen-kitty-tabs.py [--check] [<id> ...]` |
| `gen-tui-themes.py` | `waybar.css`: seven colors, and the theme's name from its first line; `palette.lua`: `accent` | `btop.theme` and `cava.theme` ([TUI monitors](../shell-and-bars/terminal.md#tui-monitors)) | `--check`; `bin/check.sh` §14 runs it | `python3 bin/gen-tui-themes.py [--check] [<id> ...]` |
| `gen-browser-css.py` | `waybar.css`: twelve colors; `palette.lua`: `accent`, `accent_dim`; `meta.sh`: `COLOR_SCHEME` | `browser.css` ([librewolf](../../../dotfiles/.librewolf/README.md)) | `--check`; `bin/check.sh` §14 runs it | `python3 bin/gen-browser-css.py [--check] [<id> ...]` |
| `gen-yazi-flavors.py` | `waybar.css`: thirteen colors and the name; `palette.lua`: `accent`, `accent_dim`; `meta.sh`: `COLOR_SCHEME` | four files in `dotfiles/.config/yazi/flavors/letterpress-<id>.yazi/` ([yazi](../../../dotfiles/.config/yazi/README.md#the-flavors)) | `--check`; `bin/check.sh` §14 runs it; it stops before writing a flavor that holds a private-use codepoint | `python3 bin/gen-yazi-flavors.py [--check] [<id> ...]` |
| `gen-halloy-themes.py` | `waybar.css`: twelve colors and the name; `palette.lua`: `accent`; `kitty.conf`: `color0` to `color15` | `dotfiles/.config/halloy/themes/letterpress-<id>.toml` ([halloy](../../../dotfiles/.config/halloy/README.md#the-themes)) | `--check`; `bin/check.sh` §14 runs it | `python3 bin/gen-halloy-themes.py [--check] [<id> ...]` |
| `gen-vscode-themes.py` | `waybar.css`: fifteen colors; `palette.lua`: `accent`, `accent_dim`; `meta.sh`: `COLOR_SCHEME`, `MENU_NAME`; `kitty.conf`: `color0` to `color15` | `themes/letterpress-<id>-color-theme.json` in `dotfiles/.vscode/extensions/letterpress-themes/`, and its `package.json` on a run without ids ([letterpress-themes](../../../dotfiles/.vscode/extensions/letterpress-themes/README.md)) | `--check`; `bin/check.sh` §14 runs it | `python3 bin/gen-vscode-themes.py [--check] [<id> ...]` |
| `gen-themes.py` | nothing itself | what the eight write: each generator in order with the ids, `gen-vscode-themes.py` without them, then `check-themes.py --all` | `--check` passes `--check` to each generator | `python3 bin/gen-themes.py [--check] [<id> ...]` |
| `check-themes.py` | each theme directory, `dram-theme-auto`'s day and night pair | nothing | it is the check, and `bin/check.sh` §14 runs it; its warnings are §14's | `python3 bin/check-themes.py [--all]` |
| `new-theme.py` | the theme it copies, and every theme's names | `dotfiles/.config/themes/<id>/`, then what `gen-themes.py <id>` writes | its own: it refuses a name another theme has | `python3 bin/new-theme.py <id> --like <theme> --menu-name "<Drink>" [--title "<Name>"]` |

`gen-rofi-themes.py` takes the accent from `waybar.css`, `gen-kitty-tabs.py` from `cursor_trail_color`, and the others from `palette.lua`.
`bin/check-themes.py` rule 6 keeps those slots on one hex, and [themes](../../../dotfiles/.config/themes/README.md#how-it-is-wired-here) lists its ten rules.

### Light and dark

A light theme and a dark one differ in the derivations, so each generator that derives differently reads `COLOR_SCHEME` from `meta.sh`, the one place a theme says which it is.
`gen-gtk-css.py` and `gen-browser-css.py` lighten the reading surface on a light paper, `gen-vscode-themes.py` picks the light workbench and its number ink, and `gen-yazi-flavors.py` names the code preview's class.
The rest mix every derived color toward the theme's own paper or ink, so the same mapping serves both: `gen-rofi-themes.py`, `gen-kitty-tabs.py`, `gen-tui-themes.py` and `gen-halloy-themes.py`.
`bin/check-themes.py` rule 7 fails when `COLOR_SCHEME`, `GTK_THEME_NAME` and the paper's own lightness disagree, so no generator derives for the wrong one.
Until 2026-11-29 `gen-yazi-flavors.py` judged by the paper's lightness instead; for every theme the two answers agree, and its output did not change.

### Contrast

`bin/check-themes.py` rule 9 computes the WCAG 2 contrast ratio of the pairs each theme's own files define: the ink, the accent, selected text and inactive text, each on its ground.
A pair below its floor fails, unless the script's `CONTRAST_WAIVERS` lists it, as it does for the twelve pairs that were below their floor on 2026-11-29; ink under 7:1 and inactive text under 4.5:1 warn.
[Contrast](../../../dotfiles/.config/themes/README.md#contrast) lists the pairs, the floors and the waived themes.
Three generators also lift what they derive: the editor's syntax inks to 4.5:1, yazi's directories to 3:1, and Halloy's nicknames and status text to 4.5:1 and its faint marks to 3:1, each mixed toward the ink in 5 % steps.

## GTK

One GTK theme serves the 17 themes: adw-gtk3, the GTK 3 port of libadwaita's stylesheet.
It comes from Arch's `adw-gtk-theme` package (6.5, tested 2026-10), listed in `packages/roles/desktop.txt`.
`GTK_THEME_NAME` in `meta.sh` is `adw-gtk3-dark` for a dark theme and `adw-gtk3` for a light one.
`COLOR_SCHEME` sets the portal's `color-scheme` and GTK's `gtk-application-prefer-dark-theme`.
Until 2026-10-06 the themes used seven GTK theme packages from the AUR, each made for one palette: catppuccin, everforest, gruvbox, kanagawa, nordic, rose-pine and tokyonight.

The colors are two user stylesheets per theme.
`bin/gen-gtk-css.py` writes them from eight colors of `waybar.css` (`base`, `mantle`, `crust`, `text`, `surface0`, `red`, `green`, `yellow`), the accent in `palette.lua`, and `COLOR_SCHEME` for light or dark.

| File | Linked at | Holds |
|---|---|---|
| `gtk.css` | `~/.config/gtk-4.0/gtk.css` | libadwaita's variables in `:root`, from `--accent-bg-color` to `--window-radius`; the same colors as `@define-color` aliases; the chrome rules below |
| `gtk3.css` | `~/.config/gtk-3.0/gtk.css` | the 46 `@define-color` names adw-gtk3 reads, from `accent_bg_color` and `window_bg_color` to `shade_color`, and no selector rules |

The chrome rules in `gtk.css` keep GTK 4 on the printed page:

- Buttons, entries, spin buttons, tooltips, popovers, drop-downs, menu buttons, cards, toasts and the search bar get a 3 px radius.
- Entries and plain buttons get a 1 px inset hairline in `alpha(@text, .18)`, and flat, suggested, destructive and circular buttons keep their own look.
- The same hairline runs under the header bar.
- Popovers, tooltips and a floating window's own decorations get a hairline ring and a light shadow.
- `--window-radius` is 4 px, Hyprland's `rounding`.

| Palette | GTK colors |
|---|---|
| `base` | the window and the header bar: the header bar is part of the page, and a hairline separates it |
| `mantle` | the sidebar, and the view on a dark theme |
| `base` mixed 45 % toward white | the view on a light theme |
| `mantle` and `base`, half and half | the secondary sidebar |
| `surface0` | cards, popovers, dialogs and thumbnails on a dark theme; a light theme gives them the view's color |
| `text` | each `*_fg_color`, the hairline at 18 % and the shade lines at 10 % |
| the accent | `accent_bg_color` and `accent_color`; `accent_fg_color` is whichever of white, `crust` and `text` has the most contrast on it |
| `red`, `green`, `yellow` | destructive and error, success, warning, each with a foreground picked the same way |

There are two files because GTK 3 cannot parse `:root { --var }` and would log a parse error in each GTK 3 app.
`gtk3.css` has no selector rules.
GTK loads the user stylesheet at priority 800 (`GTK_STYLE_PROVIDER_PRIORITY_USER`), above an application's own CSS at 600.
A `button {}` rule there would restyle Waybar and nwg-drawer, both GTK 3 apps with stylesheets of their own.
Named colors cannot do that, and libadwaita's names do not collide with the palette names in `waybar.css`.
From 1.6 on, libadwaita reads the variables (1.10.0 on cabin, tested 2026-10), and older apps and plain GTK 4 widgets read the aliases.

`dram theme` sets `gtk-theme` and `color-scheme` with `gsettings`, links both files through the stable `themes/current/` path, and removes the `assets` and `gtk-dark.css` links the per-palette themes needed ([Switcher](switcher.md)).
GTK reads the user stylesheet when an app starts, so an open GTK app keeps the old colors until it restarts, and the switch's notification says so.
After changing a palette, run `python3 bin/gen-gtk-css.py <id>` and commit both files.
Apps that bring their own colors keep them: Chromium, Electron apps, and LibreWolf and Thunderbird, whose chrome has sheets of its own ([librewolf](../../../dotfiles/.librewolf/README.md)).

## Use it

```sh
python3 bin/gen-gtk-css.py washi          # one theme
python3 bin/gen-gtk-css.py                # each theme; prints "wrote <path>" per changed file
python3 bin/check-themes.py               # what bin/check.sh §14 runs, with each generator's --check
python3 bin/gen-gtk-css.py --check        # one of them: lists each stale output, exit 1
```

After editing a theme's palette, run every generator and the check, and commit the outputs with the palette:

```sh
python3 bin/gen-themes.py <id>            # the eight in order, then check-themes.py --all
python3 bin/gen-themes.py --check         # what §14 checks, in one run: writes nothing
```

`gen-themes.py <id>` runs these, and stops at the first that fails:

```sh
python3 bin/gen-rofi-themes.py <id>
python3 bin/gen-gtk-css.py <id>
python3 bin/gen-kitty-tabs.py <id>
python3 bin/gen-tui-themes.py <id>
python3 bin/gen-browser-css.py <id>
python3 bin/gen-yazi-flavors.py <id>
python3 bin/gen-halloy-themes.py <id>
python3 bin/gen-vscode-themes.py          # no id, so package.json lists each theme
python3 bin/check-themes.py --all
```

On a host, `dram theme <id>` shows the result ([Switcher](switcher.md)).
A new theme starts with `python3 bin/new-theme.py <id> --like washi --menu-name "<Drink>"`, which runs `gen-themes.py <id>` itself: [Adding a theme](../../../dotfiles/.config/themes/README.md#adding-a-theme).

## When it breaks

| Symptom | What it means | Fix |
|---|---|---|
| `<id>: waybar.css lacks [...]` and exit 1 | the palette misses a color that generator reads | define it in that theme's `waybar.css`, as the other themes do |
| §14 of `bin/check.sh` prints `theme schema (bin/check-themes.py):` | a theme breaks one of the ten rules | the indented lines under it name the theme, the file and what is wrong |
| `<id>: selected text kitty.conf selection_foreground/selection_background is 1.17:1 (...), below 4.5:1` | rule 9: a pair of that theme reads below its floor | change one of the two colors in that file until the ratio clears the floor, then `python3 bin/gen-themes.py <id>` |
| §14 warns `themes: contrast below the floor in N pair(s) of existing themes, waived ...` | a pair `CONTRAST_WAIVERS` lists is still below its floor | retune the theme; once the pair passes, §14 warns `drop them` and the line leaves `CONTRAST_WAIVERS` |
| §14 of `bin/check.sh` prints `theme outputs are stale — python3 bin/gen-<name>.py, then commit:` | a palette or a template changed after that generator last ran, or an output was edited by hand | `python3 bin/gen-themes.py`, and commit what it wrote; `git rm` a path listed as `not generated any more` |
| `new-theme: ...` and exit 1 before anything is copied | the id, the drink or the title is taken or malformed | pick another; the message names the theme that has it |

## Limits

- A run without `--check` does not remove what it no longer writes.
  A theme that is renamed or removed leaves its yazi flavor, its Halloy theme and its editor theme behind until `git rm` removes them.
- The generators read colors with regular expressions: `@define-color <name> #rrggbb;` in `waybar.css`, `<key> = "rgba(rrggbbaa)"` in `palette.lua`, `<key> #rrggbb` in `kitty.conf`.
  `bin/check-themes.py` rule 2 fails on another spelling in the CSS files and `palette.lua`; in `kitty.conf` such a color is a missing key.
- The contrast check measures the pairs the hand-written files define, not what the generators derive from them, and WCAG 2's ratio, which overrates some dark pairs; the yazi, editor and Halloy outputs lift their own inks instead.
- `bin/new-theme.py` copies colors, and the copy reads exactly as well as its source, waivers aside.
- `VERSION` in `gen-vscode-themes.py` is bumped by hand.
