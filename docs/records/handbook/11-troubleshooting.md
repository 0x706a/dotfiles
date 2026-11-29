# 11. Troubleshooting

[Docs](../../README.md) › [Handbook](README.md) › Troubleshooting

What to do when a host misbehaves: find the symptom in the index, read the likely cause, and run the fix or open the page it names.
Start here at a broken or half-updated machine.
The sections after the index hold the rest, grouped by where it happens: boot, session, updates, keys and secrets, network, packages.

## Before you start

- Run `dram doctor` first, at a terminal on the host.
  It reads and changes nothing, and each warning names its fix, so most rows below are one of its lines.
  `sudo -v; dram doctor --boot` adds the boot chain, and `dram doctor --supply` the provenance section.
- Work at the host's own screen (`SUPER+Q` opens a terminal) for anything that runs sudo.
  Over ssh, sudo has no terminal or no YubiKey touch to ask for.
- The repo is at `~/git/dotfiles`: `cd` there before running a `system/` script.
- Each fix that writes a boot file leaves the previous one beside it as `<file>.bak-<stamp>`.
- For boot problems, the ladder from mildest to last resort:
  1. rEFInd's menu, three seconds: Arch Linux, Arch Linux LTS, Snapshots & recovery.
  2. Behind its last tile, or by itself when rEFInd fails, the systemd-boot menu (three seconds; any key holds it): `Arch Linux (<version>)`, its fallback `Arch Linux (<version>~fallback)` with every module and no autodetect, on cabin the same pair for the LTS kernel, and the snapshot entries `Arch snapshot <n> — <date> pacman: …`, read-only with a throwaway overlay.
     `sudo bootctl list` prints the same entries, and `sudo bootctl set-oneshot <id>` boots one of them once.
  3. Ctrl+Alt+F1, a text console, once the kernel is up.
  4. The Arch ISO, the last row of §1.

## Symptom index

The failures that have happened on these hosts, most likely first.

