# 1. Install

[Docs](../../README.md) › [Handbook](README.md) › Install

From the Arch ISO to a working host: systemd-boot and a signed kernel image (UKI), btrfs with snapshots you can boot, Secure Boot with my keys and Microsoft's, the roles' packages, and Hyprland behind ly.
Use it for a new machine and for a reinstall under the same name.
The same steps install any machine; where cabin, lantern or campfire differ, the step says so.

## Before you start

- The Mac (lodge) with this repo on `master`, a clean tree, and `bash bin/check.sh` green.
  A new host follows `master`'s release tags from its first `dram update` (chapter 4), so install from `master` after the newest release: a host installed from any other branch is moved back to the newest tag by that first update.
- A USB stick of 2 GB or more; everything on it is erased.
- Ethernet, or the Wi-Fi name and password.
- From Proton Pass: the login password for the new host, and for the laptop and admin presets a long LUKS passphrase, which the TPM PIN replaces day to day (§8).
- The host file.
  `modules/hosts/<name>.nix` exists for cabin (login `pj`), lantern (`ranger`) and campfire (`pj`): roles, login, LAN address.
  For a machine without one, the installer writes it from `--roles`, and chapter 2 commits it.
- Which disks to wipe.
  The installer wipes only `--disk`, and for cabin the `--work-disk`; it lists every disk first, refuses any disk that holds Windows, and asks you to type the disk's serial number.
  Everything else is untouched.
- For a reinstall: the copy you keep, on the Mac, before the old system goes (chapter 5 §3, chapter 10 §1).

## 1. The ISO on a USB stick, on the Mac

1. Download the ISO that `install/iso.pin` names; it checks the sha256 and Arch's release signature (Pierre Schmitz's key).
   ```sh
   cd ~/git/dotfiles
   bash install/get-iso.sh
   # prints: OK /Users/pj/vm-bench/iso/archlinux-2026.10.01-x86_64.iso (sha256 + signature by 3E80CA1A8B89F69CBA57D98A76A5EF9054449A5C)
   ```
2. Find the stick: `diskutil list external` shows only removable disks.
   Check the size twice.
   ```sh
   diskutil list external                     # the stick is /dev/diskN
   ```
3. Unmount it.
   ```sh
   diskutil unmountDisk /dev/diskN
   ```
4. Write the ISO.
   **Never** give `dd` a disk you have not just checked in step 2: it destroys whatever disk it is given.
   ```sh
   sudo dd if=$HOME/vm-bench/iso/archlinux-2026.10.01-x86_64.iso of=/dev/rdiskN bs=4m status=progress
   ```
5. Eject it.
   ```sh
   diskutil eject /dev/diskN
   ```

## 2. Firmware settings, on the machine

Enter setup, with Del or F2 on most boards:

| Setting | Value | Why |
|---|---|---|
| Boot mode | UEFI only: CSM or Legacy off | systemd-boot and the UKIs are UEFI programs |
| Fast Boot | off | otherwise the USB stick and the boot menu are skipped |
| Secure Boot | Setup Mode: mode Custom, then delete or clear the Platform Key; the menu names vary | the unsigned ISO boots, and §8 enrolls my keys plus Microsoft's |
| TPM | on: fTPM on AMD, PTT on Intel | the laptop's disk unlock |

On MSI boards (cabin), the Secure Boot page is Settings, Security, Secure Boot:

1. Set the mode to Custom.
2. In Key Management, set Provision Factory Defaults to Disabled first, or the board puts its keys back at the next reboot.
3. Delete All Secure Boot Variables.
4. Set Secure Boot Preset to Maximum Security, a dropdown on the same page; older MSI firmware calls it Image Execution Policy, with Removable and Fixed Media set to Deny Execute.
   MSI's default, "Hardware/OS Compatibility", runs unsigned code anyway, and §8 proves it is off.

Save, and boot the stick's UEFI entry from the one-time boot menu: F12 on most boards, F11 on MSI.

