# 3. Cadence

[Docs](../../README.md) › [Handbook](README.md) › Cadence

What to run on a host, how often, and what healthy output looks like, beside what the timers already do.
Use it as the weekly and monthly checklist.
Nothing updates unattended: the timers trim, rank mirrors, scan, snapshot and back up, and `dram update` is yours.

## Before you start

- Chapters 1 and 2 are done, and `dram doctor` is clean apart from the warnings chapter 1 §9 expects.
- A terminal on the host (`SUPER+Q`), or `ssh <user>@<host>` from the Mac for the read-only commands.
  `upgrade` is a bash alias and does not exist in `ssh <host> upgrade`: call `dram` directly.
  Run anything with sudo at the host's own screen.

## 1. The timers that run on their own

```sh
systemctl list-timers --no-pager | grep -E 'paccache|reflector|arch-audit|wkd|snapper|fstrim|btrbk'
systemctl --user list-timers --no-pager            # dram-theme-auto.timer
```

| Timer | When | Does | Healthy |
|---|---|---|---|
| `btrbk.timer` (cabin, the `local-backup` role) | daily at midnight, `Persistent=true`, so a missed night runs at the next boot | snapshots `@home`, `@sbctl`, `@emulation` and `@recordings` and sends them to `/backup/cabin` | `sudo -v; dram doctor`: each source's newest backup at most two days old ([Backups](../../operations/backups/README.md)) |
| `snapper-cleanup.timer` | daily | trims `/`'s pre and post snapshots to 12 plus 6 important, and `/home`'s timeline to its daily and weekly set; the boot entries of removed snapshots go with them | `sudo snapper -c root list \| wc -l` stays bounded |
| `snapper-timeline.timer` | hourly | `/home` timeline snapshots; the cleanup keeps 5 daily and 2 weekly (`system/snapper/home`) | `sudo snapper -c home list` shows recent `timeline` rows |
| `fstrim.timer` | weekly | TRIM on the SSDs | `systemctl status fstrim.timer` |
| `dram-theme-auto.timer` (user) | every 10 minutes and at login | `washi-day` by day, `washi` and a 4000 K night light by night; never overrides a theme picked by hand | `dram-theme-auto --print` ends `action=none` |
| `arch-audit.timer` | daily at 00:00 | fixable CVEs into the journal | `dram doctor`: `no fixable CVEs (arch-audit -u)` |
| `paccache.timer` | weekly, Monday | keeps two versions of each package in `/var/cache/pacman/pkg` | `ls /var/cache/pacman/pkg \| wc -l` stays bounded |
| `reflector.timer` | weekly | the ten newest https mirrors in `MAINT_COUNTRY`, by rate, into `/etc/pacman.d/mirrorlist` | `grep -m1 '^# With:' /etc/pacman.d/mirrorlist` prints the reflector command once it has run; while archlinux.org cannot be reached (chapter 11 §5) it fails softly and the installer's pinned list stays |
| `archlinux-keyring-wkd-sync.timer` | weekly | refreshes developer keys from WKD | `dram doctor`: `maintenance timers + hooks in place` |

`system/maintenance.sh` installs the system timers and hooks, and `dram doctor` warns `maintenance not installed: …` with the fix when one is missing.
`system/disks-setup.sh` installs btrbk's configuration with the `local-backup` role, and `dram apply` enables its timer.

Off the hosts, the daily canary runs on GitHub against that day's Arch repos ([Quality](../../operations/quality/README.md#ci)).
An issue labelled `canary` means a `[dram]` recipe or a host's declared set no longer resolves: rebuild before any host updates.

## 2. The table