| Symptom | Likely cause | Fix, or the page |
|---|---|---|
| `dram update` ends `[x] pacman -Syu failed`; `dram update --check` prints `blocked: failed to prepare transaction (could not satisfy dependencies)` | a package pins a version Arch has left: a `[dram]` recipe, or one package pinning another | [Pacman refuses the upgrade](#pacman-refuses-the-upgrade) |
| `dram doctor`: `dram update stopped at its <step> step (<when>): <error>`; the bar's badge reads "сбой обновления" in red; the welcome toast says `dram update failed — dram doctor` | the last `dram update` stopped, and `~/.local/state/dram/last-update-failed` names the step | [A dram update that stopped](#a-dram-update-that-stopped) |
| A note at login: `Plugins skipped, Hyprland is <X>: hyprfocus built for <Y>, … - rebuild with dram pkgs build` | Hyprland moved, and the plugin packages were built for the one before | [§6](#6-packages-and-dram): rebuild both plugins on cabin, publish, sync, `dram update`, log in again |
| `dram update` stops at `[x] uncommitted edits to tracked files`, and the list above it shows ` M pkgbuilds/BUILDLOG` | `dram pkgs build` appended its lines to `pkgbuilds/BUILDLOG` on the builder | [A dirty checkout blocks an update](#a-dirty-checkout-blocks-an-update) |
| `dram pkgs build` stops with `gpg: signing failed: Timeout`, then `[x] signing <file> failed` | the passphrase window was not answered in time: it opens on cabin's screen, not in an ssh terminal | watch for the pop-up on cabin's screen and run the build again, or `export GPG_TTY=$(tty)` first so the passphrase prompt comes to this terminal |
| `sudo: a terminal is required to read the password`; then `dram update stopped at its sudo step` | sudo ran over ssh without a terminal, or a desktop host's YubiKey wants a touch at the machine | open a terminal on the host's own screen (`SUPER+Q`) and run the command there |
| A host that was off for one or more releases: its first `dram update` refuses on the Hyprland plugins | its `[dram]` copy is older than the release it is moving to | [A host that missed releases](../../operations/releases/README.md#a-host-that-missed-releases); lantern's order is in [Open items](../../open.md) |
| The PC boots straight into systemd-boot's menu, or another disk; `efibootmgr` shows rEFInd not first | the MSI firmware reorders the boot order when drives come or go | `dram-refind-first.service` puts rEFInd back at the next boot of Arch; now: `sudo bash ~/git/dotfiles/system/refind-setup.sh` ([§1](#1-boot)) |
| `systemctl --failed` lists `systemd-tpm2-setup-early`, `systemd-pcrproduct` and `systemd-pcrlogin@<uid>`; the system is `degraded` from the first boot | systemd 262's NvPCRs, which mkinitcpio's UKIs cannot set up | nothing to fix: `dram doctor` prints it as `[i]` ([§1](#1-boot)) |
| `dram apply` refuses: `the sync databases (…) are newer than the last full upgrade (…)` | a `dram update` that stopped at pacman left the databases synced, so an install now would be a partial upgrade | get `dram update` through first, then `dram apply` |
| A GitHub issue labelled `canary` | Arch moved past a pin in a `[dram]` recipe, or a host's declared set no longer resolves against today's repos | read its failing lines, and rebuild the recipe before any host updates ([Quality](../../operations/quality/README.md#ci)) |
| "Security Violation", "Verification failed", or a silent return to the firmware after an update | Secure Boot refused an unsigned file | [§1](#1-boot) |
| ly takes the password, then Hyprland never appears | `~/.config/themes/current` does not resolve | `dram theme washi` from Ctrl+Alt+F1 ([§1](#1-boot)) |
| `dram update` dies with `/var/lib/pacman/db.lck exists` | another pacman runs, or one crashed | `pgrep -a pacman`; when nothing runs, `sudo rm /var/lib/pacman/db.lck` ([§3](#3-updates-and-the-flake)) |
| `sudo` says `Sorry, try again.` after the right password, with no touch prompt | the YubiKey second factor wants a listed key plugged in at this machine | [§4](#4-yubikeys-and-secrets) |
| `dram doctor`: `/backup is not mounted`, or the newest backup of a source is days old | the backup disk is missing or failed, or btrbk's run failed | [§4](#4-yubikeys-and-secrets), and [Backups](../../operations/backups/README.md) |
| Locked out over ssh after `system/harden.sh` | `define LAN` in `/etc/dram/lan.nft` names another subnet | from the console: [§5](#5-network) |
| An update left the desktop or a tool wrong | the new build, not the packages | `dram rollback` ([chapter 4 §6](04-update-version-rollback.md#6-the-previous-build)) |
| An update left the system broken: packages, `/etc`, the boot | the packages of the last pacman transaction | boot the snapshot's entry, then `dram rollback --system <n>` ([chapter 4 §10](04-update-version-rollback.md#10-the-system-snapshots-and-rollback)) |

## Pacman refuses the upgrade

Use it when `dram update` ends with `[x] pacman -Syu failed`, or `dram update --check` prints a `blocked:` line.
Nothing changed on the host: a refused upgrade leaves the checkout, the build record and the switched build as they were.

1. See what blocks it.
   ```sh
   dram update --check
   ```
   The line under `blocked:` names the pin, for example `installing hyprland (0.58.0-1) breaks dependency 'hyprland=0.57.2' required by hyprland-plugin-hyprfocus`.
   The package after "required by" is the one to fix.
2. When that package is a `[dram]` package (`pacman -Qi <pkg> | grep Packager` prints `pj dram packages`), rebuild it on cabin.
   For the Hyprland plugins the bump is [Packaging](../../toolchain/packaging/README.md) §9; for another recipe, raise what pins it and build.
   ```sh
   dram pkgs build <pkg>
   dram pkgs publish
   ```
   cabin can build while its own upgrade is blocked: the build chroot takes today's packages from the mirrors.
3. When step 2 ran, carry the repo to the other hosts, on the Mac.
   ```sh
   bash bin/sync-dram-repo.sh
   ```
4. When the package is not one of ours and only pins another to an exact version, remove only that package, without its dependants.
   ```sh
   sudo pacman -Rdd <pkg>
   ```
   Rebuild or replace it after the upgrade.
   `lib32-audit` and `qemu-block-gluster` blocked cabin this way on 2026-10-05.
5. Run the update on each host.
   ```sh
   dram update
   ```

It worked when `dram update --check` prints `[ok] pacman -Syu resolves`, `dram update` ends with `==> Done.`, and `dram doctor` has no `stopped at` line.
To undo step 4, install the removed package again once it has a build for the new version.

## A dram update that stopped

Use it when `dram doctor` prints `dram update stopped at its <step> step (<when>): <error>`, the bar's badge reads "сбой обновления" in red, or the welcome toast says `dram update failed — dram doctor`.
`~/.local/state/dram/last-update-failed` holds the same: when, the step, pacman's first error line or `dram`'s own message, and the dependency pacman could not satisfy.
The next run that goes through deletes it.

1. Read the step.
   ```sh
   cat ~/.local/state/dram/last-update-failed
   ```
2. Find the step below and run its fix.
3. Run `dram update` again.

| Step | What stopped it | Fix |
|---|---|---|
| `lock` | `/var/lib/pacman/db.lck` exists: another pacman runs, or one crashed | `pgrep -a pacman`: wait for the one that runs, or, when none does, `sudo rm /var/lib/pacman/db.lck` |
| `plan`, `checkout` | uncommitted edits to tracked files in `~/git/dotfiles` | `git -C ~/git/dotfiles status`: commit, stash or discard them; for `pkgbuilds/BUILDLOG`, [A dirty checkout blocks an update](#a-dirty-checkout-blocks-an-update) |
| `record` | the record of the running build could not be written | `df -h ~/.local/state` and `pacman -Q`; free space or fix what fails |
| `sudo` | sudo got no password: ssh without a terminal, or a YubiKey touch it could not get | run `dram update` at a terminal on the host's own screen; sudo asks for the password once |
| `pacman` | pacman refused the upgrade | [Pacman refuses the upgrade](#pacman-refuses-the-upgrade) |
| `switch` | `dram switch` failed after the checkout moved; the previous generation is still active | `dram switch` shows why; fix that, then `dram update` |
| any other | the run's own output says | run `dram update` again and read where it stops; `it stopped before the end (interrupted?)` means a Ctrl-C or a dropped ssh connection |

It worked when `dram doctor` prints `the last dram update went through 0 day(s) ago` and the badge is back to its count.
There is nothing to undo: a stopped run changed only what its own steps before the stop changed, and a refused pacman changed nothing.

## A dirty checkout blocks an update

Use it when `dram update` stops before anything changed with `[x] uncommitted edits to tracked files in /home/<user>/git/dotfiles`, and the files listed above it are ` M pkgbuilds/BUILDLOG` on the builder.
Each `dram pkgs build` appends one line per package file to `pkgbuilds/BUILDLOG` in the builder's checkout.
cabin sits detached at a release (channel `stable`), so those lines belong in a commit on the Mac, which the next release brings back.

You need the Mac with a clean tree, and ssh to cabin.

1. On the Mac, print the lines the build added.
   ```sh
   ssh pj@cabin git -C git/dotfiles diff pkgbuilds/BUILDLOG
   ```
2. On the Mac, add them to the Mac's `pkgbuilds/BUILDLOG`.
   ```sh
   cd ~/git/dotfiles
   ssh pj@cabin git -C git/dotfiles diff pkgbuilds/BUILDLOG | git apply
   ```
   `git apply` changes nothing when the lines do not fit; copy the `+` lines to the end of the file by hand then.
3. On the Mac, commit them.
   ```sh
   git commit -m "pkgbuilds: BUILDLOG for <what was built>" -m "Changelog: skip" pkgbuilds/BUILDLOG
   ```
4. On cabin, drop the lines from the checkout.
   ```sh
   git -C ~/git/dotfiles checkout -- pkgbuilds/BUILDLOG
   ```
5. On cabin, run the update again.
   ```sh
   dram update
   ```

It worked when `git -C ~/git/dotfiles status --porcelain --untracked-files=no` on cabin prints nothing and `dram update` goes past its plan step.
To undo it before step 4, do nothing: the lines are still on cabin.
After step 4 the Mac's commit holds them.

Edits to other tracked files stop the update the same way.
The message gives the three ways out: commit (`git -C ~/git/dotfiles commit -a`; a detached checkout's commits are kept on a `keep-<date>` branch), stash (`git -C ~/git/dotfiles stash`) or discard (`git -C ~/git/dotfiles checkout -- <file>`).
Untracked and ignored files never block it.

## 1. Boot

| Symptom | Check | Fix |
|---|---|---|
| Firmware boots another disk, or "no bootable device"; rEFInd's menu never shows | `efibootmgr`: `BootOrder` starts with `rEFInd`, then `Linux Boot Manager` | the MSI firmware reshuffles the boot order whenever drives come or go, and `dram-refind-first.service` moves rEFInd back to the front at each boot of Arch. To fix it now: `sudo bash system/refind-setup.sh`, or `sudo efibootmgr -o <rEFInd>,<Linux Boot Manager>,…`. Cannot boot Arch at all: the firmware's one-time boot menu (F12, F8 or F11 by board; F11 on MSI), then `Linux Boot Manager`, or the disk itself (`\EFI\BOOT\BOOTX64.EFI` is systemd-boot too); else the ISO row below and `bootctl install --esp-path=/efi` |
| "Security Violation", "Verification failed" or a silent return to the firmware menu after an update | Secure Boot refused an unsigned file: boot once with Secure Boot off in the firmware, then `sudo sbctl verify` (each file `✓ signed`) | `sudo bash system/secureboot-setup.sh` signs systemd-boot at the source and every UKI, and registers them for signing again; `sudo mkinitcpio -P` signs the UKIs again through sbctl's hook; rEFInd: `sudo /usr/local/lib/dram/refind-update`. Secure Boot back on, reboot. It worked when `dram doctor --boot` prints `sbctl verify: everything of ours on the ESP is signed` |
| The menu shows, the entry fails ("Failed to execute", "Error loading") | from a snapshot entry or the fallback: `ls -l /efi/EFI/Linux/`; `df -m /efi` | `sudo mkinitcpio -P`. `/efi` full (`dram doctor --boot` warns under 400 MB free): `sudo snapper -c root delete <n>` on old snapshots, and their UKIs go with them |
| cabin's menu has no LTS entry | `ls /efi/EFI/Linux/` lacks `arch-linux-lts.efi`; `dram doctor --boot`: `no /efi/EFI/Linux/arch-linux-lts.efi` | `sudo bash system/uki-presets.sh`: a kernel the roles added gets a UKI preset, built and signed; `dram apply` runs it too |
| Black screen after the menu (NVIDIA most often) | boot the fallback entry; `lsinitcpio /efi/EFI/Linux/arch-linux.efi \| grep -E 'i915\|amdgpu\|nvidia\|nouveau'` (NVIDIA: four `nvidia*`, no `nouveau`); `cat /etc/mkinitcpio.conf.d/10-kms.conf /etc/kernel/cmdline` | `bash install/bootstrap.sh --phase 5` (the GPU's early-KMS modules and `nvidia_drm.modeset=1`, then the UKIs); or restore a `.bak-<stamp>` of the drop-in and `sudo mkinitcpio -P` |
| Black screen after a hardware change (new board, disk in another slot, new GPU) | the fallback entry boots, since it has every module | `sudo mkinitcpio -P` on the live hardware; a GPU change: `dram.gpu` in the host file and phase 5 (chapter 3 §3); a new board: Secure Boot from Setup Mode again (chapter 1 §8) |
| `systemctl --failed` lists `systemd-tpm2-setup-early`, `systemd-pcrproduct` and `systemd-pcrlogin@<uid>`; the system is `degraded` from the first boot | `journalctl -b -u systemd-tpm2-setup-early`: `Failed to initialize NvPCR index: No such file or directory`; `sudo systemd-analyze nvpcrs` shows no values; `dram doctor` prints it as `[i]` | not a fault here. systemd 262 creates its NvPCRs only from a UKI that embeds a signed initrd PCR policy (ukify `--sign-initrd-pcrs`), and mkinitcpio's UKIs have none: upstream issue github.com/systemd/systemd/issues/43848, with fix PRs open. Nothing in this setup binds to NvPCRs (lantern's disk uses PCR 7), and clearing the TPM does not change it (tried on cabin, 2026-10-11). It goes away with the systemd fix |
| lantern asks for the recovery key, or "Please enter LUKS2 token PIN" refuses the right TPM PIN | after a firmware update or a Secure Boot key change the TPM's PCR 7 no longer matches | [YubiKeys](../../security/identity/yubikeys.md), "lantern's disk": a YubiKey and its FIDO2 PIN, else the recovery key from Proton Pass; then `sudo bash system/tpm2-enroll.sh --reenroll` |
| An unsigned image (an Arch ISO) boots although `bootctl status` says `Secure Boot: enabled (user)`; `sbctl status` lists `FQ0001` | `sudo bash system/secureboot-test.sh --arm`, reboot, `--check` (exit 1: the unsigned loader ran) | the firmware runs images that fail verification (MSI's default "Hardware/OS Compatibility"): firmware, Secure Boot, Secure Boot Preset, Maximum Security (older MSI: Image Execution Policy, Removable and Fixed Media, Deny Execute). Leave the keys alone, and prove it again with the tests in chapter 1 §8. `FQ0001` itself never goes away: sbctl reads only the board model |
| A snapshot entry boots, but changes vanish at the next reboot | expected: snapshot entries run read-only with a RAM overlay (`systemd.volatile=overlay`) | to keep that state: `dram rollback --system <n>`, which asks, then reboot (chapter 4 §10) |
| No snapshot entries in the menu | `dram rollback --system` lists the snapshots and which have an entry; `dram doctor --boot` | only the `pre` snapshots of pacman transactions get entries, the newest five, and none exist before the first update. `sudo /usr/local/lib/dram/dram-snapshot ukis` builds them again; a snapshot from before `snapshots-setup.sh` cannot have one |
| The kernel boots, then a text console instead of ly | `systemctl status ly@tty2.service`; `systemctl is-enabled ly@tty2.service` | `sudo systemctl enable --now ly@tty2.service`. There is no plain `ly.service`, and `systemctl enable ly` fails with `not-found` |
| ly draws garbage, crashes, or burns CPU | `grep -E '^(animation\|dur_file_path)' /etc/ly/config.ini`; `ls /etc/ly/*.dur` prints nothing | `sudo bash system/ly-setup.sh --anim none`: it refuses `dur` and removes `.dur` files. Only `none` and `matrix` are allowed |
| Password refused at ly after a few tries, even the right one | from Ctrl+Alt+F1: `faillock --user <user>` shows the failures (5 tries, a 10-minute lock) | wait 10 minutes, or `sudo faillock --user <user> --reset`; the counters also clear on reboot. The right password and no touch is §4, not this |
| Two `Hyprland` entries in the greeter | `ls /usr/share/wayland-sessions/`; `grep '^NoExtract' /etc/pacman.conf` | `sudo bash system/boot-screens-setup.sh` merges the sessions and adds the `NoExtract` line |
| ly accepts the password, Hyprland never appears, back to the greeter | Ctrl+Alt+F1: `ls -l ~/.config/themes/current/palette.lua`; `tail -20 ~/.cache/hyprland/hyprland.log` | `dram theme washi`: the `current` link is runtime state Hyprland needs at start, and `dram switch` makes it on the first switch |
| Login takes two minutes, then works | `systemd-analyze critical-chain graphical.target` names `systemd-networkd-wait-online` | the drop-in in [lantern's README](../../../inventory/lantern/README.md) (`--any --timeout=20` for wait-online) when a link has no carrier |
| Nothing above helps: no entry boots | none | the Arch ISO, with Secure Boot off for that boot: below |

When no entry boots, repair from the Arch ISO.
Turn Secure Boot off in the firmware for that boot, since the ISO is unsigned, and boot the stick.

1. Mount the system pool.
   ```sh
   mount -o subvol=@ /dev/disk/by-label/dram-sys /mnt
   ```
   lantern first opens its disk with the recovery key: `cryptsetup open /dev/disk/by-label/dram-sys dram-sys`, then mounts `/dev/mapper/dram-sys` the same way.
2. Mount the ESP and the Secure Boot keys, from the same device.
   ```sh
   mount /dev/disk/by-label/ESP /mnt/efi
   mount -o subvol=@sbctl /dev/disk/by-label/dram-sys /mnt/var/lib/sbctl
   ```
3. Enter the system.
   ```sh
   arch-chroot /mnt
   ```
4. Build the images and the boot loader again.
   ```sh
   mkinitcpio -P
   bootctl install --esp-path=/efi --graceful
   ```
   Or roll back from there: `snapper -c root list`, then boot a snapshot entry.
5. Leave and unmount.
   ```sh
   exit
   umount -R /mnt
   ```
6. Turn Secure Boot back on, and reboot.

It worked when the normal Arch Linux entry boots to ly, and `sudo -v; dram doctor --boot` prints no warning.

## 2. Session

| Symptom | Check | Fix |
|---|---|---|
| No bar | `pgrep -a waybar` prints nothing | `SUPER+SHIFT+B` toggles the bar and pauses the fullscreen auto-hide; else log out and in. `waybar -c ~/.config/waybar/config.jsonc` in a terminal prints the parse error |
| Two bars on every monitor | `systemctl --user is-enabled waybar.service` prints `enabled` | `systemctl --user disable --now waybar.service`; `hyprland.lua` starts waybar itself |
| Bar or lock screen in the wrong font, missing glyphs, English date | `fc-list \| grep -ciE 'literata\|fraunces\|monaspace'` prints more than 0; `locale -a \| grep ru_RU` | `dram switch` (the fonts come from the flake), then `fc-cache -f` and log out; `sudo bash system/locale-setup.sh` for the locale |
| Theme half applied: some apps keep the old colors | `ls -l ~/.config/themes/current`; `dram doctor`, dram section (`theme: <id>`, the `*.bak-*` count) | `dram theme <id>` again, which is safe to repeat; restart the apps that do not reload (browsers, VSCodium). `find ~/.config -maxdepth 3 -name '*.bak-*'` lists the Home Manager leftovers to review and delete |
| Browser or Thunderbird chrome unthemed | `ls ~/.librewolf/*/chrome/userChrome.css ~/.thunderbird/*/chrome/userChrome.css` | open the app once so the profile exists, quit, `dram theme <id>`, restart |
| `EN`/`RU` does not switch, or only one keyboard switched | `kb-layout.sh status` in a terminal on the desktop (over ssh it prints `kb-layout.sh: hyprctl failed (no Hyprland session)`); `hyprctl devices \| grep -A2 -i keyboard` lists the devices | `kb-layout.sh en` or `kb-layout.sh ru` sets every device. The binds are left Alt+Shift, in either order, and `SUPER+ALT+SPACE`; right Alt and Shift do nothing by design |
| Night light stuck on or off | `pgrep -a hyprsunset` (exactly one); `dram-theme-auto --print` (`night light=…`); `cat ~/.config/dram/location` | `nightlight.sh` once more hands control back to the sun; `dram-theme-auto --nightlight` applies the sun's state again; wrong times: `dram.location`, then `dram switch` |
| Theme flips back to `washi` by itself | `dram-theme-auto --print` says `action=switch` | expected only when the current theme is `washi` or `washi-day`; any other theme picked with `SUPER+T` is left alone |
| No notifications, no welcome toast | `pgrep -a swaync`; `pacman -Q dunst` | `sudo pacman -Rns dunst` if present, since it races swaync for the bus name; `systemctl --user is-enabled swaync.service` prints `masked` (bootstrap phase 3 masks it); `notify-send test` to confirm |
| Apps ask for a keyring password at every start | `dram doctor`, login section; `systemctl --user is-enabled gnome-keyring-daemon.socket` prints `masked` | `grep pam_gnome_keyring /etc/pam.d/ly`; `systemctl --user mask gnome-keyring-daemon.socket gnome-keyring-daemon.service`; log out and in |
| A new or plugged-in monitor stays black | `hyprctl monitors` lists it | `quote-wallpaper.sh --show`; `wallpaper-hotplug.sh` is autostarted and does this on hotplug |
| A red bar at the top after an update: `cannot open ~/.config/hypr/hyprland.lua: No such file or directory` | `ls -l ~/.config/hypr/hyprland.lua` shows the file | `hyprctl reload`. Hyprland's own reload landed while the update's checkout rewrote the file; `dram update` and `dram rollback` reload after a checkout that changed the config, so this is left only by a checkout made by hand |
| Keybinds gone after a reload | `hyprctl binds \| wc -l` prints 0 | log out and in. Do not plain `hyprctl reload` a session that started on an old `.conf` ([Install](../../platforms/arch/install.md)) |
| `dram doctor`: `N error-level journal lines this boot (last 3 below; known noise filtered)` | `journalctl -p3 -b` | the doctor already leaves out the known noise: dbus's duplicate names, the laptop's USB-C `ucsi_acpi` timeout, bluetooth's `Failed to set privacy`, `TDX not supported`, gkr-pam's line at ly, and wpa_supplicant's multicast RX line. A line it counts is real: `systemctl status <unit>` for the unit it names |

## 3. Updates and the flake

| Symptom | Check | Fix |
|---|---|---|
| `dram update` ends `[x] pacman -Syu failed`, or `dram update --check` prints `blocked:` | the line under `blocked:` | [Pacman refuses the upgrade](#pacman-refuses-the-upgrade) |
| `dram update` dies with `/var/lib/pacman/db.lck exists` | `pgrep -a pacman` | nothing running: `sudo rm /var/lib/pacman/db.lck`, then run it again |
| `signature from … is unknown trust`, or `invalid or corrupted package (PGP signature)`, on an official package | `pacman -Qu archlinux-keyring` prints the package: it is behind | `sudo pacman -Sy archlinux-keyring`, then `dram update`; `dram update` does this itself when it sees the keyring behind, and the WKD timer refreshes keys weekly |
| `.pacnew` files reported | `pacdiff -o` | `dram pacnew` (`vim -d` per file; `DIFFPROG=meld dram pacnew`); after a `locale.gen.pacnew`: `sudo bash system/locale-setup.sh` |
| `dram switch` fails: an existing file is in the way | the message names the path; `ls -l <path>` | `dram switch` already backs files up as `bak-<stamp>`. A directory that used to be one symlink goes first: `rm ~/.config/<dir>` (the link, not the repo), then `dram switch` ([Install](../../platforms/arch/install.md)) |
| `dram switch` fails to evaluate, or the desktop is wrong after it | the error names the module and line; `home-manager generations` lists what exists | `dram rollback 1` goes one generation back, `dram rollback 2` two; `dram rollback` alone is the previous build (chapter 4). A failed switch leaves the previous generation active, so nothing is broken until a rollback is confirmed |
| `dram update` ends `dram rebuild FAILED — the PREVIOUS generation is still active` | the lines above it | fix the flake and `dram switch`; with `--full` it has already restored `flake.lock` to the last good pins |
| `nix flake check` fails | `bash bin/check.sh` first (§2 hosts agree, §11 host flags); `git status`, since a flake sees tracked files only; `nix flake check --show-trace` | add the missing `dram.*` option to `modules/hosts/<host>.nix`; `git add` a new file |
| `dram update --check` says `dram build FAILED for <user>@<host>` | as above | fix it before `dram update`; nothing was changed |
| `dram update --check` exits 7 | the last line is `Check done. Nothing is pending (exit 7). Nothing was changed.` | not a failure: nothing is pending (no package, Flatpak or build); 0 means something is, and another exit is the failed build's |
| `dram version` prints `[!] the checkout is at <x>, not the switched build`; `dram doctor`: `the checkout (<x>) is not the switched build (<build>)` | `dram version` (`commit`) against `git -C ~/git/dotfiles log -1` | `dram switch` (a push or a checkout landed without a switch); `dram rollback` when the new build is unwanted |
| `dram doctor`: `behind channel stable: vX is N commits from the checkout` | `dram channel` says `N commits away: dram update`; `dram changelog` for the notes | `dram update` moves the checkout to the tag after the system steps; a host meant to follow every push: `dram channel main` first |
| `dram update` stops at `[x] uncommitted edits to tracked files in /home/<user>/git/dotfiles` | the files listed above it; `git -C ~/git/dotfiles status --porcelain --untracked-files=no` | [A dirty checkout blocks an update](#a-dirty-checkout-blocks-an-update) |
| `dram update --check`: `nothing to follow yet: no v* tag on this host (…)`; `dram channel`: `nothing to follow yet (no v* tag on this host)` | `git -C ~/git/dotfiles tag` prints nothing | `bin/release.sh -m "…"` on the Mac pushes a tag, or `dram channel main` follows plain pushes |
| An update went wrong, and you want the previous build | `dram builds` lists it with its version and generation | `dram rollback` with no number: the checkout and generation go back; then paste the printed `sudo pacman -U` lines you want, and reboot when one was a kernel |
| `dram rollback`: `no previous build differs from the running one`, or `generation N is gone (… --clean expired it)` | `dram builds`; `home-manager generations` | nothing recorded to go back to (a `dram update` that goes through records one); an expired generation: `git -C ~/git/dotfiles checkout <commit>`, then `dram switch` |
| `reboot needed:` keeps appearing | `uname -r` against `ls /usr/lib/modules` | reboot |
| `dkms: no module installed for kernel(s)` | `pacman -Q linux-headers linux-lts-headers` | install the missing headers; `sudo dkms autoinstall -k <ver>` |
| `flake.lock is N days old` | `dram doctor`, dram section | `dram update --full`; commit `flake.lock` when it works |
| `modules/ or flake changed after the last dram switch (generation N days old)` right after a push | `git -C ~/git/dotfiles log -1` is newer than `~/.local/state/dram/last-switch` | `dram switch`, which writes `last-switch` |
| `checkrebuild` names a package | `checkrebuild -v`; `pacman -Qi <pkg> \| grep Packager` | it is a `[dram]` package, since there is no AUR helper: on cabin `dram pkgs build <pkg> && dram pkgs publish`, then `bash bin/sync-dram-repo.sh` on the Mac, then `dram update` on each host; `lib32-mpg123` needed this on 2026-10-06 |

## 4. YubiKeys and secrets

| Symptom | Check | Fix |
|---|---|---|
| `sudo` says `Sorry, try again.` after the right password, with no touch prompt | `dram yubikey status` with a key plugged in; `dram doctor`, yubikeys section | plug a listed key in at this machine, and touch it when it blinks (`Please touch the FIDO authenticator.`). Over ssh on a desktop host this fails by design: do admin at its keyboard ([YubiKeys](../../security/identity/yubikeys.md), "Daily use") |
| `sudo`, ly or hyprlock takes the password and then waits | the key blinks, and a notification says it waits for a touch | touch it. Nothing plugged in: Ctrl+C (sudo), plug one in, try again |
| `dram doctor`: `second factor OFF for <user> on this host` | `grep "^$(id -un):" /etc/dram/u2f_mappings` prints nothing | at the machine, a listed key plugged in: `sudo bash system/yubikey-setup.sh` (a test touch, then on) |
| `dram doctor`: `pam_u2f line missing in: …` or `differs from system/pam-u2f.conf in: …` | `grep pam_u2f /etc/pam.d/sudo /etc/pam.d/login /etc/pam.d/polkit-1` | `sudo bash system/yubikey-setup.sh`; when a `sudo` or `pambase` update left a `.pacnew`, merge it first (§3, `dram pacnew`) |
| `ssh <host>` asks for a password or ends in `Permission denied (publickey)` with the key plugged in | `ssh -v <host> 2>&1 \| grep -E 'Offering\|sk-'`; on the host, `dram doctor`: `sshd accepts the YubiKeys' SSH keys` | `dram yubikey ssh` (the handles `~/.ssh/id_ed25519_sk*`, the FIDO2 PIN and a touch); on the host `sudo bash system/harden.sh` when its keys file differs from `keys/ssh.pub` |
| `git commit` fails: `signing failed`, or `No such file or directory` for `id_ed25519_sk` | `ls -l ~/.ssh/id_ed25519_sk*`; `git config --get user.signingkey` | plug the key in and touch it; `dram yubikey ssh` restores the handles; `dram yubikey use spare` while the primary is away |
| The FIDO2 PIN was refused, and now the key does not answer | `ykman fido info` (its PIN line) | three wrong in a row: unplug it and plug it in again. Eight: the PIN is blocked, and `ykman fido reset` wipes that key's FIDO2 credentials (SSH, pam-u2f, lantern's slot); then [YubiKeys](../../security/identity/yubikeys.md), "A key is lost", for it, and enrol it again under a new label |
| sops with a YubiKey stops at the PIN; the PIV PIN is blocked | `ykman piv info` (PIN tries) | `ykman piv access unblock-pin` with the PUK from Proton Pass. PUK blocked too: `ykman piv reset` loses that key's age identity; encrypt `secrets/pj.yaml` again with the other key (chapter 8) |
| Both keys lost: no sudo on any desktop host | none | [YubiKeys](../../security/identity/yubikeys.md), "[Both keys lost](../../security/identity/yubikeys.md#both-keys-lost)": from the ISO, empty `/etc/dram/u2f_mappings` |
| `sops`: `Failed to get the data key required to decrypt the SOPS file` | this host's age key is not a recipient yet: `age-keygen -y ~/.config/sops/age/keys.txt` against `.sops.yaml` | chapter 8, "Adding a host"; meanwhile `SOPS_AGE_KEY_FILE=~/.config/sops/age/yubikey-primary.txt sops …` decrypts with a key |
| `sops-nix.service result: failed` | `journalctl --user -u sops-nix`; `ls -l ~/.config/sops/age/keys.txt` (0600) | key missing: `bash system/secrets-bootstrap.sh`; key not a recipient: the row above, then `dram switch` |
| `dram doctor`: `host-to-host backups are paused until the NAS (decisions/0014): no borgmatic config on this host` | none | information, not a fault (chapter 5). The Borg rows come back with the NAS ([Backups](../../operations/backups/README.md)) |
| `dram doctor`: `the newest backup of <source> in /backup/cabin is <n> days old`, or `/backup is not mounted` | `systemctl status btrbk.service`, `journalctl -u btrbk.service -n 50`, `lsblk -f` | a dead or unplugged backup disk: reseat it, `sudo mount /backup`; then `sudo btrbk -v run` (chapter 5 §4) |

## 5. Network

| Symptom | Check | Fix |
|---|---|---|
| `reflector` fails while `checkupdates` works | `curl -sI --max-time 5 https://archlinux.org \| head -1` gets no reply from the LAN, and the mirrors answer | nothing to fix for updates: they work, and reflector's saved mirror list stays valid. Only `archlinux.org` and `www` (209.126.35.79) fail: TCP connects, then the server closes the connection after the TLS hello. aur, wiki, security, gitlab, WKD and the mirrors work, so `arch-audit` (security.archlinux.org) and `pacman-key` are not affected. The likely cause is an Arch-side block on the home WAN address (diagnosed 2026-10-10); the test that settles it is in [Security](../../security/README.md#archlinuxorg-from-the-home-lan) |
| `ssh <user>@<host>` drops with `Connection closed by remote host` once, and works on the next try | `journalctl -u sshd -n 20` on the host shows nothing that lasts | transient: try again. Every time: `sudo nft list ruleset \| grep 'dport 22'` shows the LAN rule |
| Locked out over ssh after `harden.sh` | from the console: `cat /etc/dram/lan.nft` against `ip -4 route \| grep -w src` | write the right subnet: `sudo sed -i 's#^define LAN = .*#define LAN = <subnet>#' /etc/dram/lan.nft`, then `sudo systemctl restart nftables`; `harden.sh` wrote that file once from the subnet it found, and keeps it on later runs unless `DRAM_LAN=<cidr>` is set |
| `Permission denied (publickey)` from a new machine | sshd takes keys only (`dram doctor --supply`: `sshd: PasswordAuthentication no`) | a YubiKey needs no host change: `ssh-keygen -K` on the new machine (OpenSSH 8.2+ with libfido2) loads the handles every host already accepts. Else append the machine's public key as a plain line to `~/.ssh/authorized_keys` on the host, from a machine that already has access |
| No Wi-Fi | `nmcli device`; `journalctl -b -u NetworkManager -u wpa_supplicant` (headless hosts: `systemctl is-active iwd`, `iwctl station list`) | [NetworkManager](../../security/network/networkmanager.md); a desktop still on networkd: `sudo bash system/network-setup.sh` at the machine |
| VPN up, but nothing reachable | `sudo wg` shows no `latest handshake` | the client `.conf` is stale, or the gateway's WAN name changed: export it again from UniFi to `/etc/wireguard/home.conf` ([VPN](../../security/network/vpn.md)) |

Read the Arch news before a big update from another network, such as a phone's hotspot, and not over the VPN, which leaves through the same home address.
`dram update` has no news step for that reason, paru and its `NewsOnUpgrade` are gone, and `informant` is not installed.

## 6. Packages and `[dram]`

| Symptom | Check | Fix |
|---|---|---|
| At login, the note `Plugins skipped, Hyprland is <X>: … built for <Y> - rebuild with dram pkgs build`; `dram doctor`: `plugin package X is built for hyprland A, hyprland is B`, or `Arch has hyprland C; plugin package X is built for A` | `pacman -Q hyprland`; `cat /usr/share/dram/hyprland-plugins/<pkg>.built-for` | on cabin, `dram pkgs build hyprland-plugin-hyprtasking hyprland-plugin-hyprfocus && dram pkgs publish`; on the Mac, `bash bin/sync-dram-repo.sh`; on each host, `dram update`, then log out and in. The bump itself is [Packaging](../../toolchain/packaging/README.md) §9. Until the next login the running Hyprland keeps the plugins it loaded |
| A red `Failed to load plugin` note, with the stamp matching | Arch rebuilt the same Hyprland against a newer hypr library, and the plugin's own check refuses it | raise the plugin's `pkgrel` and build again ([Packaging](../../toolchain/packaging/README.md) §9) |
| `[dram]` package: `signature from "pj dram packages" is unknown trust` or `marginal trust`, also right after a new key | `dram doctor --supply` (`[dram] SigLevel`, `database is signed`); `pacman -Sl dram \| wc -l` | `sudo bash system/pacman-dram-repo.sh`, which is safe to repeat: it imports and locally signs `keys/dram-repo.asc`, drops an older dram key and writes the stanza; then `dram update` |
| `pacman-dram-repo.sh`: `keys/dram-repo.asc fingerprint X != expected Y — refusing to lsign an unknown key` | the key and its pin travel in one commit (`dram pkgs key --new`): `git log -1 --format=%h -- keys/dram-repo.asc system/pacman-dram-repo.sh` here and on the builder | bring the builder's commit here (to the Mac, a release, `dram update`), then run it again |
| `dram pkgs build`: `no signing key in ~/.config/dram/gpgkey` | `gpg --list-secret-keys` | a fresh builder: `dram pkgs key --new` (chapter 7, "`[dram]` from scratch"); a kept key: `gpg --import` its export, and its fingerprint into that file |
| `dram pkgs build`: `gpg: signing failed: Timeout`, then `[x] signing <file> failed` | the passphrase window (pinentry) opened where nobody saw it | run the build again and answer the pop-up on cabin's screen; over ssh, `export GPG_TTY=$(tty)` first, so the prompt comes to this terminal |
| `pacman -Sy` fails on `dram.db` (`failed to synchronize all databases`) | `ls /var/lib/dram-repo/dram.db /var/lib/dram-repo/dram.db.sig` | `bash bin/sync-dram-repo.sh` on the Mac carries cabin's `/srv/dram` over; `sudo bash system/pacman-dram-repo.sh` adds the `Include` only once the database exists |
| `[dram] repo has N package(s), pkgbuilds/manifest.txt lists M` | `dram pkgs list \| wc -l` | on cabin `dram pkgs build && dram pkgs publish`; then `bash bin/sync-dram-repo.sh` on the Mac |
| `unaccounted foreign package: X` | `pacman -Qi X` (`Packager`, install date) | vendor it into `pkgbuilds/` ([Packaging](../../toolchain/packaging/README.md) §7), or `sudo pacman -Rns X` |
| `[i] listed but not installed here: …` | none | information: declared for another host, such as a role package on a host without that role |
| `N package(s) with altered files outside /etc` | `pacman -Qkk <pkg>`; `pacman -Qo <file>` | compare with the cached package and reinstall, per [Integrity](../../security/software-supply/integrity.md), "Reacting to an altered file" |
| `N orphaned package(s)` | `pacman -Qqdt` | `sudo pacman -Rns $(pacman -Qqdt)`; `dram update` asks the same question |
| `dram pkgs check` refuses a package name | the name exists in an official repo (`pacman -Si <name>`) | `[dram]` sits above `[core]` and would shadow it without a word; list it in `pkgbuilds/OVERRIDES` only on purpose |
| `maintenance not installed: …` or `pacman.conf is missing …` | `dram doctor`, pacman section | `sudo bash system/maintenance.sh --dry-run`, then without the flag |

## Done when

- [ ] `dram doctor`, `dram doctor --boot` and `dram doctor --supply` show only the noise this chapter lists
- [ ] the fix applied is the one the doctor's line named, and that line is `[ok]` on the next run
- [ ] each `.bak-<stamp>` restored from is noted, and `sudo mkinitcpio -P` ran when it was a mkinitcpio file or `/etc/kernel/cmdline`
- [ ] a boot-level fix was followed by a reboot through the normal Arch Linux entry, not only the fallback or a snapshot

## Background

The depth behind the rows: [Boot chain](../../platforms/arch/boot-chain.md) for rEFInd, the splash and each way around a layer; [YubiKeys](../../security/identity/yubikeys.md); [System hooks](../../platforms/arch/system-hooks.md); [Integrity](../../security/software-supply/integrity.md) for every `supply` line; [Secrets](../../security/identity/secrets.md); [Packaging](../../toolchain/packaging/README.md).
The words this page uses in the repo's own sense, such as build, release and checkpoint, are in the [glossary](../../glossary.md).

Decided in [0011](../../../decisions/0011-disk-boot-secure-boot-snapshots.md) (the disk, systemd-boot, Secure Boot, the snapshots).
