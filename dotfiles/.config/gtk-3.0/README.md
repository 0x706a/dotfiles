# gtk-3.0

[Design](../../../docs/design/README.md) › [Themes](../../../docs/design/README.md#themes) › [GTK](../../../docs/design/themes/generators.md#gtk)

The seed of GTK 3's `settings.ini`: adw-gtk3, Adwaita icons and cursor, and Literata as the UI font.
The colors come from the theme: `dram theme` links the active theme's `gtk3.css` here as `gtk.css`, the user stylesheet GTK 3 reads at start.
[gtk-4.0](../gtk-4.0/README.md) is the same for GTK 4 and libadwaita.

| | |
|---|---|
| Needs | GTK 3.24.52 and adw-gtk-theme 6.5, tested 2026-10; Literata; one theme's `gtk3.css` |
| Copy alone | yes, after copying the seed to `settings.ini` and a theme's `gtk3.css` to `gtk.css` |
| License | MIT |

## What it needs

- GTK 3.24.52 from Arch's `extra` repo, tested on cabin 2026-10.
- adw-gtk3, the GTK 3 port of libadwaita's stylesheet, from Arch's `adw-gtk-theme` package 6.5, listed in `packages/roles/desktop.txt`.
  It is the one GTK theme for the 17 themes: `adw-gtk3-dark` for a dark theme and `adw-gtk3` for a light one.
- Literata, for `gtk-font-name` ([Typography](../../../docs/design/typography/README.md)).
- One theme's `gtk3.css` from `dotfiles/.config/themes/<theme>/`, which `bin/gen-gtk-css.py` writes from the palette: the 46 `@define-color` names adw-gtk3 reads, and no selector rules.
- Not needed: Nix, Home Manager or `dram`.

## Copy it alone

1. Install adw-gtk3 and Literata.
2. Copy `settings.ini.default` to `~/.config/gtk-3.0/settings.ini`.
   For a light theme set `gtk-theme-name=adw-gtk3` and `gtk-application-prefer-dark-theme=0`.
3. Copy a theme's `gtk3.css` to `~/.config/gtk-3.0/gtk.css`.
4. On Wayland, GTK reads the theme and the font from `gsettings` through the settings portal, not from `settings.ini`, so set them there too:

   ```sh
   gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark
   gsettings set org.gnome.desktop.interface color-scheme prefer-dark
   ```

5. Start a GTK 3 app, such as Thunar.
   Its window, sidebar and selection take the theme's paper, ink and accent.
   GTK reads the stylesheet at start, so an app already open keeps its old colors until it restarts.

## How it is wired here

`modules/desktop.nix` links this folder whole to `~/.config/gtk-3.0` on hosts with the desktop role, so this README sits there too, where GTK ignores it.
What GTK and the apps write into the folder therefore lands in the checkout, and `.gitignore` keeps it out of git: the live `settings.ini`, the `gtk.css` link and the file manager's `bookmarks`.

On each switch `dram theme` links `themes/current/gtk3.css` as `gtk.css`, copies `settings.ini.default` to `settings.ini` when that is missing, and rewrites five of its keys: `gtk-theme-name`, `gtk-application-prefer-dark-theme` from the theme's `COLOR_SCHEME`, `gtk-icon-theme-name` and `gtk-cursor-theme-name` as Adwaita, and `gtk-font-name=Literata 11`.
It also sets `gtk-theme` and `color-scheme` with `gsettings`.
A change to another key of the seed reaches a host after its `settings.ini` is deleted and `dram theme` seeds it again ([Machine-state files](../../../docs/design/themes/switcher.md#machine-state-files)).
Which palette color goes to each GTK color: [GTK](../../../docs/design/themes/generators.md#gtk).

## Files

| File | What it does |
|---|---|
| `settings.ini.default` | the seed: the theme, icons, cursor and font, icon-only toolbars, slight hinting with RGB subpixels, and prefer-dark |
| `dotfiles/.config/themes/<theme>/gtk3.css` | each theme's colors as `@define-color` names, written by `bin/gen-gtk-css.py` |
| `dotfiles/.local/bin/dram-theme` | links `gtk.css`, seeds `settings.ini` and rewrites its five keys |

## License

MIT, Patrick Jordan.
