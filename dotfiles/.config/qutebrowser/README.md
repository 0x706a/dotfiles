# qutebrowser

[Toolchain](../../../docs/toolchain/README.md) › [The standard app set](../../../docs/toolchain/README.md#the-standard-app-set) › Keyboard browser

The configuration of qutebrowser, the keyboard-driven browser beside LibreWolf: the active theme's colors, the house fonts and a tab bar that hides while one tab is open.
`config.py` is the whole configuration: it turns off the file the settings dialog writes, so a setting changed in the browser lasts until it restarts.

| | |
|---|---|
| Needs | qutebrowser 3.7.0, tested 2026-10; Literata and Monaspace Xenon; a theme at `~/.config/themes/current`, or Catppuccin Mocha's colors stand in |
| Copy alone | yes |
| License | MIT |

## What it needs

- qutebrowser 3.7.0 from Arch's `extra` repo, tested 2026-10, listed in `packages/roles/desktop.txt`.
- Literata for the interface and the pages' serif and standard faces, and Monaspace Xenon for fixed-width text ([Typography](../../../docs/design/typography/README.md)).
  Sans-serif is left to fontconfig.
- A [theme](../themes/README.md) linked at `~/.config/themes/current`, for the colors.
  Without one, `config.py` uses Catppuccin Mocha's.
- Not needed: Nix, Home Manager or `dram`.

## Copy it alone

1. Copy `config.py` to `~/.config/qutebrowser/config.py`.
2. Start qutebrowser, or run `:config-source` in one that is open.
   The tab bar is hidden with one tab open, the status bar shows the URL, scroll position, history and tabs, and a search with no prefix goes to DuckDuckGo.

## How it is wired here

`modules/desktop.nix` links `config.py` alone to `~/.config/qutebrowser/config.py` on hosts with the desktop role, so this README stays in the repo.
qutebrowser's own files in that folder, `autoconfig.yml` and the quickmarks, stay in `$HOME`.

`config.load_autoconfig(False)` makes `config.py` the only source of settings.
The colors come from the active theme: `config.py` reads the palette slots of `~/.config/themes/current/waybar.css` each time it runs, and light or dark from `COLOR_SCHEME` in its `meta.sh`.
Catppuccin Mocha's values stand in for a slot the theme lacks, and for the whole palette on a machine without a theme.
The accent marks completion matches, hints, the loading indicator and the progress bar.
`dram theme` runs `:config-source` in an open qutebrowser, so the interface changes at once; the pages' color scheme changes at the next start ([Switcher](../../../docs/design/themes/switcher.md#what-a-switch-changes)).

| Setting | Value |
|---|---|
| Fonts | the interface in Literata 11 pt; on pages, Literata as the standard and serif faces and Monaspace Xenon as the fixed face |
| Tabs | at the top, shown with two or more, a 2 px loading indicator, the title after an audio mark |
| Pages | `preferred_color_scheme` is `"light"` under a light theme and `"dark"` otherwise, which asks a site for that style without inverting it; no autoplay |
| Search | DuckDuckGo by default; `g` Google, `aw` the Arch wiki, `gh` GitHub, `yt` YouTube |
| Downloads and completion | downloads at the bottom; the completion list a third of the window at most, shrunk to fit |

## Files

| File | What it does |
|---|---|
| `config.py` | the whole configuration: fonts, behavior, search engines and the colors of each part of the interface |

## License

MIT, Patrick Jordan.
The fallback color values are Catppuccin Mocha's palette, which Catppuccin publishes under MIT.
