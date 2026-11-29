# gtk-4.0

[Design](../../../docs/design/README.md) › [Themes](../../../docs/design/README.md#themes) › [GTK](../../../docs/design/themes/generators.md#gtk)

The seed of GTK 4's `settings.ini`, and the place where `dram theme` links the active theme's `gtk.css` for GTK 4 and libadwaita apps.
The stylesheet sets libadwaita's color variables and a few chrome rules: 3 px radii, hairline borders and a 4 px window radius.
[gtk-3.0](../gtk-3.0/README.md) is the same for GTK 3, and its README covers what the two share.

| | |
|---|---|
| Needs | GTK 4.24.1 and libadwaita 1.10.0, tested on cabin 2026-10; Literata; one theme's `gtk.css` |
| Copy alone | yes, after copying the seed to `settings.ini` and a theme's `gtk.css` beside it |
| License | MIT |

## What it needs

- GTK 4.24.1 and libadwaita 1.10.0 from Arch's `extra` repo, tested on cabin 2026-10.
  libadwaita reads the `:root` variables from 1.6 on, and older apps and plain GTK 4 widgets read the `@define-color` aliases in the same file.
- Literata, for `gtk-font-name` ([Typography](../../../docs/design/typography/README.md)).
- One theme's `gtk.css` from `dotfiles/.config/themes/<theme>/`, which `bin/gen-gtk-css.py` writes from the palette.
- Not needed: Nix, Home Manager or `dram`.

## Copy it alone

1. Copy `settings.ini.default` to `~/.config/gtk-4.0/settings.ini`.
   For a light theme set `gtk-application-prefer-dark-theme=0`.
2. Copy a theme's `gtk.css` to `~/.config/gtk-4.0/gtk.css`.
3. On Wayland, set the color scheme with `gsettings set org.gnome.desktop.interface color-scheme prefer-dark`, or `prefer-light` for a light theme.
4. Start a libadwaita app.
   Its header bar is part of the page with a hairline under it, its buttons and entries have 3 px corners, and its accent is the theme's.
   An app already open keeps its old colors until it restarts.

## How it is wired here

`modules/desktop.nix` links this folder whole to `~/.config/gtk-4.0` on hosts with the desktop role, so this README sits there too, where GTK ignores it.
The live `settings.ini` and the `gtk.css` link land in the checkout, and `.gitignore` keeps them out of git.
It also lists `assets` and `gtk-dark.css`, links from the time each palette had its own GTK theme, which `dram theme` removes when it finds them.

On each switch `dram theme` links `themes/current/gtk.css` as `gtk.css`, then seeds and rewrites `settings.ini` with the same five keys as in [gtk-3.0](../gtk-3.0/README.md#how-it-is-wired-here).
The chrome rules and which palette color goes to each libadwaita variable: [GTK](../../../docs/design/themes/generators.md#gtk).

## Files

| File | What it does |
|---|---|
| `settings.ini.default` | the seed: the theme, icons, cursor, font and prefer-dark |
| `dotfiles/.config/themes/<theme>/gtk.css` | each theme's libadwaita variables, their aliases and the chrome rules, written by `bin/gen-gtk-css.py` |
| `dotfiles/.local/bin/dram-theme` | links `gtk.css`, seeds `settings.ini` and rewrites its five keys |

## License

MIT, Patrick Jordan.
