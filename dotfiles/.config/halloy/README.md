# halloy

[Design](../../../docs/design/README.md) › [Themes](../../../docs/design/README.md#themes) › Halloy

Halloy is the chat role's IRC client, and `themes/` holds one generated Letterpress theme for it per [theme](../themes/README.md).
A Halloy theme sets the chat as a printed page: every surface is the paper, panes and rules are hairlines, the text is ink, and one accent ink marks the unread dot, the focused pane, the backlog rule and links.
The sixteen IRC colors are the terminal's own, and `dram theme` names the active theme's file in Halloy's config.

| | |
|---|---|
| Needs | Halloy 2026.10, tested against its source and documentation on 2026-11-29; Python 3 only to regenerate the themes |
| Copy alone | yes: copy one theme file into Halloy's `themes/` folder and name it in `config.toml` |
| License | MIT |

## What it needs

- Halloy 2026.10 from Arch's `extra` repo, listed in `packages/roles/chat.txt`.
  Its theme format is the one of 2024.11 and later; an older Halloy ignores these files.
  It reloads its config and theme on `SIGUSR1` from 2026.10 on.
- To regenerate the themes: Python 3 and each theme's `waybar.css`, `palette.lua` and `kitty.conf` in `dotfiles/.config/themes/`, which `bin/gen-halloy-themes.py` reads.
- Not needed: Nix, Home Manager or `dram`.

## Copy it alone

1. Copy one file, for example `themes/letterpress-washi.toml`, to `~/.config/halloy/themes/`.
2. Name it in `~/.config/halloy/config.toml`, above the first `[section]`, since `theme` is a root key:

   ```toml
   theme = "letterpress-washi"
   ```

3. Press Ctrl+R in Halloy, or start it.
   It worked when the window is the theme's paper with hairline rules and the unread dot is the accent.

## How it is wired here

`modules/theme.nix` links `themes/` whole to `~/.config/halloy/themes` on a host with the chat role, which cabin and lantern have.
Halloy makes that folder at its first start, so on a host where it ran before the link the folder is in the way.
`dram switch` moves it aside with its `-b` backup; if Home Manager still reports it, move it once by hand and copy any theme of your own back:

```sh
mv ~/.config/halloy/themes ~/.config/halloy/themes.old && dram switch
```

A theme saved from Halloy's own theme editor lands in the linked folder, and `.gitignore` keeps it the machine's: git tracks only the `letterpress-*.toml` files.

Halloy's `config.toml` holds the servers and the nick, so it is machine state, and Halloy writes it itself at its first start.
On each switch `dram-theme` sets its root `theme` key to `letterpress-<id>`, the active theme's file, replacing a root `theme` line or adding one above the first section, and leaves the rest of the file as it is.
It does nothing while `config.toml` or the theme's file is missing, so the theme arrives with the first switch after Halloy's first start.
A running Halloy of 2026.10 or later gets `SIGUSR1` and reloads at once; `dram-theme` asks `halloy --version` first, because an older one would quit on that signal.

`bin/check.sh` §14 runs `bin/check-themes.py`, which fails while a theme has no `themes/letterpress-<id>.toml`, and the generator's `--check`, which fails while a committed file is stale or no theme renders it any more.

## The themes

`bin/gen-halloy-themes.py` writes `themes/letterpress-<id>.toml` for each theme, in Halloy 2026.10's theme format; its `--help` lists the whole mapping.

| Page element | Halloy keys | Ink |
|---|---|---|
| the paper | `general.background`, `buffer.background`, `background_title_bar`, `buttons.primary.background` | `base` |
| the input line, menus | `buffer.background_text_input`, `buttons.secondary.background` | `mantle` |
| rules and borders | `general.border`, `horizontal_rule`, `buffer.border`, `date_rule` | `text` at 18 % over the paper, as one solid color |
| body text | `text.primary` | `text` |
| timestamps, the topic, actions, server messages | `buffer.timestamp`, `topic`, `action`, `server_messages.default` | `subtext`; actions in italic |
| the rubric | `text.tertiary`, `unread_indicator`, `url`, `border_selected`, `focus_border`, `backlog_rule`, `buttons.primary.border_active` | the accent |
| a line that names you | `buffer.highlight` | the accent at 18 % over the paper |
| the selected buffer in the sidebar | `buttons.primary.background_selected` | `surface0` |
| selected text | `buffer.selection` | `surface1` |
| nicknames | `buffer.nickname` | the terminal's blue, `color4`, lifted to 4.5:1 on the paper |
| away and offline nicknames | `buffer.nickname_offline` | `overlay`, lifted to 3:1 |
| status text | `text.success`, `error`, `warning`, `info`, `debug` | `green`, `red`, `yellow`, `blue`, `mauve`, each lifted to 4.5:1 |
| IRC colors | `[formatting]` | `color0` to `color15` of the theme's `kitty.conf`, mapped as a terminal client maps them |

A lifted ink is mixed toward the body ink in 5 % steps until it reads at that contrast on the paper.

Halloy's theme file takes one nickname color.
Its default nickname mode, `unique`, keeps that color's saturation and lightness and turns the hue for each nick, so every nick reads like the terminal's blue on the paper.
`[buffer.nickname] color = "solid"` in `config.toml` sets every nick in that one color, and a `palette` there takes a list of your own.

## Files

| File | What it does |
|---|---|
| `themes/letterpress-<id>.toml` | one theme for Halloy per Letterpress theme, generated by `bin/gen-halloy-themes.py` |

## License

MIT, Patrick Jordan, for the generated themes.