| How often | Run | Healthy output |
|---|---|---|
| Daily, a glance | the welcome toast and the bar's updates badge | no badge: nothing pending; the badge caches its count for 30 minutes; red "сбой обновления": the last update stopped (chapter 11) |
| Daily | `dram doctor --brief` | `[ok] doctor: all clear` and exit 0; exit 1 while any warning stands |
| Weekly | `dram update --check` | `no repo updates` or the pending list (`checkupdates` covers `[dram]`), and `[ok] pacman -Syu resolves` rather than `blocked:`; `dram: up to date (vX)` or `dram: <current> -> <target> (N commits)`; `dram builds for <user>@<host>`; `Check done. Nothing is pending (exit 7). Nothing was changed.` |
| Weekly | `dram update` | `archlinux-keyring is current`, `system software up to date`, pacnew `none`, orphans `none`, `checkout at <tag>` or `the checkout stays at <tag>`, `dram rebuilt (current generation active)`, `no reboot needed` or `reboot when convenient`, then `dram doctor --brief` |
| Weekly | reboot when `dram update` asked | `dram doctor`: `no reboot needed` |
| Weekly, cabin | `sudo -v; dram doctor` | the backup section lists each source's newest backup in `/backup/cabin` at most two days old, and `/backup` with 15 % free or more |
| Monthly | `dram update --clean` (`upgrade` in a shell) | the weekly lines, plus `HM generations older than 7 days expired` and `nix store garbage-collected` |
| Monthly | `sudo -v; dram doctor --boot` | the boot section all `[ok]`: rEFInd or systemd-boot first, Secure Boot enforcing, `/efi free` above 400 MB, a UKI per kernel, `sbctl verify` clean, snapshot entries present |
| Monthly | `sudo btrfs scrub start -B /`, and `/data/games` where a data pool exists | `Error summary:    no errors found`, after each checksum on the pool is read again |
| Monthly | `dram yubikey status` with a key plugged in | both keys listed, `FIDO2 PIN: 8 of 8 tries left` ([YubiKeys](../../security/identity/yubikeys.md)) |
| Monthly | `bin/repro.sh`, and after a kernel, Hyprland, openssh, sudo, systemd or pacman update | `reproducible` per package ([Integrity](../../security/software-supply/integrity.md)) |
| Monthly | `sudo flatpak update` and `flatpak uninstall --unused` | `Nothing to do.` on a current host, since `dram update` already runs the update |
| Quarterly | `dram update --full` | `flake.lock updated`, `dram rebuilt`, and `flake.lock was bumped — commit it when happy`; `dram doctor` warns at 60 days of age |
| Quarterly | `dram harvest`, then commit `inventory/<host>/` | `[ok] wrote inventory/<host>/ (explicit=N aur=M)`; the upgrade rehearsal starts from this record |
| Quarterly | `dram check` | `bin/check.sh` all `[ok]`, `nix flake check` silent, exit 0 |
| Before a risky update | `tests/upgrade-rehearsal.sh` on cabin, for a kernel, systemd, NVIDIA or Hyprland jump, or after three weeks away | its last line, exit 0 (chapter 4 §4) |

## 3. After a change to the machine

Use it after new hardware, a firmware update or a move.

| After | Run | Healthy |
|---|---|---|
| a new board, a disk in another slot, a new GPU or monitor | `sudo mkinitcpio -P`, which builds and signs the UKIs again; a GPU: `dram.gpu` in `modules/hosts/<host>.nix`, `bash install/bootstrap.sh --phase 1` and `--phase 5`, `dram switch`; a new board: Secure Boot from Setup Mode again (chapter 1 §8) and, on a laptop, `sudo bash system/tpm2-enroll.sh --reenroll`; then `dram harvest` | `facts.lua: gpu = <vendor> (lspci agrees)`; `dram doctor --boot` all `[ok]` |
| a BIOS update, a CMOS clear or "Load Defaults" | check the firmware's Secure Boot settings (MSI: Secure Boot Preset, Maximum Security) and prove enforcement again (chapter 1 §8, `system/secureboot-test.sh`); the MSI firmware may also have reordered the boot entries, which `dram-refind-first.service` puts back at the next boot of Arch | `secureboot-test.sh --check` prints `[ok]`; `efibootmgr` lists rEFInd first |
| monitors moved | `monitors-pin.sh` once they stand where they belong, then `hyprctl reload`; it writes `~/.config/dram/monitors.lua` | each workspace lands on the intended output |
| a move ([System hooks](../../platforms/arch/system-hooks.md), chapter 9) | `sudo timedatectl set-timezone <Zone>`; `dram.location = "LAT LON"` in `modules/options.nix` or the host file, then `dram switch`; a new subnet in each host's `/etc/dram/lan.nft` and new `HostName` lines in the Mac's `~/.ssh/config` (chapter 9 §3); a new WireGuard `.conf` | `timedatectl` shows the zone; `dram-theme-auto --print` shows the new sunrise and sunset; `ssh <user>@<host>` still works from the Mac |

## 4. `dram update` and its flags