cabin's two SATA SSDs, `dram-backup` and `dram-bulk`, are Arch's too, but the installer is never given them, so they keep the backups and the bulk storage across a reinstall.
A new one is laid out from Arch afterwards with `system/sata-disk.sh` ([Disks](../../platforms/arch/disks.md)).

## 3. Boot the ISO and get online

Pick Arch Linux install medium (x86_64, UEFI); a root shell appears.

```sh
cat /sys/firmware/efi/fw_platform_size     # prints: 64 — booted in UEFI mode
iwctl station wlan0 connect "<SSID>"       # Wi-Fi only (iwctl device list for the name); Ethernet needs nothing
ping -c 1 geo.mirror.pkgbuild.com          # prints: 1 packets transmitted, 1 received
```

To type the long commands below from the Mac instead: `passwd` sets a throwaway root password for this live system, `ip -4 addr` shows its address, then `ssh root@<address>` on the Mac.

## 4. The repo into the ISO

1. On the Mac, on `master` with a clean tree, serve the clone.
   ```sh
   bash bin/serve-clone.sh
   # Serving master at <sha> with <n> tag(s)
   #   sha256 <64 hex>
   # In the Arch ISO (as root):
   #   curl -fO http://<the Mac's address>:8000/dotfiles.tar
   #   sha256sum dotfiles.tar             # must print <64 hex>
   #   mkdir /root/dotfiles && tar -xf dotfiles.tar -C /root/dotfiles
   # Ctrl-C here when the download is done.
   ```
   If macOS asks whether python3 may accept incoming connections, allow it.
2. In the ISO, type the three printed lines.
   The sha256 must match what the Mac printed: it proves the download is the tar the Mac made, a clone of `master` with its release tags, sent as a tar since the ISO has no git.
3. On the Mac, Ctrl-C once the download is done.

Without a network between them: `bash bin/serve-clone.sh --out /Volumes/<STICK>/dotfiles.tar` on the Mac, then in the ISO `mkdir /media && mount /dev/disk/by-label/<STICK> /media` and the two lines it printed (`sha256sum`, `tar -xf`).

## 5. Pick the preset and the disks

| Preset | For | Layout |
|---|---|---|
| `bench` | cabin | NVMe 1 (`--disk`): ESP 4 GiB, btrfs system pool 512 GiB, btrfs data pool on the rest (games, the emulation tree, recordings); NVMe 2 (`--work-disk`): one btrfs work pool (VMs, ML, containers, scratch). No disk encryption |
| `desktop` | campfire and other one-disk desktops | ESP 4 GiB, system pool 256 GiB, data pool on the rest. No disk encryption |
| `laptop` | lantern | ESP 4 GiB, LUKS2 and one btrfs pool, a swapfile the size of RAM for hibernation |
| `admin` | headless homelab boxes | ESP 2 GiB, LUKS2 and one btrfs pool, zram swap |

`vm-test` is the QEMU test's.
Find the disks by their stable names:

```sh
lsblk -do NAME,SIZE,MODEL,SERIAL,TRAN      # what is in the machine
ls -l /dev/disk/by-id/ | grep -v part       # the names to type: nvme-<model>_<serial>, ata-…
```

## 6. Dry run, then install

Do not run the real install until the dry run's disk lines name only the disks you mean to wipe: everything on a `WILL BE WIPED:` disk is gone.

1. Dry run.
   ```sh
   cd /root/dotfiles
   bash install/arch-install.sh --preset <preset> --disk /dev/disk/by-id/<disk> --hostname <name> --dry-run
   ```
   It prints the preset, every disk with `WILL BE WIPED:` or `not touched:` beside it, and every command it would run as `[dry-run] …`.
   Read the disk lines.
