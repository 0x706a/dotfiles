# brew

[Platforms](../../docs/platforms/README.md) › [macOS](../../docs/platforms/macos/README.md) › Homebrew list

The Mac's Homebrew list: the formulae and casks lodge needs with or without Nix, one per line of a `Brewfile`.
It holds the tools of the repo's Mac jobs and kitty, the terminal app; what I installed for anything else stays out of it.

| | |
|---|---|
| Needs | macOS 26 on Apple silicon, Homebrew 7.0 with its built-in `brew bundle`, tested 2026-11 |
| Copy alone | yes: `brew bundle install --file Brewfile` installs it on any Mac |
| License | MIT |

## What it needs

- Homebrew 7.0 or later, tested with 7.0.17 on macOS 26.7 in 2026-11.
  `brew bundle` is part of Homebrew since 4.5.
- Nothing from the taps: each name comes from homebrew/core or homebrew/cask.
- A row in `packages/register.tsv` for every line, as `brew:<formula>` or `cask:<cask>`, which `bin/check.sh` §15 enforces ([decision 0013](../../decisions/0013-software-rules-and-waivers.md)).
- Not needed: Nix, Home Manager or `dram`.

## Copy it alone

1. Copy `Brewfile` and replace its lines with what you want, one `brew "<formula>"` or `cask "<cask>"` per line.
2. Run `brew bundle check --file Brewfile` to read what is missing, then `brew bundle install --no-upgrade --file Brewfile`.
3. `brew bundle list --file Brewfile --all` prints the names it read.

## How it is wired here

`bin/mac-brew.sh` compares the list with what Homebrew holds on the Mac and names both sides of the difference; `bin/mac-brew.sh --apply` installs what is missing.
It removes nothing: a name installed by hand stays until I add it to the list with its register row, or uninstall it.
`bin/check-register.py` reads each line as `brew:<name>` or `cask:<name>` and fails a line of any other shape, such as a `tap`, or an entry with options.
It also counts the two names the list stands on, `macos` and `homebrew`, so the macOS waiver has a row whose date the check enforces.
A row whose note starts `= <name> (Arch)` keeps that Arch row's verdict and date.
The command-line tools, kitty's settings and the fonts are not here: they come from Home Manager once Nix is on the Mac ([macOS](../../docs/platforms/macos/README.md#the-user-layer)).

## Files

| File | What it holds |
|---|---|
| `Brewfile` | git, Python 3.14, shellcheck, shfmt and gh for the checks and releases; QEMU and swtpm for the VM tests; Colima, the docker CLI and its osxkeychain helper for the containers; the kitty cask |

## License

MIT, Patrick Jordan.