| Run | Does | Use it |
|---|---|---|
| `dram update` | the keyring when it is behind, `paccache -rk2`, `sudo pacman -Syu` (the repos and `[dram]`, with a pre and post snapshot and its boot entry), `flatpak update`, the pacnew, orphan and reboot report, then the checkout of the channel's target, `dram switch` and `dram doctor --brief`; the supply section is part of every doctor run | weekly |
| `dram update --check` | reads only: `checkupdates` (the repos and `[dram]`) and whether `pacman -Syu` resolves (`blocked:` when not), `flatpak remote-ls --updates`, `arch-audit -u`, the channel target, then a build, not a switch, of the user layer; exit 7 when nothing at all is pending, 0 when something is, another exit when the build failed | before an update, or over ssh to see what is pending |
| `dram version` | the running build from `~/.config/dram/release`: release tag, build `<date>.<sha>`, channel, generation; `--json` for scripts; warns when the checkout has moved past the switched build | after an update, or to answer what a host runs (chapter 4) |
| `dram channel` | what `dram update` follows: `stable`, the latest `v*` tag, or `main`, `master`; `dram channel stable` or `main` sets it, `--target` for scripts | before the first update on a host meant to follow releases, or meant not to |
| `dram rollback` | the previous build: its commit checked out, its Home Manager generation activated, and the `sudo pacman -U` lines for the packages that differ printed, never run; `dram builds` lists the last five | after an update went wrong (chapter 4 §6) |
| `dram rollback --system [N]` | the system itself: the snapshots, or `/` restored to snapshot N (boot it first from the menu to try it) | when packages or `/etc` broke the machine (chapter 4 §10) |
| `dram update --clean` | the above, plus `home-manager expire-generations "-7 days"` and `nix-collect-garbage --delete-older-than 7d` | monthly (the `upgrade` alias) |
| `dram update --full` | the above, plus `nix flake update` first; `flake.lock` is restored from git when the new build fails to switch | quarterly, or when `dram doctor` says `flake.lock is N days old` |
| `dram update --no-switch` | each step but the final `dram switch` | while `modules/` is mid-edit |

`sysupdate` is a shim for `dram update` with the same flags.
`dram switch` alone applies the flake after a `modules/` edit.
`dram rollback N` goes back N Home Manager generations, after asking, and `dram switch` goes forward again; `dram rollback` with no number is the previous build (chapter 4).
Generations older than 7 days go with `--clean`, so roll back before the monthly run.

## 5. When to reboot

`dram update` ends with a `Reboot?` section, and `dram doctor` has a `reboot needed` line.
Both fire for three reasons: the running kernel is no longer on disk (`uname -r` is not in `ls /usr/lib/modules`), the running Hyprland binary was replaced, or `nvidia-utils` or `hyprland` changed.
Reboot then, before relying on the machine: the old kernel's modules are gone from disk, so a USB device or a VPN that needs a module not loaded yet fails until the reboot.

Also reboot after anything that rewrote the UKIs or the boot chain by hand: `sudo mkinitcpio -P`, `system/secureboot-setup.sh`, `system/tpm2-enroll.sh`, `bootstrap.sh --phase 5`.
Log out and back in after `system/maintenance.sh`, whose `limits.d` real-time line applies at login (`ulimit -r` prints `99` afterwards), and after `usermod -aG`.

No reboot is needed for `dram switch`, `dram theme`, a `dram update` that touched no kernel, Hyprland or driver, Flatpak updates, or `harden.sh`, whose rules load live (`sudo nft list ruleset` shows them).

## Done when

- [ ] `systemctl list-timers` shows `paccache`, `reflector`, `arch-audit`, `archlinux-keyring-wkd-sync`, `snapper-cleanup`, `snapper-timeline`, `fstrim`, and on cabin `btrbk`; `systemctl --user list-timers` shows `dram-theme-auto`
- [ ] `dram update --check` ends `Check done. Nothing is pending (exit 7). Nothing was changed.` with exit 7
- [ ] `dram update` has run once from this chapter and ended in `dram doctor --brief` with no warnings
- [ ] `sudo snapper -c root list` shows the update's pre and post pair, and the boot menu its entry
- [ ] `dram doctor` says `no reboot needed`

## Background

[System hooks](../../platforms/arch/system-hooks.md) has every timer and hook, the [dram page](../../operations/dram/README.md) every subcommand, and [Common tasks](../../operations/README.md#common-tasks) which command to reach for.

Decided in [0011](../../../decisions/0011-disk-boot-secure-boot-snapshots.md) (a pre and post snapshot of `/`, with a boot entry, for each pacman transaction), [0029](../../../decisions/0029-cabin-four-disks.md) (cabin's nightly btrbk backups) and [0014](../../../decisions/0014-backups-paused-until-nas.md) (host-to-host backups paused until the NAS).
