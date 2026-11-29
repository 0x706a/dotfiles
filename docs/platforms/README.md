# Platforms

[Docs](../README.md) › Platforms

The operating systems this repo installs and keeps in step, and the machines it runs on.
Read it to find a machine, its login and its state, and the page that installs or keeps it.
Arch Linux runs on the machines themselves, and the Mac is where I edit and release.
Arch is the primary OS.
Another system on a machine would boot from its own firmware entry and leave Arch's boot order alone.

| Topic | Covers |
|---|---|
| [Arch Linux](#arch-linux) | the disk installer and first-boot bootstrap, cabin's four disks, roles and package lists, the system hooks `dram apply` runs, the boot chain, the host records |
| [macOS](macos/README.md) | lodge, the Mac where I edit, check and release |

Windows, the WSL clone and the bench OSes have no page any more; their decisions keep those names as their topic ([the index](../../decisions/README.md)).
Windows 11 was rendered from the same flake, with an Arch clone in WSL 2 on each Windows PC, until Windows left cabin on 2026-11-28 ([D222](../../decisions/log.md#d222)): the tag `windows-final` keeps that work, and a Windows PC managed here again starts from it.

## The fleet

The names are warm cabin things: a cabin, a campfire, a lantern, a thermos, a lodge.
A machine this repo manages has a host file, and its login is that file's `dram.user`.

| Name | Machine | OS | Login | Job | State (2026-11-28) |
|---|---|---|---|---|---|
| cabin | desktop: MSI B550 (MS-7C56), Ryzen 9 5950X, RTX 3080 Ti; two 2 TB NVMe disks, a 2 TB and a 1 TB SATA SSD | Arch on all four disks: the NVMe pair for the system, data and work pools, the 2 TB SSD for backups, the 1 TB SSD for bulk storage ([Disks](arch/disks.md)) | pj | every role but the opt-in ml-cuda; builds the `[dram]` package repo; backs itself up nightly | Arch reinstalled from a blank disk on 2026-10-11; the SATA SSDs, Windows' disk among them, joined Arch on 2026-11-28 |
| lantern | travel laptop, Intel TigerLake (it was called panasonic) | Arch (LUKS2 + TPM2) | ranger | desktop, gaming, dump-kit, re-lab, sysadmin, dev, college, office, chat, telephony | waiting for its reinstall; `inventory/lantern/` still holds the old install's records |
| thermos | Lenovo ThinkPad L14 Gen 1 AMD, travel | Windows 11 | pj | the travel Windows PC | not managed here since 2026-11-28 (tag `windows-final`) |
| lodge | MacBook Pro | macOS | pj | edits, checks and releases this repo; runs the VM tests | Homebrew declared (`packages/brew/Brewfile`) since 2026-11-28; its user layer `pj@lodge` waits for Nix after macOS 27 |
| campfire | the recorder: 32 GB RAM, RTX 3060, a capture card | Arch | pj | records what cabin shows | not installed yet |
| smores (proposed) | Steam Deck | SteamOS | deck | as much of SteamOS as Home Manager can declare | much later |

Spare names for the next machines: kindling, ember, flannel, quilt, cocoa.
Each Arch host's hardware, disks and quirks are in its README: [cabin](../../inventory/cabin/README.md), [lantern](../../inventory/lantern/README.md), [campfire](../../inventory/campfire/README.md).
What `dram harvest` writes into those directories is in [inventory/README.md](../../inventory/README.md).

## Rules

- Arch owns the boot order.
  rEFInd goes back to the front of the boot order at every boot of Arch, since the MSI firmware reorders it when drives come or go ([Boot chain](arch/boot-chain.md#refind-in-front)).
  `dram doctor --boot` warns when neither rEFInd nor systemd-boot is first.
- A host is a host file with its roles on one line, and its hardware is detected ([decision 0009](../../decisions/0009-roles-and-host-shape.md)).
  `bin/check.sh` §11 fails a host file without `hostName`, `roles`, `isLaptop` and `gpu`, and a desktop host without its name in `system/boot-screens/host-marks/`; §2 fails a host file without its `inventory/<host>/` directory.
- The Mac edits, checks and releases.
  The hosts apply what a release brings: `dram update` on each host ([decision 0001](../../decisions/0001-approach.md)).
  The only configuration the Mac applies is its own user layer, `pj@lodge`, through `bin/mac-switch.sh`, which refuses on any machine whose name has no file in `modules/macs/` ([decision 0030](../../decisions/0030-mac-user-layer.md)).
  A Mac's file stays out of `modules/hosts/`, so no release or push ever treats it as a host.

## Arch Linux

Arch is the primary OS on cabin and lantern, and on campfire once it is installed.
These pages install it from a blank disk, decide which packages each host gets, converge the system layer with `dram apply`, and cover the boot chain from the firmware to the greeter.

| Part | What it does | Code | Copy alone |
|---|---|---|---|
| [Install](arch/install.md) | puts Arch on a blank disk from the ISO, then bootstraps it into a dram host at first boot | `install/arch-install.sh`, `install/bootstrap.sh`, `install/presets/`, `install/lib/` | yes, after changing the user, time zone and mirrors ([install/README.md](../../install/README.md)) |
| [Disks](arch/disks.md) | cabin's four disks: the pools on the NVMe pair, the SATA SSDs for backups and bulk storage, their fstab lines, and laying a SATA disk out again | `system/disks-setup.sh`, `system/sata-disk.sh` | yes, after changing the labels and mount points ([system/README.md](../../system/README.md)) |
| [Roles](arch/roles.md) | turns a host file and the detected hardware into the package lists the host installs | `modules/hosts/`, `install/lib/roles.sh`, `packages/*.txt`, `packages/roles/*.txt` | yes, with your own lists ([packages/README.md](../../packages/README.md)) |
| [System hooks](arch/system-hooks.md) | what `dram apply` converges beside the packages: the role scripts, files in `/etc`, enabled units, pacman hooks and timers | `system/apply-hooks.tsv`, `system/files.tsv`, `system/units.tsv`, `system/maintenance.sh`, `system/pacman-hooks/` | `maintenance.sh` does; the tables need `dram` ([system/README.md](../../system/README.md)) |
| [Boot chain](arch/boot-chain.md) | rEFInd in front of signed UKIs, the Plymouth splash, the ly greeter, snapshots with their own boot entries | `system/boot-screens-setup.sh` and the scripts it runs, `system/snapshots-setup.sh`, `system/dram-snapshot.sh`, `system/uki-presets.sh` | yes, on the UKI layout the installer makes |

`install/arch-install.sh` writes the disk layout, a UKI booted by systemd-boot, the user and the host file with its roles.
At first boot `install/bootstrap.sh` runs `dram apply`, which reads the roles through `install/lib/roles.sh`, installs each list the host takes, then runs the role hooks of `system/apply-hooks.tsv` from top to bottom.
Two of those hooks build the boot chain: `system/snapshots-setup.sh` turns on snapshots and their boot entries, and `system/boot-screens-setup.sh` puts rEFInd, the splash and the greeter in place once Secure Boot is set up.
The Secure Boot, TPM2 and YubiKey hooks between them belong to [Boot trust](../security/README.md#boot-trust) and [Identity](../security/README.md#identity).

- A new machine, or a reinstall: [handbook chapter 1](../records/handbook/01-install.md).
- The first login on it: [chapter 2](../records/handbook/02-first-login.md).
- What runs on its own, and what I run weekly: [chapter 3](../records/handbook/03-cadence.md).
- Updates, releases and rolling back the user layer or the system: [chapter 4](../records/handbook/04-update-version-rollback.md).
- Adding or removing a package: [chapter 7](../records/handbook/07-packages.md).
- A host that won't boot or log in: [chapter 11](../records/handbook/11-troubleshooting.md).

### The layer boundary

Home Manager owns `~/.config` and my command-line tools, pinned by `flake.lock`.
It doesn't own the kernel, the bootloader, the ESP, the initramfs or pacman packages, and on Arch it can't.
Those are package lists and idempotent scripts in `packages/` and `system/`, and `dram apply` converges them.
[Decision 0001](../../decisions/0001-approach.md) explains the split, and [decision 0008](../../decisions/0008-system-layer-converge.md) the converge.
A declarative system layer would mean NixOS.

### The user layer

`flake.nix` builds one Home Manager configuration per file in `modules/hosts/`, named `<user>@<host>` ([decision 0006](../../decisions/0006-flake-layout.md)).
A host file sets flags only: its name, login, roles, GPU vendor and whether it is a laptop.
`modules/laptop.nix` and `modules/gpu.nix` turn the flags into configuration, so no setting is copied between host files ([decision 0004](../../decisions/0004-module-split.md)).
Every module, its job and the page that documents it are listed in [modules/README.md](../../modules/README.md).

## Decisions

| Record | Decision |
|---|---|
| [0001](../../decisions/0001-approach.md) | Documented manifests on Arch, not a NixOS rebuild |
| [0004](../../decisions/0004-module-split.md) | Host flags over per-host copies; one module per concern |
| [0006](../../decisions/0006-flake-layout.md) | Hosts come from the directory; outputs per system; lints as checks |
| [0008](../../decisions/0008-system-layer-converge.md) | `dram apply` converges the system layer |
| [0009](../../decisions/0009-roles-and-host-shape.md) | A host is a hostname, detected hardware and a list of roles |
| [0010](../../decisions/0010-install-path.md) | Install with this repo's own pacstrap script, not archinstall |
| [0011](../../decisions/0011-disk-boot-secure-boot-snapshots.md) | btrfs and snapper, systemd-boot with signed UKIs, Secure Boot with sbctl |
| [0017](../../decisions/0017-cabin-bench-layout.md) | cabin is the bench: one operating system per disk |
| [0018](../../decisions/0018-one-flake-every-machine.md) | One flake for every machine, later |
| [0020](../../decisions/0020-windows-from-the-flake.md) | Windows from the flake |
| [0021](../../decisions/0021-wsl-clone.md) | Arch in WSL 2: a clone of the user layer and the command-line roles |
| [0029](../../decisions/0029-cabin-four-disks.md) | cabin is Arch on four disks: the SATA SSDs back up and hold bulk |
| [0030](../../decisions/0030-mac-user-layer.md) | The Mac takes the hosts' terminal through Home Manager alone, after macOS 27 |
| [D67](../../decisions/log.md#d67) | every OS keeps rEFInd first in the boot order, and Arch owns the firmware's boot variables |

0017, 0020 and 0021 are superseded, and [the index](../../decisions/README.md) gives each record's status.
The smaller decisions behind each topic are rows of the [decision log](../../decisions/log.md).
