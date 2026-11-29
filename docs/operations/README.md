# Operations

[Organization](../README.md) › Operations

Operations runs the machines from day to day: `dram` on each host, the releases and pushes that carry a commit from the Mac to the hosts, the backups, and the checks that run before any of it.
I edit and release on lodge, the Mac.
The hosts apply what they receive, and the Mac does not run Home Manager or `dram` for them.

| Division | Covers |
|---|---|
| [dram CLI](dram/README.md) | `dram` on Arch: each subcommand, its shims and its completion |
| [Releases and pushes](releases/README.md) | builds, releases, channels, the previous build, pushes to the hosts, the `[dram]` repo's sync, host records |
| [Backups](backups/README.md) | cabin's nightly btrbk backups to its own disk; borgmatic host to host and the Mac's pull, paused until the NAS; the eva drive |
| [Quality](quality/README.md) | `bin/check.sh`, the tests and their tiers, the register checker, the generators' checks, CI |

```text
lodge: edit, commit -> bash bin/check.sh -> bin/release.sh -> bin/push-host.sh
host:  dram update -> dram doctor
```

## Common tasks

Each command answers `--help` with its flags, and `dram <command> --help` works for every subcommand (`bin/check.sh` §13 keeps both true).
These tables say which command to reach for and what to know before running it.

### Update and roll back a host

