# themes

[Design](../../../docs/design/README.md) › [Themes](../../../docs/design/README.md#themes) › Palettes

Twenty-three color themes, one directory each, which the desktop's apps read through one symlink.
Each theme is a paper color, a body ink and one accent ink, written out in the format each app wants: CSS for Waybar and GTK, a block for `kitty.conf`, a Lua table for Hyprland.
The bar shows each theme under a drink name, and the [gallery](../../../docs/design/README.md) pictures all of them.
The directory name is the stable id that scripts and the `current` symlink use.

| | |
|---|---|
| Needs | the apps you theme, each with one include line; Python 3 to regenerate the six generated files |
| Copy alone | yes: copy the directory, link `current` to one theme, add one include line per app |
| License | MIT, except the ported palettes, which keep their upstream licenses (see the table below): the six from ryoku-arch are GPL-3.0 |

## What it needs

- The apps that read the files.
  Tested on cabin in 2026-10: Hyprland 0.56.2 with its Lua config, Waybar 0.15.0, kitty 0.49.2, rofi 2.0.0, swaync 0.12.6, swayosd 0.3.2, hyprlock 0.9.6, nwg-drawer 0.7.5, gsimplecal 2.5.3, cava 1.0.0, satty 0.22.0, LibreWolf and Thunderbird 157.
- GTK 3.24 and 4.24 with adw-gtk-theme 6.5 for `gtk.css` and `gtk3.css`.
  The two files recolor adw-gtk3 and libadwaita, so another GTK theme ignores most of them.
- btop 1.4 or later, which looks a theme up by name in its own themes directory.
- fzf with `FZF_DEFAULT_OPTS_FILE` support.
- Python 3 (3.14 tested) for the generators in `bin/` and for `bin/check-themes.py`.
- Not needed: Nix, Home Manager or `dram`.
  `dram-theme` switches themes and reloads the apps, and a symlink plus the reloads do the same by hand.

The files for apps you do not run do no harm: nothing reads them.

## Copy it alone

1. Copy `dotfiles/.config/themes/` to `~/.config/themes/`.
2. Pick a theme with a relative link: `ln -sfn washi ~/.config/themes/current`.
3. Add the line for each app you use, always through `current`:

   | App | Line | In |
   |---|---|---|
   | Waybar | `@import url("../themes/current/waybar.css");` | `~/.config/waybar/style.css` |
   | swaync | `@import url("../themes/current/swaync.css");` | `~/.config/swaync/style.css` |
   | swayosd | `@import url("../themes/current/swayosd.css");` | `~/.config/swayosd/style.css` |
   | nwg-drawer | `@import url("../themes/current/waybar.css");` | `~/.config/nwg-drawer/drawer.css` |
   | rofi | `@theme "~/.config/themes/current/rofi.rasi"` | `~/.config/rofi/config.rasi` |
   | kitty | `include ~/.config/themes/current/kitty.conf` | `~/.config/kitty/kitty.conf` |
   | hyprlock | `source = ~/.config/themes/current/hyprlock.conf` | `~/.config/hypr/hyprlock.conf` |
   | Hyprland | `local theme = dofile(os.getenv("HOME") .. "/.config/themes/current/palette.lua")` | `~/.config/hypr/hyprland.lua` |
   | GTK 4 | a symlink `~/.config/gtk-4.0/gtk.css` to `~/.config/themes/current/gtk.css` | |
   | GTK 3 | a symlink `~/.config/gtk-3.0/gtk.css` to `~/.config/themes/current/gtk3.css` | |
   | fzf | `export FZF_DEFAULT_OPTS_FILE=~/.config/themes/current/fzf.opts` | your shell's profile |
   | btop | a symlink `~/.config/btop/themes/dram.theme` to `~/.config/themes/current/btop.theme`, then `color_theme = "dram"` | `~/.config/btop/btop.conf` |

   The relative `@import` lines resolve against the app's own directory under `~/.config`, so they work only when the app loads its stylesheet from there.
4. Reload: `hyprctl reload`, `pkill -SIGUSR1 kitty`, and restart Waybar, which keeps an imported color file cached.
5. To switch later, repoint `current` and reload again.
   Or copy `dotfiles/.local/bin/dram-theme`, which also patches cava, satty, yazi, VSCodium and Halloy and restarts the bar: see the [switcher](../../../docs/design/themes/switcher.md).

It worked when `readlink ~/.config/themes/current` prints the theme's id and kitty, Waybar and rofi show its paper and its accent.

## How it is wired here

`modules/cli.nix` links `dotfiles/.config/themes` whole to `~/.config/themes`.
On the first activation it also links `current` to washi, because Hyprland does not start while `palette.lua` is missing.
`dram theme`, which is `dotfiles/.local/bin/dram-theme`, repoints `current`, rewrites the machine-state files and reloads the apps: the [switcher](../../../docs/design/themes/switcher.md) page has the details.
Eight scripts in `bin/` write the generated files from the hand-written ones, and `bin/gen-themes.py` runs them all in order: the [generators](../../../docs/design/themes/generators.md) page lists them.
`bin/check.sh` §14 runs `bin/check-themes.py`, which fails when the theme directories stop matching or a color pair falls below its contrast floor:

| Rule | What fails |
|---|---|
| 1 | a theme whose file set differs from the others |
| 2 | a hand-written file whose keys differ from the same file in another theme; a `@define-color` that is not `#rrggbb`, or a `palette.lua` color that is not `"rgba(rrggbbaa)"`, the only spellings the generators read |
| 3 | a `meta.sh` that does not source under bash, lacks one of its six keys or writes it other than `KEY="value"` at the start of a line, repeats another theme's `MENU_NAME`, or names it so that `dram theme` refuses it |
| 4 | a `VSCODIUM_THEME` other than `Letterpress — <MENU_NAME>` |
| 5 | a `YAZI_FLAVOR` other than `letterpress-<id>`, a flavor directory that does not exist, or a missing Halloy theme `dotfiles/.config/halloy/themes/letterpress-<id>.toml` |
| 6 | an accent that differs between the six places listed under [The accent contract](#the-accent-contract) |
| 7 | light and dark said two ways: a `COLOR_SCHEME` other than `prefer-dark` or `prefer-light`, a `GTK_THEME_NAME` that does not match it, or a paper that is light under `prefer-dark` or dark under `prefer-light` |
| 8 | an id other than lower-case letters, digits and hyphens, or a `waybar.css` whose first line does not name the theme or names it as another theme does |
| 9 | a color pair below its floor under [Contrast](#contrast) |
| 10 | a day and night pair in `dram-theme-auto` that is not a light theme and a dark one |

Rule 1 is why this README sits here and never inside a theme's directory.
Rule 8 catches a copy that kept its source's name, which the btop, cava, yazi and Halloy outputs would carry.
The boot chain does not follow the theme: rEFInd, Plymouth and ly keep a fixed house palette, explained under [boot screens](../../../docs/design/shell-and-bars/boot-screens.md).
The steps for switching and for adding a theme on a host are in [handbook chapter 6](../../../docs/records/handbook/06-theme-and-look.md).

## The palette slots

`waybar.css` holds the master palette: 21 colors under Catppuccin's names, defined the same way in each theme.
Fill them from any palette and the generators do the rest.

| Slot | What it is | Read by |
|---|---|---|
| `base` | the paper: window, bar and editor background | the generators, Waybar, swaync, nwg-drawer, gsimplecal, qutebrowser |
| `mantle` | one step off the paper: sidebars, inputs, the reading surface | GTK, the browser chrome, VSCodium, Halloy, qutebrowser |
| `crust` | the deepest step: the gradient's foot, the mail app's rail | GTK, the browser chrome, VSCodium, qutebrowser, Hyprland's workspace overview |
| `text` | the body ink | the generators, Waybar, swaync, nwg-drawer, gsimplecal, qutebrowser |
| `subtext` | the second ink: dates, captions, comments, inactive titles | Waybar, rofi, the kitty tab bar, btop, yazi, VSCodium, the browser chrome, Halloy |
| `overlay` | the faint ink: disabled text and placeholders | btop, yazi, VSCodium, the browser chrome, Halloy, qutebrowser |
| `surface0` | a paper shade: the cursor row, cards, popovers on a dark page | GTK, rofi, btop, yazi, VSCodium, the browser chrome, Halloy, qutebrowser |
| `surface1` | a deeper shade: selected rows | rofi, btop, yazi, VSCodium, the browser chrome, Halloy, qutebrowser |
| `red`, `green`, `yellow` | error, success and warning | GTK, Waybar, the browser chrome, yazi, VSCodium, Halloy, qutebrowser |
| `blue`, `teal`, `peach`, `mauve` | syntax and file-type hues; `blue` is also the link color | VSCodium, yazi; `blue` and `mauve` Halloy's status text; `teal`, `peach` and `mauve` qutebrowser |
| `sky` | a light blue | qutebrowser's passthrough mode and hovered links |
| `maroon`, `pink`, `lavender`, `sapphire` | the rest of Catppuccin's set | nothing reads them since the Windows look left with Windows (2026-11-28) |
| `accent` | the one accent ink | see [The accent contract](#the-accent-contract) |

The other hand-written files repeat part of that palette in their own syntax:

| File | Keys |
|---|---|
| `palette.lua` | `accent`, `accent_dim` (the accent's darker step), `active1`, `active2`, `angle`, `inactive`, `shadow`, as `rgba(rrggbbaa)` strings |
| `hyprlock.conf` | `$base`, `$base90`, `$text`, `$subtext`, `$accent`, `$check`, `$fail`, as `rgba(r, g, b, a)` |
| `swaync.css` | ten of the waybar names, from `base` to `accent` |
| `swayosd.css` | `osd-bg`, `osd-border`, `osd-fg`, `osd-progress`, `osd-trough` |
| `kitty.conf` | `foreground`, `background`, the selection and cursor colors, `color0` to `color15`, the window borders, `url_color`, `cursor_trail_color` |
| `fzf.opts` | fzf's `--color` lines |
| `satty.toml` | one `palette = [...]` line of four to six annotation colors |

## The accent contract

Each theme names its accent in six places, all with the same hex, and `bin/check-themes.py` rule 6 fails otherwise:

| Slot | File | Read by |
|---|---|---|
| `@define-color accent` | `waybar.css` | Waybar's workspace numeral and hover rules; nwg-drawer and gsimplecal import it |
| `@define-color accent` | `swaync.css` | the rule down a notification's edge, the do-not-disturb switch |
| `@define-color osd-progress` | `swayosd.css` | the volume and brightness bar |
| `$accent` | `hyprlock.conf` | the rule under the clock and `check_color` |
| `accent` | `palette.lua` | Hyprland's active border, a 45° gradient from `accent` to `accent_dim`. The generators read the accent here or from `waybar.css`, which `bin/check-themes.py` keeps equal |
| `cursor_trail_color` | `kitty.conf` | the cursor's trail; the generated tab-bar lines take it too |

`hyprland.lua` falls back to `active1` and `active2` when a theme has no `accent`.
One exception is written into the checker: solarized-paper's OSD bar is `#826200`, its darker yellow, in place of `#b58900`, so the bar reads on the light paper.
The accent is the color each theme already used for the active border: vermilion `#c0442b` for washi, ochre for cassette, amber `#b58900` for solarized-paper, Catppuccin's Peach for the two Catppuccin themes, darkened on Latte as its other hues are.

## Contrast

`bin/check-themes.py` rule 9 measures the WCAG 2 contrast ratio of each pair a theme's files define, from the theme's own hex values:

| Pair | Files and keys | Floor | Warned below |
|---|---|---|---|
| ink on paper | `waybar.css` `text` on `base`; `kitty.conf` `foreground` on `background`; `fzf.opts` `fg` on `bg` | 4.5:1 | 7:1 |
| accent on paper | `waybar.css` `accent` on `base` | 3:1 | |
| selected text | `kitty.conf` `selection_foreground` on `selection_background`; `fzf.opts` `fg+` on `bg+`, and `fg` on `selected-bg` | 4.5:1 | |
| inactive text | `waybar.css` `subtext` on `base`; `kitty.conf` `inactive_tab_foreground` on `inactive_tab_background` | 3:1 | 4.5:1 |

4.5:1 is WCAG's AA level for text and 7:1 its AAA level; 3:1 is its level for large text and for the parts of an interface, which is what an accent rule or numeral is.
WCAG exempts inactive controls, so inactive text gets the lower floor and a warning under AA.
A pair a file leaves out, such as `selection_foreground none` in kitty, is not measured.

A pair below its floor fails the check, except the twelve that `CONTRAST_WAIVERS` in the script lists.
They were below it when the check was added on 2026-11-29, after that day's retune, and they only warn, with their ratios:

| Theme | Pair below its floor |
|---|---|
| aqua, cassette, catppuccin-latte, everforest, gruvbox-dark, mountains, soft-color, washi | kitty's selected text, from 1.14:1 (cassette) to 3.16:1 (gruvbox-dark): six of them set the selection in the paper's own color, everforest and gruvbox-dark in a grey ink |
| catppuccin-latte, rose-pine, solarized-paper | fzf's marked lines, `fg` on `selected-bg`, from 3.25:1 to 4.39:1 |
| solarized-paper | its accent on the paper, 2.98:1 |

A waiver whose pair passes again warns until its line is dropped.
A new theme has no waiver: copied from washi, it fails on washi's kitty selection until `selection_foreground` is an ink.

## What each theme file controls

Fifteen files, the same set in each theme (rule 1):

| File | Read by | How | Written by |
|---|---|---|---|
| `waybar.css` | Waybar, nwg-drawer, gsimplecal, `quote-wallpaper.sh`, the generators | `@import` through `current` | hand |
| `swaync.css` | swaync | `@import` | hand |
| `swayosd.css` | swayosd | `@import` | hand |
| `hyprlock.conf` | hyprlock | `source` | hand |
| `palette.lua` | `hyprland.lua` | `dofile()` at start and on `hyprctl reload` | hand |
| `kitty.conf` | kitty | `include`; kitty reloads on SIGUSR1 | hand, except five tab-bar lines from `bin/gen-kitty-tabs.py` |
| `fzf.opts` | fzf | `FZF_DEFAULT_OPTS_FILE` | hand |
| `satty.toml` | satty | `dram-theme` copies its `palette = [...]` line into `~/.config/satty/config.toml` | hand |
| `meta.sh` | `dram-theme`, the bar's nameplate, the generators | sourced as shell | hand |
| `rofi.rasi` | rofi | `@theme` | `bin/gen-rofi-themes.py`, from `dotfiles/.config/rofi/theme.rasi.tmpl` |
| `gtk.css` | GTK 4 and libadwaita apps | linked at `~/.config/gtk-4.0/gtk.css` | `bin/gen-gtk-css.py` |
| `gtk3.css` | GTK 3 apps through adw-gtk3 | linked at `~/.config/gtk-3.0/gtk.css` | `bin/gen-gtk-css.py` |
| `browser.css` | the LibreWolf and Thunderbird chrome | linked into each profile as `chrome/letterpress-colors.css` | `bin/gen-browser-css.py` |
| `btop.theme` | btop | linked at `~/.config/btop/themes/dram.theme` | `bin/gen-tui-themes.py` |
| `cava.theme` | cava | `dram-theme` splices it into the `[color]` block of cava's config | `bin/gen-tui-themes.py` |

`meta.sh` holds what is not a color:

| Key | Value |
|---|---|
| `GTK_THEME_NAME` | `adw-gtk3-dark` on a dark theme, `adw-gtk3` on a light one |
| `COLOR_SCHEME` | `prefer-dark` or `prefer-light`: the portal's color scheme, GTK's dark flag and the generators' light or dark derivations |
| `BAT_THEME` | the bat theme |
| `YAZI_FLAVOR` | `letterpress-<id>`, the theme's generated yazi flavor |
| `VSCODIUM_THEME` | `Letterpress — <MENU_NAME>`, the theme's generated VSCodium theme |
| `MENU_NAME` | the drink: what the picker, the notifications and the bar's nameplate show |

Icons and the pointer do not change with the theme: `dram-theme` sets GNOME's Adwaita for both.
Qt has no theme file: Qt 6 apps take GTK's colors through Qt's gtk3 platform theme, `QT_QPA_PLATFORMTHEME=gtk3`, and Qt 5 apps such as Mumble keep Qt's own palette.

## Adding a theme

`bin/new-theme.py` does the copying and the naming, and `bin/gen-themes.py` the generating and the check; the colors are left to you.

1. Make the theme from the closest one, `washi` for a dark theme or `washi-day` for a light one:

   ```sh
   python3 bin/new-theme.py <id> --like washi --menu-name "<Drink>"
   ```

   It refuses an id that is not lower-case letters, digits and hyphens or that a theme has, and a drink another theme is called.
   It copies all 15 files, writes the title in each hand-written file's first line (the id in title case, or `--title "<Name>"`), and sets `YAZI_FLAVOR`, `MENU_NAME` and `VSCODIUM_THEME` in `meta.sh`.
   Then it runs `bin/gen-themes.py <id>` and prints the steps below.
   The copy still has its source's colors, so the check fails where the source has a waiver.
2. Replace the colors in `waybar.css`, `swaync.css`, `swayosd.css`, `kitty.conf`, `hyprlock.conf`, `fzf.opts` and `satty.toml`.
   In `palette.lua` set `accent`, `accent_dim`, `active1`, `active2`, `inactive` and `shadow`.
   Put the same accent hex in each of the six places of the accent contract.
3. In `meta.sh`, change `COLOR_SCHEME` and `GTK_THEME_NAME` together if the paper turned from dark to light or back, and `BAT_THEME` if the palette has a bat theme of its own.
4. Generate and check, and repeat steps 2 to 4 until the check passes:

   ```sh
   python3 bin/gen-themes.py <id>
   ```

   It runs the eight generators for `<id>` in order, `gen-vscode-themes.py` with no argument so that `package.json` lists the new theme, then `bin/check-themes.py --all`, which reads the theme before git tracks it.
5. A ported palette: its license in `REUSE.toml` and a row in [Where the palettes come from](#where-the-palettes-come-from).
   Add the theme's row to [the themes](../../../docs/design/README.md#the-themes) in Design, and change the theme count where a page states it.
6. `git add` the theme, its yazi flavor, its Halloy theme and `dotfiles/.vscode/extensions/letterpress-themes`, and commit them together.
7. `dram theme <id>`, then look at the bar, a kitty window, rofi (SUPER+R), a notification (`notify-send hi`), hyprlock (SUPER+L), a GTK app, Halloy and a Qt 6 app.

It worked when `bin/gen-themes.py <id>` ends with the check's summary line and no failure, and `dram theme <id>` prints `switched to <Drink> (<id>)`.
To undo it before the commit, delete the four paths of step 6 and run `python3 bin/gen-vscode-themes.py`.

`new-theme.py` is a tool and not a list of steps here because its edits are mechanical and easy to get wrong by hand: the title in eight file headers, which rule 8 catches when `waybar.css` keeps the old one, and the three `meta.sh` values that must agree with the id and the drink, which rules 3 to 5 catch.
The colors stay a hand step, because no tool knows the palette you want.

## Where the palettes come from

Licenses checked on GitHub on 2026-10-13.

| Theme | Ported from | Upstream license |
|---|---|---|
| `aqua`, `cassette`, `crt`, `mountains`, `soft-color`, `washi` | ryoku-arch (github.com/neur0map/ryoku-arch) | GPL-3.0 for the repository |
| `catppuccin-latte`, `catppuccin-mocha` | Catppuccin | MIT |
| `ember` | mine, an original palette: near-black charcoal, ash ink, an amber accent | MIT |
| `everforest` | Everforest Dark Medium (sainnhe/everforest) | MIT |
| `gruvbox-dark` | Gruvbox (morhetz/gruvbox) | MIT/X11, as its README states |
| `kanagawa` | Kanagawa Dragon (rebelot/kanagawa.nvim) | MIT |
| `kraft` | mine, an original palette: brown kraft paper, cream ink, a safety-orange stamp | MIT |
| `nord` | Nord (nordtheme/nord) | MIT |
| `oxocarbon` | Oxocarbon (nyoom-engineering/oxocarbon.nvim) | MIT |
| `parchment` | mine, an original palette: aged cream parchment, burnt-umber ink, a burnt-orange accent | MIT |
| `rose-pine` | Rosé Pine (rose-pine/kitty) | MIT |
| `sepia` | mine, an original palette: low-glare e-ink sepia, soft brown-black ink, a coffee-brown accent | MIT |
| `solarized-paper` | Solarized Light's paper with darker accents (altercation/solarized) | MIT |
| `terracotta` | mine, an original palette: light peachy clay, dark brown ink, a rust-orange accent | MIT |
| `tokyo-night` | Tokyo Night (folke/tokyonight.nvim, its kitty extra) | Apache-2.0 |
| `walnut` | mine, an original palette: reddish walnut wood, linen ink, a honey accent | MIT |
| `washi-day` | mine: the light twin of washi, its hues darkened for paper | MIT |

The six ryoku-arch palettes are under its repository's GPL-3.0, and `REUSE.toml` marks their directories so.

## License

MIT, Patrick Jordan, for the theme files I wrote and the generated ones.
The ported palettes keep the licenses in the table above.
