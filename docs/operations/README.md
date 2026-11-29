# Operations

[Docs](../README.md) › Operations

How the machines are run from day to day, and the page to open when one needs something done.
[Common tasks](#common-tasks) is the quick card: one line per job, with the command and the page behind it.
For a host that is broken or half updated, start at [handbook chapter 11](../records/handbook/11-troubleshooting.md), whose symptom index comes first.

I edit and release on lodge, the Mac.
The hosts apply what they receive, with the `dram` command ([glossary](../glossary.md)), and the Mac runs neither Home Manager nor `dram` for them.

| Topic | Covers |
|---|---|
| [dram CLI](dram/README.md) | the `dram` command on Arch: each subcommand, its shims and its completion |
| [Releases and pushes](releases/README.md) | builds, releases, channels, the previous build, pushes to the hosts, the `[dram]` repo's sync, a host that missed releases |
| [Backups](backups/README.md) | cabin's nightly btrbk backups to its own disk; borgmatic host to host and the Mac's pull, paused until the NAS; the eva drive |
| [Quality](quality/README.md) | `bin/check.sh`, the tests and their tiers, the upgrade rehearsal, the register checker, CI and the daily canary |

```text
lodge: edit, commit -> bash bin/check.sh -> bin/release.sh -> bin/push-host.sh
host:  dram update -> dram doctor
```

## Common tasks

Each command answers `--help`, and `dram <command> --help` works for every subcommand; `bin/check.sh` §13 keeps both true.
Run the `dram` lines at a terminal on the host's own screen (`SUPER+Q`) when they use sudo.

### Keep a host up to date

| To | Run | Read |
|---|---|---|
| see what is pending, changing nothing | `dram update --check`: exit 7 when nothing is, `blocked:` when pacman would refuse | [chapter 4 §4](../records/handbook/04-update-version-rollback.md#4-check-what-is-pending) |
| update a host | `dram update` (`sysupdate` runs the same) | [chapter 4 §5](../records/handbook/04-update-version-rollback.md#5-update-a-host), [dram CLI](dram/README.md#dram-update) |
| check its health | `dram doctor`; `--brief` for the warnings alone, `--boot` adds the boot chain, `--supply` the provenance | [dram CLI](dram/README.md#dram-doctor) |
| rehearse a risky update | `tests/upgrade-rehearsal.sh --dry-run`, then without the flag, on cabin | [chapter 4 §4](../records/handbook/04-update-version-rollback.md#rehearse-a-risky-one-first) |
| see what a host runs | `dram version`; `--json` for scripts | [Releases](releases/README.md#the-identity-file) |
| read the release notes | `dram changelog`, `dram changelog <tag>`, `dram changelog --since <tag>` | [dram CLI](dram/README.md#version-channel-and-changelog) |
| update and clean up | `dram update --clean`; the `upgrade` alias runs it, in an interactive shell only | [chapter 3](../records/handbook/03-cadence.md) |
| update and bump the flake's inputs | `dram update --full` | [dram CLI](dram/README.md#dram-update) |
| update and leave the user layer | `dram update --no-switch` | [dram CLI](dram/README.md#dram-update) |
| bring back a host that missed releases | on the Mac `bash bin/sync-dram-repo.sh`, `bin/push-host.sh <user>@<address>`; on the host `dram update`, `dram apply` | [Releases](releases/README.md#a-host-that-missed-releases) |
| bring back a host months behind | the detached upgrade, step by step | [Releases](releases/README.md#a-host-that-fell-behind) |

### Fix or go back

| To | Run | Read |
|---|---|---|
| find what is wrong | `dram doctor`, then the symptom index | [chapter 11](../records/handbook/11-troubleshooting.md) |
| get an update past pacman's refusal | `dram update --check`, then rebuild the `[dram]` package it names | [chapter 11](../records/handbook/11-troubleshooting.md#pacman-refuses-the-upgrade) |
| finish an update that stopped | `cat ~/.local/state/dram/last-update-failed`, the fix for its step, `dram update` | [chapter 11](../records/handbook/11-troubleshooting.md#a-dram-update-that-stopped) |
| go back to the previous build | `dram rollback`; it prints, never runs, the `pacman -U` lines; `dram builds` lists the records | [chapter 4 §6](../records/handbook/04-update-version-rollback.md#6-the-previous-build), [Releases](releases/README.md#the-previous-build) |
| go back N Home Manager generations | `dram rollback <n>`; the checkout stays | [dram CLI](dram/README.md#dram-rollback) |
| go back to a system snapshot | `dram rollback --system` lists them; `dram rollback --system <n>`, then reboot | [chapter 4 §10](../records/handbook/04-update-version-rollback.md#10-the-system-snapshots-and-rollback) |
| merge `.pacnew` files | `dram pacnew` | [dram CLI](dram/README.md#dram-pacnew) |

### Release from the Mac

| To | Run | Read |
|---|---|---|
| check the repo | `bash bin/check.sh` on the Mac, `dram check` on a host | [Quality](quality/README.md) |
| cut a release | `bin/release.sh --dry-run`, then `bin/release.sh -m "<summary>"`; `--checkpoint` for a build every host passes through | [chapter 4 §8](../records/handbook/04-update-version-rollback.md#8-cut-a-release-on-the-mac), [Releases](releases/README.md#builds-and-releases) |
| push without a release | `bin/push-host.sh <user>@<address>` | [Pushes](releases/pushes.md) |
| carry the `[dram]` repo to the hosts | `bash bin/sync-dram-repo.sh`, after each `dram pkgs publish` on cabin | [Pushes](releases/pushes.md#the-dram-repo) |
| follow releases, or each push | `dram channel stable` or `dram channel main` on the host | [Releases](releases/README.md#channels) |
| test an install or a rollback in a VM | `tests/install-vm.sh`, `tests/rollback-vm.sh`: under KVM on cabin, under TCG on the Mac | [tests](../../tests/README.md) |

### Change what a host has

| To | Run | Read |
|---|---|---|
| make a host match the repo | `dram apply --dry-run`, then `dram apply`: the roles' packages (never `-Syu`), the units, and the hooks of `system/apply-hooks.tsv` | [dram CLI](dram/README.md#dram-apply) |
| apply the flake after editing `modules/` | `dram switch` (`dram-switch` runs the same) | [dram CLI](dram/README.md#dram-switch) |
| add an app | its line in `packages/roles/<role>.txt` and its row in `packages/register.tsv`, then `dram apply` on each host with the role; `dram update` never reads the lists | [chapter 7](../records/handbook/07-packages.md#adding-or-removing-an-official-package) |
| update a vendored package | on cabin `dram pkgs update <name>`, `build`, `publish`; on the Mac `bash bin/sync-dram-repo.sh`; `dram update` on each host | [Packaging](../toolchain/packaging/README.md) |
| check the `[dram]` recipes | `dram pkgs check` | [Packaging](../toolchain/packaging/README.md) |
| see what a system script would do | its `--dry-run`, which needs no root (all but `system/backup-eva.sh`) | [handbook](../records/handbook/README.md) |
| edit a dotfile | edit it under `dotfiles/`, where the host's link points, and commit | [dotfiles/](../../dotfiles/README.md) |
| record what a host has | `dram harvest`, then commit `inventory/<host>/` | [dram CLI](dram/README.md#dram-harvest) |

### Back up and restore

| To | Run | Read |
|---|---|---|
| get a file back on cabin | `sudo btrbk list backups`, then a copy out of `/backup/cabin` | [Backups](backups/README.md#restore), [chapter 5](../records/handbook/05-backup-restore.md) |
| get a file back elsewhere | `sudo snapper -c home list`, then a copy out of `/home/.snapshots/<n>/snapshot/` | [chapter 5 §1](../records/handbook/05-backup-restore.md#1-get-a-file-back-from-a-home-snapshot) |
| run cabin's backup now | `sudo btrbk -v run` | [Backups](backups/README.md#the-first-run) |
| make the offline copy on eva | the `backup-eva` alias, with the drive plugged in | [Backups](backups/README.md#the-eva-drive-and-the-old-disks) |

### Look and lock

| To | Run | Read |
|---|---|---|
| change the theme | `dram theme` or `SUPER+T` opens the picker; `dram theme <name>`; `dram theme --list` | [chapter 6](../records/handbook/06-theme-and-look.md), [Switcher](../design/themes/switcher.md) |
| follow the sun | `dram-theme-auto`, every 10 minutes and at login; it leaves a theme picked by hand alone | [Day and night](../design/themes/switcher.md#day-and-night) |
| turn the night light on now | `SUPER+ALT+N` (`nightlight.sh`); the second press hands it back to the sun | [The night light](../design/themes/switcher.md#the-night-light) |
| pick another wallpaper | `SUPER+SHIFT+W` (`wallpaper-menu.sh`); `quote-wallpaper.sh` renders the quote again | [Wallpaper](../design/themes/wallpaper.md) |
| regenerate a theme's files | `bin/gen-*.py`, then commit the output; `dram theme` only links files | [Generators](../design/themes/generators.md) |
| lock the screen | `SUPER+L`; hypridle locks after 30 idle minutes, suspends a laptop on battery then, and turns the screens off after 45 | `dotfiles/.config/hypr/hypridle.conf` |
| log out, suspend, reboot or shut down | `SUPER+X` or `SUPER+M`, the power menu | [Keybinds](../design/shell-and-bars/keybinds.md) |

### Keys, trust and machines

| To | Run | Read |
|---|---|---|
| use or enrol a YubiKey | `dram yubikey status`, `enroll <label>`, `ssh`, `use <label>` | [Security › Identity](../security/README.md#identity), [chapter 2 §5](../records/handbook/02-first-login.md#5-the-yubikeys) |
| keep a secret | sops-nix: `sops secrets/pj.yaml` on a host that decrypts it; off on every host until a secret is needed | [chapter 8](../records/handbook/08-secrets.md) |
| reach home from outside | `vpn`, `vpn-down` | [Security › Network](../security/README.md#network) |
| check what is trusted | `dram doctor --supply`, `bin/repro.sh` | [Security › Software supply](../security/README.md#software-supply) |
| set up a new machine | the installer from the Arch ISO | [chapter 1](../records/handbook/01-install.md), [chapter 2](../records/handbook/02-first-login.md) |
| move house, or rename a host | the time zone, the location, the subnet; or the name in each place it lives | [chapter 9](../records/handbook/09-move-or-rename.md) |
| retire a host | `system/decommission.sh --plan` on it, `bin/forget-host.sh <host>` on the Mac | [chapter 10](../records/handbook/10-teardown.md) |

## Rules that have cost a machine

1. **Never** run bare `home-manager switch`: it ignores the flake, and it once tore down every dotfile symlink.
   Use `dram switch`.
2. **Never** change `home.stateVersion` in `modules/core.nix` (26.05).
   Nothing checks this.
3. **Never** set ly's `dur_file` animation: it crashed the boot twice and forced a recovery from the ISO.
   `system/ly-setup.sh` refuses it and blanks `dur_file_path`.
4. **Never** run `pacman -Sy <pkg>`: that is a partial upgrade.
   Use `pacman -Syu`; `dram apply` refuses to install after a bare `-Sy`.
5. **Do not** run `system/harden.sh` for the first time away from the home LAN, or before the Mac's key is on the host.
   It writes the subnet it finds to `/etc/dram/lan.nft` once and keeps it; nftables admits ssh from that subnet only and sshd takes keys only, so a wrong subnet or a missing key locks you out.
   Name the subnet with `DRAM_LAN=<cidr>` when unsure; `dram doctor --supply` warns when either drifts.
6. **Never** vendor a package an official repository has, unless `pkgbuilds/OVERRIDES` lists it.
   `[dram]` sits above `[core]`, so a vendored package shadows the official one without a word.
   `dram pkgs check` (`bin/check.sh` §12) refuses such a name.
7. **Do not** run `dram update` on a host that missed a `[dram]` change before `bin/sync-dram-repo.sh` has reached it.
   lantern's copy still pinned the Hyprland plugins to `hyprland=0.56.2` after v2026.11.3, and its `pacman -Syu` would refuse.

## Decisions

| Record | Decides |
|---|---|
| [0007](../../decisions/0007-rename-rice-to-dram.md) | the command's name, `dram` |
| [0008](../../decisions/0008-system-layer-converge.md) | `dram apply` converges the system layer |
| [0014](../../decisions/0014-backups-paused-until-nas.md) | host-to-host backups paused until the NAS |
| [0029](../../decisions/0029-cabin-four-disks.md) | cabin's nightly btrbk backups to its own SATA disk |
| [D26](../../decisions/log.md#d26) | Nix on the Mac runs in a throwaway container under Colima |
| [D47](../../decisions/log.md#d47), [D50](../../decisions/log.md#d50) | eva is never wiped; the old disks go once emptied |
| [D243](../../decisions/log.md#d243) | an upgrade is rehearsed on cabin before a risky one reaches a host |