2. Install, for the machine at hand.
   ```sh
   # cabin — two NVMe; the SATA disks (dram-backup, dram-bulk) are not touched
   bash install/arch-install.sh --preset bench --hostname cabin \
     --disk /dev/disk/by-id/nvme-<NVMe 1> --work-disk /dev/disk/by-id/nvme-<NVMe 2>
   # lantern — its login is ranger (modules/hosts/lantern.nix)
   bash install/arch-install.sh --preset laptop --hostname lantern --user ranger --disk /dev/disk/by-id/nvme-<disk>
   # campfire
   bash install/arch-install.sh --preset desktop --hostname campfire --disk /dev/disk/by-id/nvme-<disk>
   # a machine with no host file yet: its roles, space separated (asked when omitted)
   bash install/arch-install.sh --preset desktop --hostname <name> --roles "desktop dev" --disk /dev/disk/by-id/<disk>
   ```
   It asks, in order: the serial of each disk it wipes, typed exactly; the LUKS passphrase twice (laptop and admin); and the login password twice.
3. Reboot, and pull the stick when the screen goes dark.
   ```sh
   reboot
   ```

It worked when the run ends with `###### Done — <name> is installed on <disk>` and the next steps (output of the bench preset in the QEMU test, 2026-10-11):

```text
###### 0) Preflight — preset bench: bench: NVMe 1 = ESP 4 GiB + system 512 GiB + data pool; NVMe 2 = work pool; no LUKS
  Disks on this machine:
    /dev/vda   40G  VMTEST1 virtio
    /dev/vdb   20G  VMWORK1 virtio
  WILL BE WIPED:  /dev/vda (system + data)
  WILL BE WIPED:  /dev/vdb (work pool)
###### 1) Partitions on /dev/vda
###### 3) Filesystems and subvolumes (decisions/0011)
###### 3b) Work pool on /dev/vdb
###### 4) Base system (pacstrap; the roles come later through dram apply)
###### 5) Configure the new system
###### 6) This repo and the host file
###### Done — vmtest is installed on /dev/vda
  Next: reboot, log in as pj, then:
    cd ~/git/dotfiles && bash install/bootstrap.sh
```

A refusal ends with a `**` line and changes nothing that is not already done: `holds Windows … refusing` (the wrong disk), `serial not typed — nothing was changed`, `the mirrors are unreachable` (the network).
There is no undo once a disk is wiped: run the installer again from §6, or restore from the copies you kept.

What it wrote: the ESP at `/efi` with systemd-boot and the UKI, the btrfs subvolumes, `/etc/dram/install-facts.env` (what the first boot reads), this repo at `~/git/dotfiles` (the host has no git remote; the Mac pushes to it), the user in `wheel` with root locked, and systemd-networkd and iwd with the Wi-Fi the ISO knew.

## 7. First boot: bootstrap

systemd-boot shows Arch Linux for three seconds; snapshot entries join it later.
On the laptop presets the disk asks for the LUKS passphrase.
Log in on the console as the user.

1. Let the Mac in, first: `harden.sh` turns sshd to keys only and refuses while no key is there.
   On the new host:
   ```sh
   sudo systemctl enable --now sshd
   ip -4 addr | grep inet                      # its address (cabin and lantern have UniFi reservations)
   ```
   On the Mac, for a reinstalled host, forget its old host key, then copy the Mac's key over, with the password once (`ranger@` for lantern):
   ```sh
   ssh-keygen -R <address>
   ssh-copy-id -i ~/.ssh/id_ed25519.pub pj@<address>
   ```
2. Dry run the bootstrap; it prints each phase as `[dry-run]` lines, then `(dry run: nothing was changed)`.
   ```sh
   cd ~/git/dotfiles
   bash install/bootstrap.sh --dry-run
   ```
3. Run it, and answer as the tables below say.
   ```sh
   bash install/bootstrap.sh
   ```
4. Start a login shell, check, and reboot.
   ```sh
   exec bash -l
   command -v dram                             # prints: /home/<user>/.local/bin/dram
   dram doctor --brief                         # warnings only; Secure Boot and [dram] warnings are expected now
   sudo reboot
   ```

