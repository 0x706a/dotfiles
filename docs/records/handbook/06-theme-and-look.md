# 6. Theme and look

[Docs](../../README.md) › [Handbook](README.md) › Theme and look

How to switch the [theme](../../glossary.md), follow the sun, change the wallpaper and the fonts, and add a theme or change one color everywhere.
Use it for the look of a host; a desktop that will not start after a switch is in chapter 11 §1.
The desktop is Letterpress: a printed page with one body ink and one accent ink per theme, serif type, hairlines instead of pills, and no icons in the bar.
Twenty-three color themes share that design and are named after drinks.
One command switches everything that lives in `$HOME`; the boot chain keeps a fixed house palette on purpose.

## Before you start

- A host that has finished chapter 2: `dram switch` ran, Hyprland starts, and the bar shows a drink's name at the left.
- `~/.config/themes/current` resolves: `readlink -f ~/.config/themes/current` prints a directory under `~/git/dotfiles/dotfiles/.config/themes/`.
  If it does not, `dram theme washi` makes it; Hyprland needs it to start.
- The four font families are present: `fc-list | grep -iE 'fraunces|literata|monaspace|garamond'` prints lines for all four; if one is missing, see [Fonts](#fonts).

## The twenty-three drinks

`dram theme --list` prints the bar name and the directory id of every theme.
Either form works on the command line (`dram theme "Old Fashioned"` and `dram theme cassette` are the same); scripts and the `current` link use the id.

| On the menu | id | light or dark |
|---|---|---|
| Aperol Spritz | `terracotta` | light |
| Aviation | `tokyo-night` | dark |
| Bellini | `washi-day` | light |
| Blue Lagoon | `aqua` | dark |
| Boulevardier | `washi` | dark |
| Brandy Alexander | `parchment` | light |
| Café au Lait | `sepia` | light |
| Clover Club | `soft-color` | dark |
| Dry Martini | `oxocarbon` | dark |
| Espresso Martini | `catppuccin-mocha` | dark |
| Gin and Tonic | `crt` | dark |
| Gold Rush | `solarized-paper` | light |
| Hot Toddy | `ember` | dark |
| Irish Coffee | `walnut` | dark |
| Jack Rose | `rose-pine` | dark |
| Last Word | `everforest` | dark |
| Old Fashioned | `cassette` | dark |
| Paper Plane | `kraft` | dark |
| Rob Roy | `mountains` | dark |
| Rusty Nail | `gruvbox-dark` | dark |
| Umeshu | `kanagawa` | dark |
| Vesper | `nord` | dark |
| White Russian | `catppuccin-latte` | light |

The name comes from `MENU_NAME` in `dotfiles/.config/themes/<id>/meta.sh`, and the light or dark column is that file's `COLOR_SCHEME`.
`washi` (Boulevardier) is the default seeded on a fresh host and the night half of the day and night pair; `washi-day` (Bellini) is the day half.

## Switching

```sh
dram theme                 # rofi picker (same as SUPER+T); Esc cancels, nothing changes
dram theme washi-day       # by id
dram theme "Gold Rush"     # by bar name
dram theme --list          # "<bar name>  <id>" per line
dram theme --ids           # ids only
```

`dram theme` is `dram-theme`.
A switch ends with the line `switched to <bar name> (<id>)` and exit 0, and a toast with the drink's name appears.
`no such theme: <x> (try --list)` and exit 1 means a typo.
To undo a switch, switch back: `dram theme <the old id>`.

What a switch touches, all without sudo and all inside `$HOME`:

- `~/.config/themes/current` is pointed at the new theme, and everything that `@import`s, `include`s, `source`s or `dofile()`s a file under that path sees it: waybar, swaync, swayosd, rofi (and so the power menu), kitty, hyprlock, Hyprland's border palette, fzf, and the browser and mail chrome.
  Qt apps follow the GTK theme (`QT_QPA_PLATFORMTHEME=gtk3`); there is no Qt theme file.
- gsettings: the GTK theme (`adw-gtk3-dark` or `adw-gtk3`), `color-scheme`, the icon theme and cursor (`Adwaita` for both, the same on every theme), and the UI fonts (`Literata 11`, `Literata 12`, `Monaspace Xenon 11`).
  `hyprctl setcursor` applies the cursor live.
- Files that cannot include a path are edited in place: bat, btop, cava, yazi's `theme.toml`, satty's palette line, GTK `settings.ini`, and `"workbench.colorTheme"` in VSCodium's `settings.json` (set to `Letterpress — <bar name>`).
  A file missing on a fresh host is seeded from its tracked `*.default` twin first.
- Reloads: the quote wallpaper renders again in the new colors (about 3 s), `hyprctl reload`, waybar restarts, swaync reloads, kitty, cava and btop get their signals, swayosd restarts.

What it does not touch:

- Apps that read their style once at start: GTK and Qt apps already open, Chromium, LibreWolf and Thunderbird; restart them.
  rofi (the power menu too) and hyprlock pick the theme up on their next open, and the toast says so.
- The greeter.
  ly uses the fixed house palette in `system/boot-screens/house-palette.sh` (dark paper `#1c140f`, ink `#e6d6cb`, vermilion `#c0442b`), the same on every host and independent of the desktop theme: it is what is left when the desktop is broken.
  Changing a value there is a deliberate act, followed by `sudo bash system/ly-setup.sh`.
  The boot menu (rEFInd, `system/refind-setup.sh`) and the splash (Plymouth, `system/plymouth-setup.sh`) use the same palette ([Boot chain](../../platforms/arch/boot-chain.md)), and `dram apply` runs both through `system/boot-screens-setup.sh`.
- Flatpak apps, whose sandbox has its own fontconfig and GTK, and Steam.
  There is no folder-icon accent: Papirus and `papirus-folders` left on 2026-10-10.

## Day and night, and the night light

`dram-theme-auto` runs every 10 minutes and at login, from a systemd user timer in `modules/desktop.nix`.
It follows the sun between two themes, `washi-day` from sunrise to sunset and `washi` otherwise, and it switches only while the current theme is one of those two, so a theme picked by hand is never overridden.
Any other theme opts out of the schedule by being chosen.

The same clock drives the night light: `hyprland.lua` starts `hyprsunset` at login with no color shift, and `dram-theme-auto` sets `temperature 4000` after sunset and `identity` after sunrise over its IPC.

See today's decision, changing nothing:

```sh
dram-theme-auto --print
```

It prints two lines, for example:

```text
location 42.36 -71.06  sunrise 06:46  sunset 18:16  now=night
current=washi  want=washi  action=none  night light=4000K
```

`action=switch` means the next timer tick would call `dram-theme`.
Exit 1 means the wanted theme is not installed.

The location comes from `dram.location` in `modules/hosts/<host>.nix`: one string `"LAT LON"` in decimal degrees, east positive, with Boston (`42.36 -71.06`) the default in `modules/options.nix`.
`dram switch` writes it to `~/.config/dram/location` and `~/.config/dram/facts.lua`.
After a move: change the option, commit, `dram switch`, and `dram-theme-auto --print` shows the new sunrise and sunset (chapter 9 §2).
Sun times are computed locally, by the NOAA approximation to about 2 minutes; nothing is fetched.

`SUPER+ALT+N` (`nightlight.sh`) overrides it by hand: it forces 4000 K now, and the next press hands control back to the sun.
The schedule has no fixed clock times; `hyprsunset.conf` only caps gamma.

## Wallpaper

The wallpaper is a quote, rendered as a page in the active theme's colors:

- `quote-wallpaper.sh` builds an HTML page per output and screenshots it with headless Chromium, for real fonts and kerning, writes the PNGs to `~/pictures/wallpapers/` and shows them through `awww-daemon`.
  One output gets a random English quote (Fraunces, cached offline from pyjama.sh); a second output gets a Russian proverb from `~/.config/quote-wallpaper/quotes-ru.txt` (EB Garamond, since Fraunces has no Cyrillic).
  The colors come from `~/.config/themes/current/waybar.css`, so the wallpaper never disagrees with the bar.
- It runs at login (`hyprland.lua`), after each `dram theme`, and on monitor hotplug.
  By hand: `quote-wallpaper.sh` for everything, `--en` or `--ru` for one new quote, `--show` to show the cached renders again without rendering.
- `SUPER+SHIFT+W` (`wallpaper-menu.sh`) lists the images in `~/pictures/wallpapers` in rofi and fades the chosen one onto the focused monitor.
  It overrides one output by hand; the next theme switch or hotplug paints the quote again.
- A theme can replace all of this: an executable `dotfiles/.config/themes/<id>/wall.sh` runs instead of the generator, with the same arguments.
  No shipped theme has one.
- The paper grain over the whole screen is a Hyprland screen shader (`dotfiles/.config/hypr/shaders/grain.frag`), cleared while gamemode runs.

[Wallpaper](../../design/themes/wallpaper.md) has the layout rules, the corpora and the checks on the host.

## Fonts

| Face | Role | Comes from |
|---|---|---|
| Fraunces | display: the bar's nameplate, the clock, `№ n`, the hyprlock time, search entries | nixpkgs `fraunces`, `home.packages` in `modules/desktop.nix` (`dram switch`) |
| Literata | text and UI: every word at 14 px and below, the GTK and Qt UI font, captions, Cyrillic | nixpkgs `literata` (`dram switch`) |
| Monaspace Xenon and Radon | mono: kitty, the editor, every readout | pacman `otf-monaspace` (`packages/roles/desktop.txt`) |
| EB Garamond Italic | hero italic at 15 px and above: the Russian date, prompts, the quote wallpaper | nixpkgs `eb-garamond`, plus the tracked `dotfiles/.local/share/fonts/EBGaramond-Italic.ttf` |
| Symbols Nerd Font Mono | the only icon source, never in the bar | pacman `ttf-nerd-fonts-symbols-mono` (`packages/roles/desktop.txt`) |
| Noto Sans, Serif and Emoji | the plain generics for pages that ask for them | pacman `noto-fonts`, `noto-fonts-emoji` |

`fonts.fontconfig.defaultFonts` in `modules/desktop.nix` sets serif to Literata, EB Garamond, Noto Serif, and monospace to Monaspace Xenon, JetBrainsMono Nerd Font; sans-serif stays Noto Sans.
`~/.config/fontconfig/conf.d/60-letterpress.conf` appends Literata as a weak Cyrillic fallback behind Fraunces and EB Garamond.
Fraunces is never used for Russian.

Check a host:

```sh
fc-list | grep -iE 'fraunces|literata|monaspace|garamond' | wc -l   # > 0 for each family
fc-match -s serif | head -2                                          # Literata, EB Garamond
fc-match "Symbols Nerd Font Mono"                                    # SymbolsNerdFontMono-Regular.ttf
gsettings get org.gnome.desktop.interface font-name                  # 'Literata 11'
```

A nixpkgs face missing means `dram switch` has not run since `modules/desktop.nix` listed it.
A pacman face missing is fixed with `sudo pacman -S --needed otf-monaspace ttf-nerd-fonts-symbols-mono noto-fonts`.
With a face missing the layout still works in the fallbacks; it only looks like last week.

## The design contract

Every theme is paper plus two inks.
The body ink is `@text`, and the accent is one color per theme, the same hex in six places, used only as a rule, a numeral or a cursor, never as a fill:

- `@define-color accent` in `waybar.css` and `swaync.css`;
- `@define-color osd-progress` in `swayosd.css`;
- `$accent` in `hyprlock.conf`;
- `palette.accent` in `palette.lua`, with `accent_dim` a darker step of it;
- `cursor_trail_color` in `kitty.conf`.

`bin/check-themes.py` fails a theme whose six disagree, solarized-paper's darker OSD bar excepted, and one whose accent reads below 3:1 on its paper ([the accent contract](../../../dotfiles/.config/themes/README.md#the-accent-contract)).

Chrome is flat, with 3 to 4 px radii and 1 px hairlines in `alpha(@text,.18)`.
The bar is a masthead with the drink's name in Fraunces, the workspace as `№ 4`, a Russian date in EB Garamond italic, and small-cap captions instead of icons.
Nothing in the look uses Nerd glyphs as decoration, all capitals, 20 px bubbles, neon or redaction bars.
The full contract, per surface and per size, is [Design](../../design/README.md).

## Adding a theme

Use it to add a drink.
A theme is `dotfiles/.config/themes/<id>/` with the same 15 files as every other theme, six of them generated from the others.
It works on the Mac or a host.

1. Make the theme from the closest one, `washi` for dark or `washi-day` for light; `bin/new-theme.py` copies it, names it, generates its outputs and runs the check.
   ```sh
   cd ~/git/dotfiles
   python3 bin/new-theme.py <id> --like washi --menu-name "<Drink>"
   ```
   It refuses an id or a drink another theme has, before it copies anything.
   The copy still has washi's colors, so its check fails on washi's kitty selection, which reads at 1.17:1; step 2 fixes that.
2. Edit the hand-written files: `waybar.css` (the `@define-color` palette, which the wallpaper and the generators also read), `swaync.css`, `swayosd.css`, `kitty.conf` (each color but the five tab lines; `selection_foreground` an ink that reads on `selection_background`), `hyprlock.conf`, `fzf.opts`, `satty.toml`, and `palette.lua` (`accent`, `accent_dim`, `active1/2`, `inactive`, `shadow`).
   Put the same accent hex in the six places of the [accent contract](../../../dotfiles/.config/themes/README.md#the-accent-contract).
   In `meta.sh`, change `COLOR_SCHEME` and `GTK_THEME_NAME` together if the paper turned light or dark, and `BAT_THEME` if the palette has its own.
3. Generate the derived files and check them; run it again after each change to step 2 until it ends with the check's summary line.
   ```sh
   python3 bin/gen-themes.py <id>     # the eight generators, then bin/check-themes.py --all
   ```
   A contrast line names the file, the pair and its ratio: change one of the two colors ([Contrast](../../../dotfiles/.config/themes/README.md#contrast)).
4. Add the row to the table in [Design](../../design/README.md#the-themes) and, for a ported palette, its license to `REUSE.toml` and [the themes' sources](../../../dotfiles/.config/themes/README.md#where-the-palettes-come-from); then check and commit.
   ```sh
   bash bin/check.sh          # ends with: all checks passed, N warning(s)
   git add -A dotfiles/.config/themes/<id> dotfiles/.config/yazi/flavors/letterpress-<id>.yazi dotfiles/.config/halloy/themes/letterpress-<id>.toml dotfiles/.vscode/extensions/letterpress-themes docs
   git commit -m "themes: <id> (<MENU_NAME>)"
   ```
   A `failure(s)` line from `check.sh` names the file; fix it and run it again.
5. Bring the commit to a host (chapter 4 §8, or `bin/push-host.sh <user>@<address>` to a host on channel `main`), then `dram theme <id>`.
6. Look at each surface: waybar, a kitty window, rofi (`SUPER+R`), a toast (`notify-send hi`), hyprlock (`SUPER+L`), a GTK app, a Qt 6 app, yazi, btop, Halloy, the editor, the wallpaper.

It worked when `dram theme <id>` prints `switched to <MENU_NAME> (<id>)`, and every surface in step 6 shows the new palette.
To undo it, revert its commit (`git revert <commit>`), and `dram theme washi` on each host that used it.

## Changing one color everywhere

Use it for the accent, the usual case, or any other palette slot (`@base`, `@text`, `@subtext`, …), which is the same procedure with a different `@define-color` line.
For theme `<id>`:

1. Change the hex in the six places: `waybar.css` and `swaync.css` (`@define-color accent`), `swayosd.css` (`@osd-progress`), `hyprlock.conf` (`$accent`), `palette.lua` (`accent`, and `accent_dim` to a darker step of it), `kitty.conf` (`cursor_trail_color`).
2. Run the generators for that theme again, and the check: `python3 bin/gen-themes.py <id>`.
   They derive the GTK, rofi, TUI, browser, yazi, Halloy and editor colors from `waybar.css`, `palette.lua` and `kitty.conf`, and the check measures the new color's contrast.
3. Check, commit, bring it to the host, and reload.
   ```sh
   bash bin/check.sh
   dram theme <id>
   ```

It worked when running the generators a second time makes no diff (`git status --short` is empty); a diff means a hand-written file and a generated one disagree.
To undo it, `git checkout -- dotfiles/.config/themes/<id>` before the commit, or revert the commit after it.

## The editor, browser and mail chrome

These three read their theme from a profile, which does not exist until the app has been opened once:

- VSCodium: the themes are one local extension (`dotfiles/.vscode/extensions/letterpress-themes`, linked at `~/.vscode-oss/extensions/pj.letterpress-themes` by `modules/desktop.nix`), registered in `~/.vscode-oss/extensions/extensions.json` by `codium-themes-install`, which `dram theme` runs each time.
  `settings.json` is seeded from `settings.json.default` by `dram switch`, so there is nothing to launch first.
  A window open during the switch shows the new theme after `Developer: Reload Window`, and the color theme itself reloads live.
- LibreWolf and Thunderbird: `dram theme` links the tracked `userChrome.css` and `themes/current/browser.css` into each profile's `chrome/` directory, and seeds Thunderbird's `user.js` once.
  A profile exists only after the first launch, so on a new host: open the app once, close it, `dram theme <id>`, and open it again.
  Both read the sheets at startup, so each later theme change needs a restart of the app.

## Done when

- [ ] `systemctl --user list-timers` lists `dram-theme-auto.timer`
- [ ] `dram theme <id>` prints `switched to <bar name> (<id>)`, and the bar's nameplate shows that drink
- [ ] `dram doctor` prints `[ok] theme: <id>` in the `dram` section, and no `[!]` lines
- [ ] `dram-theme-auto --print` shows the host's sunrise and sunset, and `action=none` while a theme picked by hand is active
- [ ] `SUPER+ALT+N` warms the screen, and a second press returns it to the schedule
- [ ] the four font checks above answer as listed
- [ ] LibreWolf, Thunderbird and VSCodium show the theme's chrome after one restart

## Background

[Design](../../design/README.md) has the rules of the look, the themes and their files, and [Wallpaper](../../design/themes/wallpaper.md) the wallpaper, the grain shader, day and night, and the night light.
Each script answers `--help`: `dram theme`, `dram-theme-auto`, `quote-wallpaper.sh`, `wallpaper-menu.sh`, `nightlight.sh`.

Decided in [0013](../../../decisions/0013-software-rules-and-waivers.md) (Papirus and `papirus-folders` left with the software rules).
