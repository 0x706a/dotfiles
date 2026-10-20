# cava

[Design](../../../docs/design/README.md) › [Shell & bars](../../../docs/design/shell-and-bars/README.md) › [Terminal](../../../docs/design/shell-and-bars/terminal.md#tui-monitors)

The seed of cava's config: thin bars across the terminal, from a faint tint of the theme's accent to the full accent.
cava has no include, so `dram theme` copies the seed into place and replaces its `[color]` block with the active theme's on each switch.

| | |
|---|---|
| Needs | cava 1.0.0, tested 2026-10; a PulseAudio server, or PipeWire with its PulseAudio service; one theme's `cava.theme` |
| Copy alone | yes, after copying the seed to `config` |
| License | MIT |

## What it needs

- cava 1.0.0 from Arch's `extra` repo, tested 2026-10, listed in `packages/roles/desktop.txt`.
- A PulseAudio server, which cava reads with `method = pulse` and `source = auto`, the default output's monitor.
  On the Arch hosts PipeWire's PulseAudio service is that server.
- A terminal, for the `ncurses` output.
  The seed sets `background = default`, so the terminal's own background shows through.
- For another theme, that theme's `cava.theme` from `dotfiles/.config/themes/<theme>/`, which `bin/gen-tui-themes.py` writes from the palette.
- Not needed: Nix, Home Manager or `dram`.
  Without `dram theme` the colors stay the seed's, which are washi's.

## Copy it alone

1. Copy `config.default` to `~/.config/cava/config`.
2. For another theme's colors, replace the lines under `[color]` with the lines of that theme's `cava.theme`, leaving out its comment line.
3. Play some audio and run `cava`.
   With nothing playing it shows a baseline row in the faint stop, and with music the bars climb into the accent.

## How it is wired here

`modules/desktop.nix` links this folder whole to `~/.config/cava` on hosts with the desktop role, so this README sits in `~/.config/cava` too, where cava ignores it.
The live `config` is therefore written into the checkout beside the seed, and `.gitignore` keeps it out of git.

On each switch `dram theme` copies `config.default` to `config` when that is missing, replaces the `[color]` block with the theme's `cava.theme`, sets `bar_width = 1` again and sends cava `SIGUSR2`, which reloads the colors.
A change to any other key of the seed reaches a host after its `config` is deleted and `dram theme` seeds it again ([Machine-state files](../../../docs/design/themes/switcher.md#machine-state-files)).

## The seed

| Section | Keys | What they do |
|---|---|---|
| `[general]` | `framerate = 60`, `bars = 0`, `bar_width = 1`, `bar_spacing = 1` | thin bars, as many as fit the terminal, at 60 frames a second |
| `[input]` | `method = pulse`, `source = auto` | the default output's monitor |
| `[output]` | `method = ncurses`, `channels = stereo` | the terminal, both channels |
| `[color]` | `gradient_count = 3`, three `gradient_color_*`, `foreground`, `background = default` | washi's faint, mid and full accent, replaced on each switch |
| `[smoothing]` | `noise_reduction = 0.77` | how much cava smooths the bars |

## Files

| File | What it does |
|---|---|
| `config.default` | the seed, which `dram theme` copies to the live `config` |
| `dotfiles/.config/themes/<theme>/cava.theme` | each theme's `[color]` block, written by `bin/gen-tui-themes.py` |
| `dotfiles/.local/bin/dram-theme` | seeds `config`, splices the colors and pins `bar_width` |

## License

MIT, Patrick Jordan.