| Phase | What it does | What to answer |
|---|---|---|
| 0 Hardware | CPU, GPU, form factor, `Boot: systemd-boot (from /etc/dram/install-facts.env)`, the roles from the host file, the package files | `y` to "Use this detection?" |
| 1 Packages | enables `[multilib]`, one `pacman -Syu`, then `dram apply` (chapter 7): the roles' packages, the units, the role hooks | `y` to the install; for each `ask` hook, see below |
| 2 `[dram]` | the signed package repo; on a fresh fleet it comes from cabin: on cabin, chapter 7 ("`[dram]` from scratch") builds it after this bootstrap, and on the others `bin/sync-dram-repo.sh` on the Mac. Until then it prints `[dram] not synced on this host yet`; go on | none |
| 3 Nix and Home Manager | the pinned, sha256-checked Nix installer, then the user layer for `<user>@<name>`; the first build takes 10 to 30 minutes | none |
| 4 Greeter | ly on tty2, one Hyprland session, `system/maintenance.sh` (hooks, timers) | none |
| 5 Early KMS | the GPU's kernel modules into the initramfs, the UKIs built again | none |
| 6 Hardening | `system/harden.sh` again, since `dram apply` already asked | `n` if you answered `y` in phase 1 |

The `ask` hooks of `dram apply` each ask "Run it?":

| Hook | Answer |
|---|---|
| `system/harden.sh` | `y`, on the home network. The firewall allows ssh only from the LAN, which it writes once to `/etc/dram/lan.nft` from the subnet it finds (or `DRAM_LAN=<cidr>`); run elsewhere, it would lock ssh from home out at the next boot |
| `system/secureboot-setup.sh` | `y`: it makes the keys and signs systemd-boot and the UKIs; it enrolls only in Setup Mode, where it asks you to type `microsoft` (§8) |
| `system/tpm2-enroll.sh`, `system/fido2-enroll.sh` (laptop) | `n` now: after Secure Boot is on (§8) and the YubiKeys are enrolled (chapter 2) |
| `system/yubikey-setup.sh` (desktop) | `y` is harmless: with no YubiKey listed it asks for nothing, and chapter 2 switches it on |
| `system/boot-screens-setup.sh` (desktop) | `y`: ly in the house palette, one Hyprland session |
| `system/dram-builder-setup.sh` (cabin) | `y`: the clean build chroot and `/srv/dram` (chapter 7, "`[dram]` from scratch") |
| `system/recording-setup.sh` (campfire) | `y`: the firewall opening for OBS from cabin |

`dram apply` also reports the `[dram]` names it could not install yet (Gaming Mode, VSCodium, …); they come with the repo in phase 2.

It worked when ly shows the host's name and its session, Hyprland, or with the gaming role's `[dram]` packages, Desktop and Gaming Mode ([Gaming](../../toolchain/profiles/gaming.md)), and logs you in.
Each phase is safe to run again: `bash install/bootstrap.sh --phase N` runs one.

## 8. Secure Boot, then the laptop's disk

Use it once per machine, after the bootstrap, with the firmware in Setup Mode; if it is not yet, do §2's Secure Boot steps now.

1. Enroll the keys; type `microsoft` when it asks.
   ```sh
   sudo bash ~/git/dotfiles/system/secureboot-setup.sh
   # ==> firmware is in Setup Mode: enroll our keys + Microsoft's (+ the firmware vendor's when it has a default db)
   #     Enroll now? Type 'microsoft' to confirm Microsoft's keys go in too: microsoft
   # Enrolled keys to the EFI variables!
   # [ok] enrolled. Reboot; the firmware enforces Secure Boot from now on (turn it on in setup if it does not)
   ```
   Microsoft's keys always go in: graphics cards' firmware is signed by Microsoft's UEFI CA, and cabin has no other graphics to fall back to.
2. Reboot, and set Secure Boot to Enabled in setup if it is not.
3. Check the state.
   ```sh
   sudo bootctl status | grep 'Secure Boot'    # prints: Secure Boot: enabled (user)
   sudo sbctl verify                           # every file under /efi: ✓ signed (the ESP is root-only)
   ```
