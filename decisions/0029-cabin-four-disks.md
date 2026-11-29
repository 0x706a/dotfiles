# 0029: cabin is Arch on four disks: the SATA SSDs back up and hold bulk

[Platforms › Arch Linux](../docs/platforms/arch/disks.md) · accepted 2026-11-28 · supersedes 0017 · amends 0014

cabin's two SATA SSDs join Arch: the 2 TB 870 EVO takes a nightly btrbk backup of what cannot be downloaded again, and the 1 TB MX500 holds bulk storage, while the test-OS bench moves to VMs; the cost is a backup in the same box, unencrypted, until the NAS adds one away from it.

## Context

[0017](0017-cabin-bench-layout.md) gave each operating system on cabin a disk of its own: Windows 11 the MX500, and Debian, Fedora and NixOS the 870 EVO.
The bench was never installed: the 870 EVO was still blank on 2026-11-28.
The MX500 no longer holds Windows; what was kept of it is in `archive/cabin-win-2026-11-28/` on the same disk.
Backups have been paused since 2026-10-11 ([0014](0014-backups-paused-until-nas.md)), so nothing on cabin had a second copy, the `[dram]` signing key in `~/.gnupg` and the Secure Boot keys in `/var/lib/sbctl` included.
On the evening of 2026-11-28 I laid out both SATA SSDs by hand, and this record declares them, so a rebuild makes them again and `dram apply` mounts them.

## Decision

| Disk | Label | Holds | Mounted at |
|---|---|---|---|
| NVMe 1, 990 PRO 2 TB | ESP, `dram-sys`, `dram-data` | the ESP, the system pool, the data pool, as [0011](0011-disk-boot-secure-boot-snapshots.md) lays them out | `/efi`, `/` and the rest, `/data/games`, `/data/emulation`, `/data/recordings` |
| NVMe 2, 990 EVO Plus 2 TB | `dram-work` | the work pool: VM images, ML, containers, scratch | `/data/vm`, `/data/ml`, `/var/lib/containers`, `/data/scratch` |
| SATA, 870 EVO 2 TB | `dram-backup` | btrbk's nightly backups, in `cabin/` | `/backup`, root's alone |
| SATA, MX500 1 TB | `dram-bulk` | `@bulk`: archives, ROM and ISO libraries, old recordings, a second Steam library | `/data/bulk`, the main user's |

- **The SATA layout** ([D232](log.md#d232)): a GPT with one Linux partition from 1 MiB to the end, named for its role, holding btrfs of the same label.
  `system/sata-disk.sh` makes either again with sfdisk, and replaces the bench's `bench-disk.sh`; it refuses a disk with anything mounted or in use, a `dram-*` or ESP label, Arch's ESP, or NTFS or BitLocker, and wants the serial typed.
- **The mounts** ([D233](log.md#d233)): `system/disks-setup.sh`, an `auto` hook on every host, finds each disk by its label and writes its fstab line by UUID, with `nofail` and a 10-second device timeout.
  It owns only the lines under its marker comment and writes nothing that fails `findmnt --verify`.
- **The backups** ([D234](log.md#d234), [D235](log.md#d235), [D236](log.md#d236)): btrbk, run nightly as root by Arch's `btrbk.timer`, snapshots `@home` and `@sbctl` on the system pool and `@emulation` and `@recordings` on the data pool, and sends each incrementally to `/backup/cabin`.
  It reads each pool at its top level through an automount at `/run/btrbk/<label>`, keeps its snapshots in `btrbk_snapshots/` at that top level, and keeps them 2 days whole and 7 days in all; on the backup disk it keeps the newest, 14 daily, 8 weekly and 12 monthly.
  A drop-in makes `btrbk.service` require the backup disk mounted, so a run never writes into the empty mount point on `/`.
  `@games` downloads again, `@` comes back from the repo and snapper, and the work pool and `/data/bulk` are left out.
- **The scope** ([D237](log.md#d237)): a role, `local-backup`, carries btrbk's package, its files and its timer, since the system tables scope by role; cabin alone has it.
- **The check** ([D238](log.md#d238)): `dram doctor`'s backup section checks the timer, the newest backup per source, both SATA mounts and their free space.
- **The bench** ([D231](log.md#d231)) is dropped: test systems will run in VMs on cabin's KVM, which need no disk or boot entry of their own.

btrbk and snapper do not overlap.
snapper keeps undo points on the same disk: `/` around each pacman transaction, with a boot entry each, and `/home` daily and weekly.
btrbk keeps its own snapshots outside snapper's configurations and exists to put a copy on the other disk.

## Alternatives

| Option | Why not |
|---|---|
| The 870 EVO as the bench, as 0017 planned | never installed in seven weeks; a VM tests an OS with snapshots of its own and no ESP or boot order to guard |
| borgmatic to the local disk, the local repository [D50](log.md#d50) planned | a passphrase to keep and an encrypted store to open for every restore; btrfs send moves only the changed blocks, and a restore is a `cp` |
| snapper's snapshots alone | on the same disk as what they protect |
| snap-sync | from the AUR, built on snapper's configurations; btrbk is in Arch's extra and sends any subvolume |
| The pools' top levels mounted at boot | every pool, with every snapshot in it, visible to every program all the time; the automount mounts it while btrbk reads it |
| LUKS on the backup disk | the NVMe disks it copies are not encrypted either ([D3](log.md#d3)); a disk that leaves the box is erased first instead |
| A row scoped to the host in `system/files.tsv` and `units.tsv` | the tables scope by role, and `dram apply` reads them; a role needs no change to `dram` |
| The hook as `ask` | an `ask` hook guards a mistake that costs a boot or remote access, and a `nofail` line costs at most a mount |

## Consequences

- cabin has a second copy of its home, its Secure Boot keys, its emulation tree and its recordings after the first run, which I start by hand.
- The copy sits in the same box, unencrypted: it covers a mistake, a dead NVMe disk and a reinstall, not a fire, a theft or a power fault that takes every disk.
  The NAS adds a copy away from cabin, and host-to-host backups stay paused until then ([0014](0014-backups-paused-until-nas.md), amended).
- The backup disk holds the Secure Boot keys and `~/.gnupg`: if PK and KEK go offline ([D72](log.md#d72)), their copies in `/backup/cabin/sbctl.*` go too, and a disk that leaves the box is erased with `blkdiscard`.
- `/data/bulk` is in no backup; the archive of what was kept from Windows is a single copy until I copy it to eva.
- After a reinstall the SATA disks keep what they hold, `dram apply` mounts them again, and the first run sends every subvolume whole again.
- btrbk's `--progress` bar needs mbuffer, which is not added: its author publishes no location.
- `dram boot-to` still knows debian, fedora and nixos by name; it finds no firmware entry for them.

## How it is checked

`bin/check.sh` §13 runs `tests/sata-disks.sh` (T0): `disks-setup.sh`, `sata-disk.sh` and the doctor's backup section against stand-ins, from a copy of cabin's harvested fstab.
`bin/check.sh` §15 holds btrbk's register row.
On cabin, `dram doctor` warns when `btrbk.timer` is off or its last run failed, when a source's newest backup is more than 2 days old, when `/backup` or `/data/bulk` is not mounted or has less than 15 % free, and when `/etc/btrbk/btrbk.conf` or the drop-in differs from the repo.

## History

- 2026-11-28: accepted: both SATA SSDs laid out by hand that evening; the repo declares, mounts and checks them, and btrbk backs up to the 870 EVO; supersedes [0017](0017-cabin-bench-layout.md) and amends [0014](0014-backups-paused-until-nas.md).
