# macOS

[Platforms](../README.md) › macOS

lodge, a MacBook Pro, is where I edit this repo, run its checks, cut releases and push them to the hosts.
The Mac never applies anything to a host, and the hosts converge themselves with `dram update`.
Its own user layer, the hosts' terminal on macOS, is the flake's `pj@lodge`, which `bin/mac-switch.sh` applies once Nix is on the Mac after the macOS 27 upgrade ([decision 0030](../../../decisions/0030-mac-user-layer.md)).
As of 2026-11-28 it has no Nix and no pacman, and its Nix jobs run in a container.

| | |
|---|---|
| Code | `bin/mac-launchd.sh`, `bin/mac-brew.sh`, `packages/brew/Brewfile`, `bin/mac-switch.sh`, `modules/mac.nix`, `modules/macs/lodge.nix`; the Mac runs most of `bin/`, a few `install/` and `system/` scripts, and the VM tests in `tests/` |
| Runs on | lodge |
| Needs | macOS 26 with its bash 3.2 and BSD tools; Homebrew with the list in `packages/brew/Brewfile`: git, Python, shellcheck, shfmt and gh, QEMU and swtpm for the VM tests, Colima and the docker CLI for the Nix and amd64 containers, kitty; for the user layer, macOS 27 and Nix 2.34.8 from `install/nix-install.sha256` |
| Decided in | [decision 0030](../../../decisions/0030-mac-user-layer.md) (the user layer, the Homebrew list, the macOS waiver, the login shell), [decision 0001](../../../decisions/0001-approach.md) (the layer boundary), [decision 0015](../../../decisions/0015-containers-podman.md) (Colima on the Mac), [decision log](../../../decisions/log.md#d26) (Nix in a container) |

## What runs on the Mac

| Job | Scripts |
|---|---|
| check | `bin/check.sh`, which `bin/release.sh` runs first |
| release and push | `bin/release.sh`, `bin/push-host.sh`, `bin/sync-dram-repo.sh` ([Releases](../../operations/releases/README.md), [Pushes](../../operations/releases/pushes.md)) |
| install a machine | `install/get-iso.sh`, `bin/serve-clone.sh` ([Install](../arch/install.md)) |
| host records | `bin/harvest.sh`, `bin/diff-hosts.sh`, `bin/forget-host.sh` |
| backups | `bin/pull-backups.sh`, run daily by `bin/mac-launchd.sh` while backups run ([Backups](../../operations/backups/README.md)) |
| secrets | `system/secrets-bootstrap.sh --register` and its siblings |
| VM tests | `tests/install-vm.sh`, `tests/rollback-vm.sh`, `tests/bootstrap-vm.sh`, `tests/gaming-vm.sh` in QEMU; `tests/yubikey-container.sh` in an amd64 container |
| generators | `bin/gen-*.py`; `bin/gen-avatar.sh` in a container |
| the Mac itself | `bin/mac-brew.sh` for Homebrew; `bin/mac-switch.sh` for the user layer, after macOS 27 ([The user layer](#the-user-layer)) |

Everything the Mac runs works with macOS's bash 3.2 and BSD `stat`, `date` and `sed`, and with Apple's `openrsync`.
Homebrew brings what macOS lacks, from the list in `packages/brew/Brewfile` ([brew](../../../packages/brew/README.md)); `bin/mac-brew.sh` shows how the Mac differs from it.
Colima shares only `$HOME` with its VM, so the scripts feed a container its files on stdin instead of mounting the scratch directory.
The Mac needs mains power for a VM test: on battery with the lid closed it sleeps and freezes the VM.

## The pull job

`bin/mac-launchd.sh` installs the launchd job `dev.pj.pull-backups`, which runs `bin/pull-backups.sh` daily at 06:00 and once whenever the job loads, at every login.
launchd replays a missed calendar run only after sleep, never after a power-off, so a Mac that was off at 06:00 pulls at the next login; `pull-backups.sh` skips a host pulled less than 20 hours ago.
Host-to-host backups are paused until the NAS ([decision 0014](../../../decisions/0014-backups-paused-until-nas.md)), so the job has nothing to pull until then:

```sh
bash bin/mac-launchd.sh --status       # state, run count, last exit code; exit 1 when not loaded
bash bin/mac-launchd.sh                # install or refresh it, and pull once now
bash bin/mac-launchd.sh --uninstall    # boot it out; the copies under ~/backups/borg/ stay
```

## Renaming the Mac

Once, by hand:

```sh
sudo scutil --set ComputerName lodge
sudo scutil --set LocalHostName lodge
sudo scutil --set HostName lodge
```

## The software rules on the Mac

The Mac is held to [decision 0013](../../../decisions/0013-software-rules-and-waivers.md) like the hosts, for what this repo installs on it: each line of `packages/brew/Brewfile` has a register row, `brew:<formula>` or `cask:<cask>`.
macOS itself is closed and carries a FOSS waiver for lodge alone, the register's `macos` row, re-checked 2027-11-28.
No FOSS OS runs on the M4 Pro: Asahi Linux has no installer and no GPU driver for the M4 as of 2026-11.
Docker Desktop and Microsoft's VS Code left the Mac on 2026-11-28, and their casks are `fail` rows, as on the hosts ([decision 0015](../../../decisions/0015-containers-podman.md), [D4](../../../decisions/log.md#d4)).
What I install by hand for anything else stays outside the list, and `bin/mac-brew.sh` names it.

## The user layer

`homeConfigurations."pj@lodge"` is Home Manager standalone for aarch64-darwin, built from `modules/macs/lodge.nix` and the modules every host shares, with `modules/mac.nix` for what differs on macOS ([decision 0030](../../../decisions/0030-mac-user-layer.md)).
It is the hosts' terminal: bash with atuin, starship, fzf, zoxide and the eza aliases, yazi with the Letterpress flavors, btop, bat, fd, ripgrep, dust, tealdeer, delta, lazygit and direnv, git signed with the Mac's key, kitty's settings with the grain and the running head, Monaspace and the Nerd Font symbols, and the 17 themes with `dram-theme`.
The kitty app is the Homebrew cask.
`nix flake check` evaluates it as `checks.aarch64-darwin.home-lodge` on every release and in CI.

### Switch it on after macOS 27

Once the Mac runs macOS 27 and has been stable for a few weeks:

1. Name the Mac lodge: [Renaming the Mac](#renaming-the-mac).
   `bin/mac-switch.sh` finds `modules/macs/lodge.nix` by the `LocalHostName`, which on 2026-11-28 was still the factory name.
2. Install Nix with the installer the hosts run, checked against its pin, then open a new terminal:

   ```sh
   cd ~/git/dotfiles
   read -r sum url < install/nix-install.sha256
   curl -fsSL --proto '=https' --tlsv1.2 -o /tmp/nix-install "$url"
   echo "$sum  /tmp/nix-install" | shasum -a 256 -c -    # prints: /tmp/nix-install: OK
   sh /tmp/nix-install --daemon --yes --no-channel-add
   ```

   It makes the store's encrypted APFS volume, with its key in the system Keychain since FileVault is on, and asks for the password once.
   Never the Determinate installer: its daemon ships without source.
   `bash bin/mac-switch.sh` prints these lines, with the pin filled in, while Nix is missing.
3. Build, then switch:

   ```sh
   bash bin/mac-switch.sh --dry-run    # builds the generation, switches nothing
   bash bin/mac-switch.sh
   ```

   The first run fetches the Home Manager that `flake.lock` pins through `nix run`, moves each file it replaces aside with a `bak-<stamp>` suffix (on 2026-11-28 that was `~/.config/git/ignore` alone), copies the fonts and applies washi.
4. Make kitty the terminal: `bash bin/mac-brew.sh --apply` installs it if it is missing; keep it in the Dock in iTerm2's place, and open `.command` files with it (Finder, Get Info, Open with, kitty, Change All).
   The login shell stays `/bin/zsh`, and kitty starts bash.
5. Check it: in kitty, `echo $BASH_VERSION` prints 5.3 and `command -v bash` prints `/bin/bash`, and `bash bin/check.sh` passes.
   iTerm2, powerlevel10k and htop are then unused, and zsh keeps its own `~/.zshrc`.

### What it manages

| | Managed | Left alone |
|---|---|---|
| shell | `~/.bashrc`, `~/.bash_profile`, `~/.profile`: bash 5 in kitty with atuin, starship, fzf, zoxide and the aliases | the login shell `/bin/zsh` and `~/.zshrc`; Apple's `/bin/bash` 3.2 |
| terminal | `~/.config/kitty/`: the Mac's `kitty.conf`, the shared one as `common.conf`, the shell wrapper | the kitty app, from Homebrew; iTerm2 |
| tools | bat, btop, eza, fd, fzf, ripgrep, zoxide, dust, tealdeer, starship, atuin, yazi, delta, lazygit, direnv, git, mkcert and home-manager, in `~/.nix-profile` | Homebrew and what it holds |
| settings | `~/.config/` for starship, yazi, btop's template, atuin, direnv, ripgrep, git (`config`, `ignore`, `allowed_signers`), nix and the themes; lazygit's in `~/Library/Application Support/lazygit/` | `~/.gitconfig`, which git reads after `~/.config/git/config`, so it wins where both set a key |
| fonts | Monaspace and Symbols Nerd Font, copied to `~/Library/Fonts/HomeManager` | every other font |
| ssh | nothing | `~/.ssh/config`, the keys and Apple's ssh-agent |
| macOS | nothing: no defaults, no launchd job, no app | the system and its settings |

From the first switch git signs each commit with the Mac's own key, `~/.ssh/id_ed25519.pub`, which the Mac's `~/.config/git/allowed_signers` lists; the hosts' file does not list it yet.
`dram` is the hosts' command and never comes to the Mac.

### Bash 3.2 stays tested

`programs.bash.package = null` keeps Home Manager's bash out of `~/.nix-profile`, and `modules/mac.nix` links bash 5 at `~/.local/libexec/dram/bash`, on no PATH, for kitty alone.
`#!/usr/bin/env bash` therefore still finds `/bin/bash` 3.2, and `modules/mac.nix` fails the evaluation when a bash or a GNU coreutils, findutils, sed, grep, awk or diffutils enters the profile.
`bin/check.sh` and `bin/release.sh` run again under `/bin/bash` when another bash starts them, and put `/bin` first on PATH when another bash is ahead of it, so each script they start with `bash` is Apple's.
`tests/theme-switch.sh` fails on the Mac when the bash on PATH is not 3.2.
The release tools never need the Mac's Nix: `bin/release.sh` evaluates the flake with a local Nix where there is one, else in the container.

### The login shell

The login shell is `/bin/zsh` or `/bin/bash`, never a `/nix` path: a store that fails to mount after a macOS update would leave the Mac with no shell, and `bin/mac-switch.sh` refuses to switch while the login shell is one.
kitty's settings reach it through Home Manager's links into `/nix/store`, so with the store unmounted kitty starts with its defaults and runs the login shell.
With the store mounted, `dotfiles/.config/kitty/macos/bash` runs bash 5, or the login shell when bash 5's link does not run.
A macOS update can put Apple's `/etc/zshrc` and `/etc/bashrc` back without the Nix installer's hook (NixOS/nix#3616); `~/.bashrc` sources Nix's profile itself, and `bin/mac-switch.sh` finds Nix in `/nix/var/nix/profiles/default/bin` from zsh too.

### Undo it

1. To go back to iTerm2 and zsh, open iTerm2: the login shell never changed.
2. `home-manager uninstall` removes the links, the profile and the generations.
   Rename each `bak-<stamp>` copy back, and remove `~/Library/Fonts/HomeManager`.
3. Remove Nix by the Nix manual's steps for a multi-user install on macOS: its launchd jobs, its lines in `/etc`, the build users and the store's volume.

## Rebuild the Mac

A new or wiped Mac becomes lodge in this order; each step can run twice.

1. Name it lodge with the three `scutil` lines of [Renaming the Mac](#renaming-the-mac).
2. Install Homebrew from brew.sh, whose installer also brings Apple's Command Line Tools, then turn its analytics off for good with `brew analytics off`.
3. Clone the repo from a host, whose clone is complete: `git clone pj@cabin:git/dotfiles ~/git/dotfiles`.
   The way into the hosts needs the Mac's key first, step 6.
4. Install the list: `bash bin/mac-brew.sh --apply`, then `bash bin/mac-brew.sh`, which exits 0 once nothing is missing.
5. Make the two Colima profiles the scripts use, then stop the second:

   ```sh
   colima start --cpu 2 --memory 4 --disk 60 --arch aarch64 --vm-type vz --mount-type virtiofs
   colima start t1 --cpu 4 --memory 8 --disk 60 --arch aarch64 --vm-type vz --vz-rosetta --mount-type virtiofs
   colima stop t1
   ```

   `default` runs the `nixos/nix` containers natively, and `t1` runs the amd64 containers of the T1 tests through Rosetta.
   `~/.docker/config.json` keeps `"credsStore": "osxkeychain"`, which `docker-credential-helper` answers.
6. Make the Mac's key, `ssh-keygen -t ed25519`, and append `~/.ssh/id_ed25519.pub` to `~/.ssh/authorized_keys` on each host at the host's own keyboard.
7. Load the pull job: `bash bin/mac-launchd.sh` ([The pull job](#the-pull-job)).
8. Run `bash bin/check.sh`; it passes on a rebuilt Mac as it does on the old one.
9. On macOS 27, switch the user layer on: [Switch it on after macOS 27](#switch-it-on-after-macos-27).

## The YubiKeys on the Mac

Paused since 2026-10-11: the Mac keeps its own software key in each host's `~/.ssh/authorized_keys` and doesn't use the YubiKeys.
Apple's `/usr/bin/ssh` (OpenSSH 10.5) knows the security-key types but has no `SecurityKeyProvider`, so it can't use them anyway.
When the pause ends, the route is Homebrew's OpenSSH, built with libfido2:

```sh
brew install openssh ykman age age-plugin-yubikey sops
hash -r; ssh -V                                     # prints: OpenSSH_10.6p1 from /opt/homebrew/bin
cd ~/.ssh && ssh-keygen -K -N ''                    # per key: PIN and touch, then id_ed25519_sk_rk_dram-<label>
```

Then, in the Mac's own `~/.ssh/config`, by host name, so the launchd job that connects by address keeps the software key:

```
Host cabin lantern campfire
    IdentityFile ~/.ssh/id_ed25519_sk_rk_dram-primary
    IdentityFile ~/.ssh/id_ed25519_sk_rk_dram-spare
    IdentitiesOnly yes
    AddKeysToAgent no              # Apple's agent accepts sk keys and then can't sign
```

Never a `~/.ssh/id_ed25519_sk` on the Mac: it would become a default identity of every ssh, the batch jobs included.
macOS needs no pcscd, and GUI apps don't see `/opt/homebrew/bin`.
Why two YubiKeys and what they open: [YubiKeys](../../security/identity/yubikeys.md).

## Retiring the Mac

The Mac holds the repo and the release tools, the way into the hosts, the `[dram]` carrier and the copies I keep.
[Handbook chapter 10](../../records/handbook/10-teardown.md), "Retire only the Mac", moves each to another machine first.

## Status

As of 2026-11-28: lodge's Homebrew is declared in `packages/brew/Brewfile`, its user layer `pj@lodge` evaluates and waits for Nix after the macOS 27 upgrade, the rest of it is managed by hand, and its YubiKey setup is paused.