4. Prove the firmware enforces it, both halves: "Enabled" is what the firmware reports, and cabin's MSI board ran unsigned images with it until the Secure Boot Preset was Maximum Security.
   For removable media, boot the Arch ISO stick's UEFI entry from the firmware's boot menu (F12, or F11 on MSI): it is refused ("image is unsigned" or a Secure Boot violation); then boot Arch normally.
   For fixed media, boot an unsigned loader on the ESP once:
   ```sh
   sudo bash ~/git/dotfiles/system/secureboot-test.sh --arm     # armed: Boot<n> runs once at the next boot
   sudo reboot                                                  # press Enter if the firmware reports an unsigned image
   sudo bash ~/git/dotfiles/system/secureboot-test.sh --check   # [ok] the firmware refused the unsigned image …
   ```
   `sbctl status` may still print `FQ0001` on an MSI board: sbctl infers that quirk from the board model and BIOS date and cannot read the setting, so the two tests above are the answer.
5. On the laptop, let the TPM and its PIN unlock the disk, with a recovery key beside them.
   ```sh
   sudo bash ~/git/dotfiles/system/tpm2-enroll.sh
   # ==> recovery key (shown once — store it in Proton Pass NOW)
   # ==> TPM2 + PIN, bound to PCR 7          — the new PIN, twice
   ```
   Store the recovery key in Proton Pass as it prints, before anything else.
6. Reboot: the disk asks "Please enter LUKS2 token PIN", the TPM PIN.
   Do not remove the passphrase slot until both the PIN and the recovery key have opened the disk once.
   The YubiKeys join in chapter 2 (`system/fido2-enroll.sh`).

It worked when `bootctl status` prints `Secure Boot: enabled (user)`, the ISO stick is refused, and `secureboot-test.sh --check` prints `[ok]`.
To undo it for one boot, turn Secure Boot off in the firmware, as chapter 11's repair from the ISO does; enrolling again needs Setup Mode (§2).

## 9. Verify

```sh
dram doctor                                 # every section; warnings name their fix
dram doctor --boot                          # plus the ESP and the boot entries
sudo snapper -c root list | tail -3         # pre/post pairs from the bootstrap's pacman runs
sudo ls /efi/EFI/Linux/                     # arch-linux.efi, arch-linux-fallback.efi, arch-snap-<n>.efi …
```

Expected now, not defects: the `[dram]` names reported missing until the repo is synced (chapter 7), the yubikeys section until chapter 2, `host-to-host backups are paused until the NAS`, and on cabin `no backup of home in /backup/cabin yet` until btrbk's first run (chapter 5 §4).

## Done when

- [ ] `sudo bootctl status` prints `Secure Boot: enabled (user)`; systemd-boot lists Arch Linux and snapshot entries
- [ ] ly logs you in to Hyprland
- [ ] `command -v dram` prints `~/.local/bin/dram` in a login shell
- [ ] `dram doctor` shows only the expected warnings above
- [ ] `dram apply --dry-run` prints `every declared package is installed` (after chapter 7 on a fresh fleet)
- [ ] the Mac reaches the host: `ssh <user>@<address> true` from the Mac exits 0
- [ ] laptop: the TPM PIN opens the disk, and the recovery key is in Proton Pass
- [ ] a machine that had no host file: `modules/hosts/<name>.nix` committed (chapter 2)

## Background

[Install](../../platforms/arch/install.md) has what the two scripts do, [Disks](../../platforms/arch/disks.md) cabin's four disks, and [Secure Boot](../../security/boot-trust/secure-boot.md) the keys and the firmware rules.

Decided in [0010](../../../decisions/0010-install-path.md) (the install script), [0011](../../../decisions/0011-disk-boot-secure-boot-snapshots.md) (the disk, the boot, Secure Boot, the snapshots), [0009](../../../decisions/0009-roles-and-host-shape.md) (roles) and [0029](../../../decisions/0029-cabin-four-disks.md) (cabin's four disks).
