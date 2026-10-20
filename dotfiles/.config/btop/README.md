# btop

[Design](../../../docs/design/README.md) › [Shell & bars](../../../docs/design/shell-and-bars/README.md) › [Terminal](../../../docs/design/shell-and-bars/terminal.md#tui-monitors)

The seed of btop's config: square hairline boxes on the terminal's own paper, braille graphs in the theme's accent.
btop rewrites its config when it exits, so the repo keeps only this seed, and `dram theme` copies it into place and links the theme's colors beside it.

| | |
|---|---|
| Needs | btop 1.4.7 from nixpkgs, tested 2026-10; a terminal with true color; one theme's `btop.theme` |
| Copy alone | yes, after copying the seed to `btop.conf` and a theme to `themes/dram.theme` |
| License | MIT |

## What it needs

- btop 1.4.7, which `programs.btop.enable` in `modules/shell.nix` installs from nixpkgs at the revision `flake.lock` pins, tested 2026-10.
  Home Manager writes no `btop.conf`, since the module sets no `settings`.
- A terminal with true color (`truecolor = true`).
  kitty's grain shows through, because `theme_background = false` leaves the background to the terminal.
- One theme's `btop.theme` from `dotfiles/.config/themes/<theme>/`, which `bin/gen-tui-themes.py` writes from the palette.
- Not needed: Nix, Home Manager or `dram`.
  Without `dram theme` the colors stay those of the theme file you copy.

## Copy it alone

1. Copy `btop.conf.default` to `~/.config/btop/btop.conf`.
2. Copy a theme's `btop.theme` to `~/.config/btop/themes/dram.theme`.
   btop 1.4 finds `color_theme` by name in its theme folders, and an absolute path outside them falls back to its Default theme with no message.
3. Run `btop`.
   The boxes are square hairlines, the graphs run from a faint tint of the accent to the full accent, and `h j k l` move the selection.

## How it is wired here

`modules/cli.nix` links only `btop.conf.default`, to `~/.config/btop/btop.conf.default`, on every host, the WSL clones included.
The live `~/.config/btop/btop.conf` is btop's: it writes each of its keys back on exit (`save_config_on_exit`), in its own order.

On each switch `dram theme` does three things:

1. It links `themes/current/btop.theme` as `~/.config/btop/themes/dram.theme`.
2. It copies the seed to `btop.conf` when that is missing.
3. It sets `color_theme = "dram"`, `rounded_corners = false` and `theme_background = false` again, adding a key btop left out, then sends btop `SIGUSR2`, which reloads the theme.

A change to any other key of the seed reaches a host after its `btop.conf` is deleted and `dram theme` seeds it again ([Machine-state files](../../../docs/design/themes/switcher.md#machine-state-files)).
Which palette color goes to each btop key: [TUI monitors](../../../docs/design/shell-and-bars/terminal.md#tui-monitors).

## Files

| File | What it does |
|---|---|
| `btop.conf.default` | the seed: `color_theme = "dram"`, `theme_background = false`, `truecolor = true`, `rounded_corners = false`, `graph_symbol = "braille"`, `vim_keys = true`, `update_ms = 1000` |
| `dotfiles/.config/themes/<theme>/btop.theme` | each theme's colors, written by `bin/gen-tui-themes.py` |
| `dotfiles/.local/bin/dram-theme` | seeds `btop.conf`, links the theme and pins the three keys |

## License

MIT, Patrick Jordan.
