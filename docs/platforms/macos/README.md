# macOS

[Platforms](../README.md) › macOS

lodge, a MacBook Pro, is where I edit this repo, run its checks, cut releases and push them to the hosts.
The Mac never applies anything: it has no Nix of its own and no pacman, and the hosts converge themselves with `dram update`.
No flake output describes the Mac; one may later, through nix-darwin ([decision 0018](../../../decisions/0018-one-flake-every-machine.md), proposed).

| | |
|---|---|
| Code | `bin/mac-launchd.sh`, `bin/mac-brew.sh`, `packages/brew/Brewfile`; the Mac runs most of `bin/`, a few `install/` and `system/` scripts, and the VM tests in `tests/` |
| Runs on | lodge |
| Needs | macOS 26 with its bash 3.2 and BSD tools; Homebrew with the list in `packages/brew/Brewfile`: git, Python, shellcheck, shfmt and gh, QEMU and swtpm for the VM tests, Colima and the docker CLI for the Nix and amd64 containers, kitty |
| Decided in | [decision 0001](../../../decisions/0001-approach.md) (the layer boundary), [decision 0015](../../../decisions/0015-containers-podman.md) (Colima on the Mac), [decision log](../../../decisions/log.md#d26) (Nix in a container), the register's `macos` waiver ([decision 0013](../../../decisions/0013-software-rules-and-waivers.md)) |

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

As of 2026-11-28: lodge's Homebrew is declared in `packages/brew/Brewfile`, the rest of it is managed by hand, and its YubiKey setup is paused.
