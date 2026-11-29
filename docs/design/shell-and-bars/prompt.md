# Prompt

[Design](../README.md) › [Shell & bars](../README.md#shell-and-bars) › Prompt

The prompt is what the shell prints before each command, and on the Arch hosts starship draws it from one file, `dotfiles/.config/starship.toml`.
It is set in words and named ANSI colors, with no hostname, no OS logo and no icon glyph.
It names colors rather than hex values, so each terminal [theme](../../glossary.md) recolors it.

| | |
|---|---|
| Code | `dotfiles/.config/starship.toml`, `modules/shell.nix`, `modules/cli.nix` |
| Runs on | bash on each Arch host |
| Needs | starship 1.26.0 from nixpkgs, tested 2026-10; a terminal's 16 colors and a font with `❯` |
| Decided in | ble.sh removed on 2026-10-10 under [the software rules](../../../decisions/0013-software-rules-and-waivers.md); PowerShell on Windows drew the same prompt until the look left Windows on 2026-11-28 ([D229](../../../decisions/log.md#d229)) |

## How it works

`programs.starship` in `modules/shell.nix` installs starship and adds its hook to `~/.bashrc`.
`modules/cli.nix` links `~/.config/starship.toml` to the file in the repo on each host, so an edit shows at the next prompt.
The prompt has two lines: the words on line 1, and `❯` alone on line 2, so a typed command starts in the same column whatever line 1 holds.
`add_newline = false` drops the blank line starship puts above a prompt.
`command_timeout = 500` cuts off a command that takes longer than 500 ms, so a slow module cannot hold up the prompt.
The format names each module it draws, so no other module runs, and ten modules, the OS logo among them, are switched off by name as well.

Each style names an ANSI color (`bold green`, `italic blue`, `dimmed white`), and the file holds no hex color, so the terminal's 16 colors decide the inks.
In kitty those come from the active theme, and `dram theme` reloads kitty, so the prompt changes with the theme.
kitty sets the italic segments in Monaspace Radon.

## Reading the prompt

Line 1 holds only the segments that have something to show, in this order:

```text
pj .../dotfiles on master [⇡2!1] via node v24.21.0 sh 2 exit 127
❯
```

| Segment | Module | When it shows | Style |
|---|---|---|---|
| `pj` | `username` | on each prompt (`show_always`), in bold red for root | bold green |
| `.../dotfiles` | `directory` | the last four parts of the path, cut at the repository's root inside a git repository, with `.../` where it was cut; ` ro` follows a read-only directory | italic blue, `ro` in yellow |
| `on master` | `git_branch` | inside a repository, with `:<remote branch>` when the tracked branch has another name | italic yellow |
| `[⇡2!1]` | `git_status` | counts: `⇡` ahead, `⇣` behind, `=` conflicted, `+` staged, `!` modified, `>` renamed, `x` deleted, `?` untracked, `*` stashed | yellow |
| `(REBASING 2/5)` | `git_state` | during a rebase, merge, revert, cherry-pick or bisect, with the progress where git has it | bold red |
| `via node v24.21.0` | `nodejs` | in a directory with `package.json`, `node_modules`, or JavaScript or TypeScript files | green |
| `via py v3.14.8` | `python` | in a directory with Python files, with the virtual environment's name | yellow |
| `via nix impure` | `nix_shell` | inside a Nix shell, `pure` or `impure`, with its name | cyan |
| `sh 2` | `shlvl` | in a shell inside a shell, from a `SHLVL` of 2 | yellow |
| `&1` | `jobs` | while jobs run in the background, with their count | blue |
| `exit 127` | `status` | after a command that failed, with its exit code: 127 for a command not found, 130 for Ctrl-C | bold red |

`[⇡2!1]` reads as two commits to push and one modified file.
The `❯` on line 2 is bold green after a command that succeeded and bold red after one that failed.
There is no hostname: a host reached over SSH draws its own prompt.

`right_format` puts three more segments at the right end of line 1:

- `took 3s` after a command that ran 2 s or more;
- `bat 20%` in bold red at 30 % battery or less, and `bat+` while charging;
- the time the prompt was drawn, `14:05`, in dimmed white.

bash draws a right prompt only through ble.sh, which left the hosts on 2026-10-10 under the Community rule of [the software rules](../../glossary.md).
The setting stays for the shells that draw it, zsh and fish among them.

## No icon glyphs

`starship.toml` holds no private-use codepoint, so the prompt needs no Nerd Font.
Where other prompts put an icon, it puts a word: `on`, `via node`, `exit`, `ro`, `bat`.
Its only characters outside ASCII are `❯`, `⇡` and `⇣`, and the em dashes in its comments.
Monaspace 1.400 has `❯` and lacks `⇡` and `⇣`, so kitty takes those two from a fallback font.
The check runs on Arch, whose grep has `-P`:

```sh
grep -cP '[\x{E000}-\x{F8FF}\x{F0000}-\x{FFFFF}]' dotfiles/.config/starship.toml   # prints 0
```

No section of `bin/check.sh` runs it; the bar's own glyph check is `bin/check-waybar.py`.

## Use it

```sh
starship explain     # each segment on screen: what it is and how long it took
starship timings     # how long each module took
```

An edit to `dotfiles/.config/starship.toml` shows at the next prompt, since the file is linked.

## Copy it alone

1. Install starship; 1.26.0 is the version tested, in 2026-10.
2. Copy `starship.toml` to `~/.config/starship.toml`, or point `STARSHIP_CONFIG` at it wherever it is.
3. Add the hook to the shell: `eval "$(starship init bash)"` at the end of `~/.bashrc`, or `Invoke-Expression (& starship init powershell)` in a PowerShell profile.
4. Set the terminal's 16 colors to the palette you want: the file names ANSI colors, and the terminal decides what they look like.
5. Open a new shell and run `false`.
   It worked when line 1 shows your user name, the directory and `exit 1` in red, and the arrow on line 2 turns red.
   Through starship's zsh or fish hook, the duration, a low battery and the clock show at the right as well.

## When it breaks

| Symptom | Check | Fix |
|---|---|---|
| a segment is missing in a large repository | starship warns that a command timed out, and `starship timings` names the module | raise `command_timeout` in `starship.toml` |

## Limits

- bash draws no right-hand side, so the duration, the battery and the clock do not show ([Reading the prompt](#reading-the-prompt)).
- Nothing runs the glyph check ([No icon glyphs](#no-icon-glyphs)).
