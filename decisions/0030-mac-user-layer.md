# 0030: The Mac takes the hosts' terminal through Home Manager alone, after macOS 27

[Platforms › macOS](../docs/platforms/macos/README.md) · accepted 2026-11-28

lodge gets the hosts' command-line layer, kitty's settings and the themes from the flake as a standalone Home Manager configuration, `pj@lodge`, once Nix is on it after the macOS 27 upgrade, and its toolchain from a declared Homebrew list now; the cost is a second platform that every shared module must evaluate on, and rules that keep the release tools on Apple's bash 3.2.

## Context

lodge is where I edit, check and release; the hosts converge themselves ([0001](0001-approach.md)).
Until 2026-11-28 it ran zsh with powerlevel10k in iTerm2, none of the hosts' terminal, and Homebrew by hand with no list.
Docker Desktop and Microsoft's VS Code, which [0015](0015-containers-podman.md) and [0013](0013-software-rules-and-waivers.md) had swapped out, were still installed until that day.
I want cabin's look and feel on the Mac: kitty, bash with starship, the 17 themes, yazi with its flavors, and the command-line tools, in place of iTerm2 and powerlevel10k.

[0018](0018-one-flake-every-machine.md) proposed nix-darwin for the Mac.
nix-darwin activates as root, takes over `/etc/zshrc`, `/etc/bashrc` and the Nix daemon, and has broken its users on purpose twice since 2025; the Mac carries every release, and what it would add over Home Manager is set once (the host name, sudo by Touch ID).
Nix on macOS has its own failure modes: a macOS update puts Apple's `/etc/zshrc` and `/etc/bashrc` back and drops the installer's hook (NixOS/nix#3616, seen again after macOS 26.3), and the store's APFS volume can fail to mount after a major upgrade.
lodge runs macOS 26.7.2 and has the macOS 27 upgrade still to take.
The Determinate installer now installs Determinate Nix alone, whose daemon has no published source.

The Mac's scripts run on Apple's bash 3.2 and BSD tools, and that has been tested on every `bin/check.sh` because nothing else was installed.
Home Manager's `programs.bash` adds `bashInteractive` to the profile, which would put bash 5 first on PATH and end that test without a word.
No FOSS OS runs on lodge's M4 Pro: Asahi Linux has no installer and no GPU driver for the M4 as of 2026-11.

## Decision

- Now, without Nix: the Mac's Homebrew list in `packages/brew/Brewfile`, the tools of the repo's Mac jobs and the kitty cask, each line with a register row, and `bin/mac-brew.sh` to show the difference and install it.
  macOS carries a FOSS waiver for lodge alone, the register's `macos` row, re-checked 2027-11-28.
- Later: `homeConfigurations."pj@lodge"` for aarch64-darwin, Home Manager standalone, from `modules/macs/lodge.nix` and the same modules as the hosts, with `modules/mac.nix` adding what macOS needs.
  No nix-darwin.
- Nix goes on the Mac only after the macOS 27 upgrade, from the upstream installer the hosts run, pinned by sha256 in `install/nix-install.sha256`; never Determinate's installer.
- `bin/mac-switch.sh` is the only way the configuration is applied: it finds the Mac's file by its `LocalHostName`, and refuses elsewhere.
- The login shell stays `/bin/zsh` or `/bin/bash`, never a `/nix` path.
  kitty starts bash 5 through `dotfiles/.config/kitty/macos/bash`, which falls back to the login shell, and when the store is not mounted kitty's settings are unreachable too, so kitty starts the login shell with its defaults.
- Apple's bash 3.2 stays the bash on PATH: `programs.bash.package = null` on the Mac, bash 5 linked at `~/.local/libexec/dram/bash` for kitty alone, and no bash or GNU tool in the profile.
  `bin/check.sh` and `bin/release.sh` run again under `/bin/bash` when another bash starts them, and put `/bin` first on PATH when another bash is ahead of it.
- What is Linux's stays Linux's, by platform or by role: Hyprland, Waybar and the desktop role, systemd user units, GTK, `xdg.mimeApps`, `genericLinux`, `lid.sh`, `dram`, the Arch-only aliases.
  The Mac keeps its own `~/.ssh/config` and Apple's ssh-agent, and git signs with its own key, `~/.ssh/id_ed25519.pub`.
- GUI apps come from Homebrew's casks, as they come from pacman on the hosts ([0003](0003-gui-apps-from-pacman-over-nixpkgs.md)); the fonts kitty names come from nixpkgs, copied into `~/Library/Fonts/HomeManager`.

## Alternatives

| Option | Why not |
|---|---|
| nix-darwin with Home Manager | root activation and an `/etc` it owns, on the machine that carries the releases, for settings made once |
| Homebrew for the command-line tools as well | a second description of the command-line layer at Homebrew's versions, and a link script doing by hand what `modules/cli.nix` does |
| Nix before the macOS 27 upgrade | the upgrade would meet a fresh install, on the Mac that must keep releasing |
| the Determinate installer | its daemon, `determinate-nixd`, ships as binaries with no source |
| Home Manager's bash on PATH, with `bin/check.sh` started by `/bin/bash` | every script `bin/check.sh` starts with `bash`, and every other Mac script, would run bash 5 |
| the Mac's file in `modules/hosts/` | about thirty scripts read that folder as Arch hosts: `install/lib/roles.sh`, `bin/release.sh`, `bin/push-host.sh`, `bin/check.sh` §2 and §11 |

## Consequences

- Each shared module must evaluate for aarch64-darwin as well as x86_64-linux; a Linux-only piece needs a platform or role guard.
- The flake follows nixos-unstable, which does not wait for darwin builds, so a switch on the Mac may build a package the cache lacks.
- Each macOS major upgrade wants a look at the Nix volume and the shell hook; bash sources Nix's profile from `~/.bashrc`, so a reset `/etc/bashrc` does not take Nix off its PATH.
- The hosts' `allowed_signers` does not list the Mac's key yet: adding it changes every host's generation, so it waits for a change of its own.
- The pages that said the Mac has no Nix now say when it gets it; until then the Mac is as before, with a declared Homebrew.

## How it is checked

`nix flake check --all-systems --no-build`, which CI and `bin/release.sh` run, evaluates `checks.aarch64-darwin.home-lodge`.
`modules/mac.nix` fails that evaluation for a Mac with a Linux-only role or backups on, and for a bash or GNU coreutils, findutils, sed, grep, awk or diffutils in its `home.packages`.
On the Mac, `bin/check.sh` runs under `/bin/bash`, and `tests/theme-switch.sh` (§14) checks that the bash on PATH is 3.2 and switches a theme with BSD sed.
`bin/check-register.py` (§15) holds each Brewfile line to a register row and the `macos` waiver to its date.
`bin/mac-switch.sh` refuses off macOS, without Nix, on a Mac whose `LocalHostName` has no file in `modules/macs/`, outside `~/git/dotfiles`, and with a login shell under `/nix`.

## History

- 2026-11-28: accepted; the Brewfile, the waiver, `pj@lodge` and `bin/mac-switch.sh` built and evaluated; Nix not installed, the Mac on macOS 26.7.2.
