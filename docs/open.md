# Open items

[Docs](README.md) › Open items

What is not done yet, on one page: each item with the date it opened, what closes it or when to take it up, and the page that has the detail.
I read it at each release, and an item leaves this page in the commit that closes it.
A page elsewhere states what is true and does not keep a list of its own.
The decisions that wait on a ruling are also listed, from the log, in [the decision index](../decisions/README.md#open-decisions).

## Machines

| Since | Open | Closes when | Detail |
|---|---|---|---|
| 2026-11-29 | lantern was offline for v2026.11.3: its `[dram]` copy still has the Hyprland plugins pinned to `hyprland=0.56.2`, so its first `dram update` would refuse | on the Mac, with cabin and lantern up: `bin/sync-dram-repo.sh` (the stamped plugins reach lantern's `[dram]`), then `bin/push-host.sh ranger@lantern`; on lantern, `dram update` and `dram apply` | [Pushes](operations/releases/pushes.md) |
| 2026-10-13 | lantern still runs its old install, and `inventory/lantern/` holds that install's records | lantern is reinstalled from this repo | [handbook chapter 1](records/handbook/01-install.md), [lantern](../inventory/lantern/README.md) |
| 2026-10-13 | campfire, the recorder, is not installed, so the recording role runs nowhere | its hardware is built and installed | [campfire](../inventory/campfire/README.md), [Creator](toolchain/profiles/creator.md) |
| 2026-11-28 | lodge's user layer, `pj@lodge`, evaluates but is not applied: Nix waits for the Mac's move to macOS 27 ([0030](../decisions/0030-mac-user-layer.md)), and the Mac's YubiKey setup is paused | Nix is installed with the pinned upstream installer after macOS 27, and `bin/mac-switch.sh` runs | [macOS](platforms/macos/README.md) |
| 2026-10-11 | [0018](../decisions/0018-one-flake-every-machine.md), one flake for every machine, is still proposed, though the Arch hosts run on it and lodge has a configuration of its own ([0030](../decisions/0030-mac-user-layer.md)) | `pj@lodge` is applied, and 0018 is accepted | [macOS](platforms/macos/README.md) |

## Backups

| Since | Open | Closes when | Detail |
|---|---|---|---|
| 2026-11-28 | cabin's btrbk is declared and its first run is by hand; nothing on cabin was backed up between 2026-10-11 and that run | the first `sudo btrbk -v run` at cabin | [Backups](operations/backups/README.md#the-first-run), [handbook chapter 5](records/handbook/05-backup-restore.md) |
| 2026-11-28 | `/data/bulk` is in no backup, and it holds `archive/cabin-win-2026-11-28/`, what was kept of cabin's Windows | that archive is copied to eva | [Disks](platforms/arch/disks.md) |
| 2026-10-10 | host-to-host backups are paused ([0014](../decisions/0014-backups-paused-until-nas.md)): lantern and campfire have snapshots only, the Crucial P2 still holds keepers to copy off, the Mac has no borg to test-restore its copies with (checked 2026-10-10), and lodge has no Time Machine destination (checked 2026-10-07) | the NAS arrives | [Backups](operations/backups/README.md) |

## Security

| Since | Open | Closes when | Detail |
|---|---|---|---|
| 2026-10-13 | on cabin the primary YubiKey is enrolled for SSH and age, but not for pam-u2f, and the spare key for nothing; `bin/check.sh` §18 warns until then | both keys are enrolled for every job | [YubiKeys](security/identity/yubikeys.md), [handbook chapter 2](records/handbook/02-first-login.md) |
| 2026-10-11 | sops-nix is off on every host: the reinstalls made new host keys, which `.sops.yaml` does not name | before a host needs a secret, the Borg passphrase with the NAS at the latest | [Secrets](security/identity/secrets.md#off-on-every-host) |
| 2026-10-12 | Secure Boot custody on cabin: dbx from Arch through efitools under a waiver, the KEK, and `PK.key` and `KEK.key` offline ([0024](../decisions/0024-secure-boot-custody.md); [D70](../decisions/log.md#d70), [D71](../decisions/log.md#d71), [D72](../decisions/log.md#d72), [D117](../decisions/log.md#d117)) | before the next change to cabin's db, KEK or dbx, or its next BIOS update | [Secure Boot](security/boot-trust/secure-boot.md) |
| 2026-10-12 | IOMMU, SVM and NX are decided on for cabin's firmware and not set | the next time cabin's firmware settings are open | [Firmware rules](security/boot-trust/secure-boot.md#firmware-rules) |
| 2026-10-10 | `archlinux.org` refuses the home LAN's connections, so reflector cannot fetch the mirror status | a test from a phone's hotspot, then the gateway's threat filter, shows the cause | [archlinux.org from the home LAN](security/README.md#archlinuxorg-from-the-home-lan) |
| 2026-10-06 | `proton-pass-bin` is pinned at 1.41.1 while Proton rolls its releases out in stages | step 1 of `pkgbuilds/proton-pass-bin/PIN` shows a newer Stable release out to every user | [Packaging](toolchain/packaging/README.md) |
| 2026-10-11 | pam-u2f has had no release since 1.4.0 of 2025-03-25 | the monthly re-check its row in `packages/register.tsv` asks for | [Register](security/software-supply/register.md) |
| 2026-10-12 | [D128](../decisions/log.md#d128), a waiver class for closed tools a job requires, waits on a ruling | the first such tool | [Register](security/software-supply/register.md) |
| 2026-10-12 | [D120](../decisions/log.md#d120) widens the NVIDIA waiver to the bench and WSL, which both left on 2026-11-28 | it is withdrawn | [Register](security/software-supply/register.md) |

## Packages and roles

| Since | Open | Closes when | Detail |
|---|---|---|---|
| 2026-10-13 | sane-airscan (network scanners) and unpaper wait for an Origin ruling, so the office role leaves them out | the ruling, with their register rows | [Office](toolchain/profiles/office.md), [College](toolchain/profiles/college.md) |
| 2026-10-13 | Gaming Mode's gamescope session stays experimental, and the Hyprland Gaming Mode the default | cabin's hardware test shows gamescope clean on the current NVIDIA driver for a month | [Gaming](toolchain/profiles/gaming.md#tests) |

## Look and checks

| Since | Open | Closes when | Detail |
|---|---|---|---|
| 2026-10-07 | contrast is not measured, and solarized-paper's OSD bar keeps a darker yellow than its accent until it is | `bin/check-themes.py` measures contrast | `bin/check-themes.py` |
| 2026-10-13 | `dotfiles/.config/qutebrowser/config.py` hard-codes Catppuccin Mocha and ignores `dram theme` | qutebrowser takes its colors from the active theme | [Switcher](design/themes/switcher.md) |
| 2026-10-12 | swaync's calendar widget is styled, and swaync 0.12.6 skips it | a swaync release ships the widget | [swaync](../dotfiles/.config/swaync/README.md#the-calendar-widget) |
| 2026-10-13 | [Keybinds](design/shell-and-bars/keybinds.md) is regenerated by hand, and nothing compares it with `hyprland.lua` | `keybind-cheatsheet.sh --markdown` gets a check in `bin/check.sh` | [Keybinds](design/shell-and-bars/keybinds.md) |
| 2026-10-13 | the 512 px seal meant for `~/.face` is rendered, and nothing installs it | a greeter on the hosts shows `~/.face` | [the seal](../dotfiles/.local/share/dram/README.md) |
| 2026-10-13 | the front page has no screenshot of the desktop | one is taken and committed | [README](../README.md) |
