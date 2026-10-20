# VSCodium

[Toolchain](../../../docs/toolchain/README.md) › [Development](../../../docs/toolchain/development/README.md) › [The editor](../../../docs/toolchain/development/README.md#the-editor)

The seed of VSCodium's `settings.json`: the theme's Letterpress color theme, Monaspace Xenon in the editor and the terminal, and extensions that never update on their own.
`User/settings.json.default` is the tracked seed, and the live `settings.json` beside it is machine state that `dram theme` edits on each switch.
The Windows PCs start from the same seed.

| | |
|---|---|
| Needs | VSCodium 1.135, tested 2026-10; Monaspace Xenon, Symbols Nerd Font Mono and Noto Color Emoji; the Letterpress themes extension for the color theme |
| Copy alone | yes, after copying the seed to `settings.json`; without the extension, change or delete the `workbench.colorTheme` line |
| License | MIT |

## What it needs

- VSCodium 1.135.06055 from the `[dram]` repo's `vscodium-bin`, which repackages the release tarball (`pkgbuilds/vscodium-bin/`), tested 2026-10.
  `packages/roles/dev.txt` installs it.
- Monaspace Xenon for the editor and the terminal, with Symbols Nerd Font Mono for icon glyphs and Noto Color Emoji ([Typography](../../../docs/design/typography/README.md)).
  The workbench's own font follows the desktop's, Literata, as each Electron window does.
- The [letterpress-themes](../../.vscode/extensions/letterpress-themes/README.md) extension, which holds the 17 color themes the `workbench.colorTheme` line names.
- Not needed: Nix, Home Manager or `dram`.
  Without `dram theme` the color theme stays the seed's, `Letterpress — Boulevardier`, which is washi's.

## Copy it alone

1. Copy `User/settings.json.default` to `~/.config/VSCodium/User/settings.json`.
2. Install the letterpress-themes extension, or change the `workbench.colorTheme` line to a theme you have.
3. Start `codium`.
   The editor and the integrated terminal set Monaspace Xenon with its texture healing and ligature sets, and emoji in the terminal draw in color.

## How it is wired here

`modules/desktop.nix` links two files on hosts with the desktop role: `User/settings.json` and `User/settings.json.default`, each to the same path under `~/.config/VSCodium/`.
The rest of `~/.config/VSCodium`, where the editor keeps its state, stays in `$HOME`, and so does this README.
The live `settings.json` sits in the checkout, and `.gitignore` keeps it out of git.

`modules/theme.nix` copies the seed to the live file at its repo path when Home Manager activates and the live file is missing.
`dram theme` cannot seed it, because the link in `$HOME` exists before its target, and `cp` does not write through a link to a missing file.
On each switch `dram theme` rewrites `workbench.colorTheme` to the theme's `VSCODIUM_THEME`, sets `editor.fontFamily`, `terminal.integrated.fontFamily` and `editor.fontLigatures` back to the seed's values, and runs `codium-themes-install`, which registers the extension.
An open window reloads `settings.json` by itself.
A change to another key of the seed reaches a host after its `settings.json` is deleted and Home Manager activates again ([Machine-state files](../../../docs/design/themes/switcher.md#machine-state-files)).

On Windows, `windows/roles/desktop.nix` stages the seed as `vscodium\settings.json.default`.
`install/windows/dram-windows/look.ps1` copies it to `%APPDATA%\VSCodium\User\settings.json` when that is missing, then sets the keys in `install/windows/letterpress/vscodium-settings.json`, which `bin/gen-windows-look.py` writes.
The seed is a render input, so an edit to it makes both Windows builds stale until `bin/render-windows.sh` renders them again.

## The seed

| Key | Value | What it does |
|---|---|---|
| `workbench.colorTheme` | `"Letterpress — Boulevardier"` | washi's color theme, replaced on each switch |
| `editor.fontFamily`, `terminal.integrated.fontFamily` | Monaspace Xenon, Symbols Nerd Font Mono, Noto Color Emoji | the house mono, the icon glyphs and color emoji |
| `editor.fontSize`, `terminal.integrated.fontSize` | `13`, `12` | the text size in the editor and the terminal |
| `editor.fontLigatures` | `'calt', 'liga', 'ss01', 'ss02', 'ss03'` | the texture healing and ligature sets kitty turns on |
| `terminal.integrated.gpuAcceleration` | `"off"` | the DOM renderer, which draws emoji in color where the WebGL one draws boxes |
| `files.autoSave` | `"afterDelay"` | saves a file shortly after the last keystroke |
| `extensions.autoUpdate`, `extensions.autoCheckUpdates` | `false` | the editor neither updates nor looks for updates of extensions by itself; `codium-themes-install --marketplace` installs the marketplace themes at pinned versions |
| `extensions.verifySignature` | `true` | checks each extension's signature when it installs |

## Files

| File | What it does |
|---|---|
| `User/settings.json.default` | the seed, copied to the live `settings.json` |
| `modules/theme.nix` | seeds the live file when Home Manager activates |
| `dotfiles/.local/bin/dram-theme` | rewrites the color theme and the three font keys |
| `dotfiles/.local/bin/codium-themes-install` | registers the Letterpress extension, and with `--marketplace` installs the pinned marketplace themes |

## License

MIT, Patrick Jordan.
