# Platforms

[Organization](../README.md) › Platforms

The operating systems this repo installs and keeps in step.
Arch Linux runs on the machines themselves, and the Mac is where I edit and release.
Arch is the primary OS.
Every other system on a machine boots from its own firmware entry and leaves Arch's boot order alone.
Windows 11 was rendered from the same flake, with an Arch clone in WSL 2 on each Windows PC, until Windows left cabin on 2026-11-28: the tag `windows-final` keeps that work, and a Windows PC managed here again starts from it ([D222](../../decisions/log.md#d222)).

| Division | Covers |
|---|---|
| [Arch Linux](arch/README.md) | the disk installer and first-boot bootstrap, cabin's four disks, roles and package lists, the system hooks `dram apply` runs, the boot chain, the host records |
| [macOS](macos/README.md) | lodge, the Mac where I edit, check and release |

Windows, WSL clone and Bench OSes are retired divisions: they own no page any more and keep the decisions they made ([the index](../../decisions/README.md#by-division)).

## The fleet

The names are warm cabin things: a cabin, a campfire, a lantern, a thermos, a lodge.
A machine this repo manages has a host file, and its login is that file's `dram.user`.

| Name | Machine | OS | Login | Job | State (2026-11-28) |
|---|---|---|---|---|---|
| cabin | desktop: MSI B550 (MS-7C56), Ryzen 9 5950X, RTX 3080 Ti; two 2 TB NVMe disks, a 2 TB and a 1 TB SATA SSD | Arch on all four disks: the NVMe pair for the system, data and work pools, the 2 TB SSD for backups, the 1 TB SSD for bulk storage ([Disks](arch/disks.md)) | pj | every role but the opt-in ml-cuda; builds the `[dram]` package repo; backs itself up nightly | Arch reinstalled from a blank disk on 2026-10-11; the SATA SSDs, Windows' disk among them, joined Arch on 2026-11-28 |
| lantern | travel laptop, Intel TigerLake (it was called panasonic) | Arch (LUKS2 + TPM2) | ranger | desktop, gaming, dump-kit, re-lab, sysadmin, dev, office, telephony | waiting for its reinstall; `inventory/lantern/` still holds the old install's records |
| thermos | Lenovo ThinkPad L14 Gen 1 AMD, travel | Windows 11 | pj | the travel Windows PC | not managed here since 2026-11-28 (tag `windows-final`) |
| lodge | MacBook Pro | macOS | pj | edits, checks and releases this repo; runs the VM tests | Homebrew declared (`packages/brew/Brewfile`) since 2026-11-28; its user layer `pj@lodge` waits for Nix after macOS 27 |
| campfire | the recorder: 32 GB RAM, RTX 3060, a capture card | Arch | pj | records what cabin shows | not installed yet |
| smores (proposed) | Steam Deck | SteamOS | deck | as much of SteamOS as Home Manager can declare | much later |

Spare names for the next machines: kindling, ember, flannel, quilt, cocoa.
Each Arch host's hardware, disks and quirks are in its README: [cabin](../../inventory/cabin/README.md), [lantern](../../inventory/lantern/README.md), [campfire](../../inventory/campfire/README.md).
What `dram harvest` writes into those directories is in [inventory/README.md](../../inventory/README.md).

## Rules

- Arch owns the boot order.
  rEFInd goes back to the front of the boot order at every boot of Arch ([decision log](../../decisions/log.md#d67)).
  `dram doctor --boot` warns when rEFInd is not first.
- A host is a host file with its roles on one line, and its hardware is detected ([decision 0009](../../decisions/0009-roles-and-host-shape.md)).
  `bin/check.sh` §11 fails a host file without `hostName`, `roles`, `isLaptop` and `gpu`, and a desktop host without its name in `system/boot-screens/host-marks/`; §2 fails a host file without its `inventory/<host>/` directory.
- The Mac edits, checks and releases.
  The hosts apply what a release brings: `dram update` on each host ([decision 0001](../../decisions/0001-approach.md)).
  The only configuration the Mac applies is its own user layer, `pj@lodge`, through `bin/mac-switch.sh`, which refuses on any machine whose name has no file in `modules/macs/` ([decision 0030](../../decisions/0030-mac-user-layer.md)).
  A Mac's file stays out of `modules/hosts/`, so no release or push ever treats it as a host.

## Decisions

| Record | Decision | Status |
|---|---|---|
| [0001](../../decisions/0001-approach.md) | Documented manifests on Arch, not a NixOS rebuild | accepted 2026-10-05 |
| [0004](../../decisions/0004-module-split.md) | Host flags over per-host copies; one module per concern | accepted 2026-10-06 |
| [0006](../../decisions/0006-flake-layout.md) | Hosts come from the directory; outputs per system; lints as checks | accepted 2026-10-06 |
| [0008](../../decisions/0008-system-layer-converge.md) | `dram apply` converges the system layer | accepted 2026-10-10 |
| [0009](../../decisions/0009-roles-and-host-shape.md) | A host is a hostname, detected hardware and a list of roles | accepted 2026-10-10 |
| [0010](../../decisions/0010-install-path.md) | Install with this repo's own pacstrap script, not archinstall | proposed; built 2026-10-11 |
| [0011](../../decisions/0011-disk-boot-secure-boot-snapshots.md) | btrfs and snapper, systemd-boot with signed UKIs, Secure Boot with sbctl | accepted 2026-10-11 |
| [0017](../../decisions/0017-cabin-bench-layout.md) | cabin is the bench: one operating system per disk | superseded by 0029 2026-11-28 |
| [0018](../../decisions/0018-one-flake-every-machine.md) | One flake for every machine, later | proposed 2026-10-11; amended 2026-11-28: Arch only, macOS perhaps later |
| [0020](../../decisions/0020-windows-from-the-flake.md) | Windows from the flake | superseded by [D222](../../decisions/log.md#d222) on 2026-11-28 |
| [0021](../../decisions/0021-wsl-clone.md) | Arch in WSL 2: a clone of the user layer and the command-line roles | superseded by [D222](../../decisions/log.md#d222) on 2026-11-28 |
| [0029](../../decisions/0029-cabin-four-disks.md) | cabin is Arch on four disks: the SATA SSDs back up and hold bulk | accepted 2026-11-28 |
| [0030](../../decisions/0030-mac-user-layer.md) | The Mac takes the hosts' terminal through Home Manager alone, after macOS 27 | accepted 2026-11-28 |

The smaller decisions behind each division are rows of the [decision log](../../decisions/log.md).

## Open

- lantern: the reinstall from this repo (2026-10-13).
- campfire: not installed (2026-10-13).
- lodge: nix-darwin, if [decision 0018](../../decisions/0018-one-flake-every-machine.md) is accepted.