| To | Run, and what to know | Read |
|---|---|---|
| update a host | `dram update`: the keyring, `paccache`, `pacman -Syu` with `[dram]`, `flatpak update`, then the checkout of the channel's target, `dram switch` and `dram doctor --brief`; `sysupdate` runs the same | [dram CLI](dram/README.md#dram-update), handbook [3](../records/handbook/03-cadence.md) and [4](../records/handbook/04-update-version-rollback.md) |
| see what is pending, and change nothing | `dram update --check`; exit 7 means nothing at all is pending | [dram CLI](dram/README.md#dram-update) |
| rehearse a risky update first | `tests/upgrade-rehearsal.sh` on cabin: a replica of the host's record from the Arch Linux Archive with the real `[dram]`, then the keyring and `pacman -Syu` as `dram update` runs them, a boot and checks, under KVM; `--dry-run` shows what would move | [tests](../../tests/README.md) |
| update and clean up | `dram update --clean` also expires Home Manager generations older than 7 days and collects garbage; the `upgrade` alias runs it, in an interactive shell only | [dram CLI](dram/README.md#dram-update) |
| update and bump the flake's inputs | `dram update --full` also runs `nix flake update`, and puts `flake.lock` back when the new build fails to switch | [dram CLI](dram/README.md#dram-update) |
| update and leave the user layer | `dram update --no-switch` | [dram CLI](dram/README.md#dram-update) |
| apply the flake after editing `modules/` | `dram switch` (`dram-switch` runs the same); never bare `home-manager switch` | [dram CLI](dram/README.md#dram-switch) |
| see what a host runs | `dram version`; `--json` for scripts | [Releases and pushes](releases/README.md#the-identity-file) |
| follow releases, or each push | `dram channel stable` follows the newest `v*` tag, `dram channel main` follows `master` as pushed | [Channels](releases/README.md#channels) |
| read the release notes | `dram changelog`, `dram changelog <tag>` or `dram changelog --since <tag>` | [Version, channel and changelog](dram/README.md#version-channel-and-changelog) |
| go back to the previous build | `dram rollback` checks out the previous build and activates its generation, and prints, never runs, the `pacman -U` lines for the packages that differ; `dram builds` lists the recorded builds, and `dram rollback <n>` goes n generations back | [Releases and pushes](releases/README.md#the-previous-build) |
| go back to a system snapshot | `dram rollback --system` lists them; `dram rollback --system <n>` makes snapshot n the root at the next boot | [dram CLI](dram/README.md#dram-rollback), handbook [4](../records/handbook/04-update-version-rollback.md) |
| fix a host after an update | `dram doctor`, then `dram rollback` | handbook [11](../records/handbook/11-troubleshooting.md), [a host that fell behind](releases/README.md#a-host-that-fell-behind) |

### Release from the Mac

| To | Run, and what to know | Read |
|---|---|---|
| check the repo | `bash bin/check.sh` on the Mac, `dram check` on a host | [Quality](quality/README.md) |
| cut a release | `bin/release.sh --dry-run`, then `bin/release.sh -m "<summary>"`: a clean tree, `bin/check.sh` and the flake's evaluation gate it, then it writes the `CHANGELOG.md` section, tags, and pushes to each host with `dram.address`; `--checkpoint` marks a build every host passes through | [Releases and pushes](releases/README.md#builds-and-releases), handbook [4](../records/handbook/04-update-version-rollback.md) |
| push without a release | `bin/push-host.sh <user>@<address>` | [Pushes](releases/pushes.md) |

### Change what a host has

| To | Run, and what to know | Read |
|---|---|---|
| make a host match the repo | `dram apply --dry-run`, then `dram apply`: the packages of its roles, never `-Syu`, the units, and the hooks of `system/apply-hooks.tsv`, `system/maintenance.sh` among them | [dram CLI](dram/README.md#dram-apply) |
| see what a system script would do | `--dry-run`: each writer in `system/` and `install/bootstrap.sh` takes it without root, except the opt-in `backup-eva.sh` | [handbook](../records/handbook/README.md) |
| edit a dotfile | edit it under `dotfiles/`, where the host's link points, and commit | [dotfiles/](../../dotfiles/README.md) |
| add an app | its line in `packages/roles/<role>.txt` and its row in `packages/register.tsv`, then `dram apply` on each host with the role; `dram update` never reads the lists | [packages/roles/](../../packages/roles/README.md), handbook [7](../records/handbook/07-packages.md#adding-or-removing-an-official-package) |
| update a vendored package | `dram pkgs update <name>`, `build`, `publish` on cabin, then `bin/sync-dram-repo.sh`; the next `dram update` installs it | [Toolchain › Packaging](../toolchain/packaging/README.md), [Pushes](releases/pushes.md#the-dram-repo) |
| check the `[dram]` recipes | `dram pkgs check`: the manifest, the pins, and no name that shadows an official package | [Toolchain › Packaging](../toolchain/packaging/README.md) |

### Look and lock

| To | Run, and what to know | Read |
|---|---|---|
| change the theme | `dram theme`, or `SUPER+T`, opens the picker; `dram theme <name>` takes the name on the bar or the id, and `dram theme --list` shows both | [Switcher](../design/themes/switcher.md), handbook [6](../records/handbook/06-theme-and-look.md) |
| follow the sun | `dram-theme-auto`, which a user timer runs every 10 minutes and at login: it moves between washi and washi-day and drives the night light, and leaves a theme picked by hand alone | [Day and night](../design/themes/switcher.md#day-and-night) |
| turn the night light on now | `SUPER+ALT+N` (`nightlight.sh`); the second press hands it back to the sun | [The night light](../design/themes/switcher.md#the-night-light) |
| pick another wallpaper | `SUPER+SHIFT+W` (`wallpaper-menu.sh`); `quote-wallpaper.sh` renders the quote wallpaper again | [Wallpaper](../design/themes/wallpaper.md) |
| regenerate a theme's files after a palette change | `bin/gen-*.py`, then commit the output; `dram theme` only links files | [Generators](../design/themes/generators.md) |
| lock the screen | `SUPER+L`; hypridle locks after 30 minutes idle, suspends a laptop on battery then, and turns the screens off after 45 | `dotfiles/.config/hypr/hypridle.conf` |
| log out, suspend, reboot or shut down | `SUPER+X` or `SUPER+M` opens the power menu | [Keybinds](../design/shell-and-bars/keybinds.md) |

### Back up, keep secrets, check trust

| To | Run, and what to know | Read |
|---|---|---|
| back up or restore a file | on cabin, `sudo btrbk list backups` and a copy out of `/backup/cabin`; elsewhere the snapshots and a copy by hand until the NAS | [Backups](backups/README.md), handbook [5](../records/handbook/05-backup-restore.md) |
| make the offline copy on eva | the `backup-eva` alias, with the drive plugged in | [Backups](backups/README.md) |
| keep a secret, use the YubiKeys | sops-nix; `dram yubikey` | [Security › Identity](../security/identity/README.md), handbook [8](../records/handbook/08-secrets.md) |
| reach home from outside | `vpn`, `vpn-down` | [Security › Network](../security/network/README.md) |
| check a host's health | `dram doctor` reads and changes nothing, and each warning names its fix; `--brief` shows only the warnings, `--boot` adds the boot chain | [dram CLI](dram/README.md#dram-doctor) |
| check what is trusted | `dram doctor --supply`, `bin/repro.sh` | [Security › Software supply](../security/software-supply/README.md) |

### Machines

| To | Run, and what to know | Read |
|---|---|---|
| set up a new machine | the installer from the Arch ISO | handbook [1](../records/handbook/01-install.md) and [2](../records/handbook/02-first-login.md) |
| retire or rename a host | `system/decommission.sh --plan`, `bin/forget-host.sh --plan` | handbook [10](../records/handbook/10-teardown.md) and [9](../records/handbook/09-move-or-rename.md) |

## Rules that have cost a machine

1. **Never** run bare `home-manager switch`: it ignores the flake, and it once tore down every dotfile symlink.
   Use `dram switch`.
2. **Never** change `home.stateVersion` in `modules/core.nix` (26.05).
   Nothing checks this.
3. **Never** set ly's `dur_file` animation: it crashed the boot twice and forced a recovery from the ISO.
   `system/ly-setup.sh` refuses it and blanks `dur_file_path`.
4. **Never** run `pacman -Sy <pkg>`: that is a partial upgrade.
   Use `pacman -Syu`, and `dram apply` refuses to install after a bare `-Sy`.
5. **Do not** run `system/harden.sh` before `define LAN` in `system/nftables.conf` names your subnet.
   nftables admits ssh from the LAN only and sshd takes keys only, so a wrong subnet or a missing key locks you out.
   `dram doctor --supply` warns when either drifts.
6. **Never** vendor a package an official repository has, unless `pkgbuilds/OVERRIDES` lists it.
   `[dram]` sits above `[core]`, so a vendored package shadows the official one without a word.
   `dram pkgs check` (`bin/check.sh` §12) refuses such a name.

## Decisions

| Record | Decides |
|---|---|
| [0007](../../decisions/0007-rename-rice-to-dram.md) | the command's name, `dram` |
| [0008](../../decisions/0008-system-layer-converge.md) | `dram apply` converges the system layer |
| [0014](../../decisions/0014-backups-paused-until-nas.md) | host-to-host backups paused until the NAS |
| [0029](../../decisions/0029-cabin-four-disks.md) | cabin's nightly btrbk backups to its own SATA disk |
| [D26](../../decisions/log.md#d26) | Nix on the Mac runs in a throwaway container under Colima |
| [D47](../../decisions/log.md#d47), [D50](../../decisions/log.md#d50) | eva is never wiped; the old disks go once emptied |
