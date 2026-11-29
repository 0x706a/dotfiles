# Disks

[Platforms](../../README.md) › [Arch Linux](../README.md) › Disks

cabin's four disks: what each holds, how the SATA disks mount, and how to lay one out again.
Read it when `/backup` or `/data/bulk` is empty after a boot, `dram doctor` says a SATA disk is not mounted, or a disk is replaced.
All four of cabin's disks are Arch's.
The two NVMe disks hold the system, data and work pools that `install/arch-install.sh` lays out, and the two SATA SSDs hold the backups and the bulk storage, which the installer is never given.
Each pool is one btrfs filesystem known by its label, and `/etc/fstab` mounts it by UUID.

| | |
|---|---|
| Code | `system/disks-setup.sh`, `system/sata-disk.sh`, `install/presets/bench.env` |
| Runs on | cabin; `disks-setup.sh` runs on every host on its own hardware, and finds no SATA disk of this layout on the others |
| Needs | util-linux (`lsblk`, `findmnt`, `sfdisk`), btrfs-progs, systemd |
| Decided in | [decision 0029](../../../decisions/0029-cabin-four-disks.md) |

## How it works

### The disks

| Disk | Pool (label) | Holds | Mounted at |
|---|---|---|---|
| NVMe, the CPU's slot (PCIe 4), Samsung 990 PRO 2 TB | ESP, then `dram-sys` (512 GiB), then `dram-data` | the ESP; the system pool: `@`, `@home`, `@snapshots`, `@home_snapshots`, `@var_log`, `@var_cache_pacman`, `@flatpak`, `@sbctl`; the data pool: `@games`, `@emulation`, `@recordings` | `/efi`; `/` and the rest; `/data/games`, `/data/emulation`, `/data/recordings` |
| NVMe, the chipset's slot (PCIe 3), Samsung 990 EVO Plus 2 TB | `dram-work` | `@vm` (copy-on-write off), `@ml`, `@containers`, `@scratch` | `/data/vm`, `/data/ml`, `/var/lib/containers`, `/data/scratch` |
| SATA, Samsung 870 EVO 2 TB | `dram-backup` | btrbk's nightly copies, in `cabin/` at the top level ([Backups](../../operations/backups/README.md)) | `/backup`, root's alone |
| SATA, Crucial MX500 1 TB | `dram-bulk` | `@bulk`: archives, ROM and ISO libraries, old recordings, a second Steam library | `/data/bulk`, the main user's |

`cat /sys/class/nvme/nvme*/device/current_link_speed` tells the NVMe slots apart: 16.0 GT/s is the CPU's.
`lsblk -do NAME,SIZE,MODEL,SERIAL,TRAN` and `ls -l /dev/disk/by-id/ | grep -v part` give the names to type into the installer or `sata-disk.sh`.
`lsblk -f` shows each filesystem's label and UUID.

### The SATA disks' mounts

`system/disks-setup.sh` is a `dram apply` hook on every host on its own hardware ([System hooks](system-hooks.md)).
It looks for a btrfs filesystem labelled `dram-bulk` and one labelled `dram-backup`, through `lsblk`, and writes a line for each into `/etc/fstab` by its UUID:

```text
UUID=<dram-bulk>    /data/bulk  btrfs  rw,noatime,compress=zstd:1,ssd,discard=async,space_cache=v2,subvol=/@bulk,nofail,x-systemd.device-timeout=10s  0 0
UUID=<dram-backup>  /backup     btrfs  rw,noatime,compress=zstd:3,ssd,discard=async,space_cache=v2,subvolid=5,nofail,x-systemd.device-timeout=10s  0 0
```

`nofail` and the 10-second device timeout let a boot go on without a SATA disk that is dead or unplugged.
The backup disk takes zstd level 3, since what it holds is written once a night and read rarely.

Each line it owns sits under a comment, `# dram disks-setup: <key> (LABEL=…; system/disks-setup.sh owns the next line)`.
A correct line is left alone and a stale one is replaced where it stands; every other line of fstab stays as it is.
A mount point that already has a line of its own is left alone with a warning, and so is a label two filesystems carry, since fstab could mount either.
A disk that is absent is skipped with a note, and its line stays, so a disk that is only unplugged comes back on its own.
The new fstab must pass `findmnt --verify` before it replaces the old one, which is kept as `/etc/fstab.bak-<stamp>`.
Then the hook runs `systemctl daemon-reload`, mounts what is not mounted, hands `/data/bulk` to the main user, makes `/backup` root's alone (0700), and makes `/backup/<host>` when it is missing.

With the `local-backup` role, the hook also writes the automounts of the system and data pools' top levels that btrbk reads, at `/run/btrbk/dram-sys` and `/run/btrbk/dram-data`, makes btrbk's snapshot directory on each, and installs btrbk's configuration ([Backups](../../operations/backups/README.md#btrbk-to-the-backup-disk)).

It runs unasked (`auto`): every line it writes is `nofail` or an automount, so a mistake in one costs a mount, never a boot or remote access, which is what the `ask` hooks guard.

### Laying out a SATA disk again

`system/sata-disk.sh` makes either SATA disk again on Arch, in the shape both were given by hand on 2026-11-28: a GPT with one Linux partition from 1 MiB to the end, named for its role, and btrfs with the same label.
`--role bulk` makes `dram-bulk` with the subvolume `@bulk`, owned by the main user.
`--role backup` makes `dram-backup`, its top level root's alone, with the directory `<host>/` in it.
It uses `sfdisk`, which an installed host has; `install/arch-install.sh` uses `sgdisk` from the ISO.

It lists the disk first and refuses one with anything mounted or in use on it, one that carries a `dram-*` or an ESP label (a disk of this layout already, or Arch's), one that holds Arch's ESP, and one that holds NTFS or BitLocker.
Then it wants the disk's serial typed.

### What survives a reinstall

The data and work pools are filesystems of their own, so a reinstall could keep them, but `install/arch-install.sh` still wipes every disk it is given ([Install](install.md)).
The SATA disks are never given to it: after a reinstall, the first `dram apply` mounts them again, and the old backups in `/backup/cabin` are still there to restore from ([handbook chapter 5](../../records/handbook/05-backup-restore.md)).

## Use it

```sh
sudo bash ~/git/dotfiles/system/disks-setup.sh --dry-run    # the fstab diff and the mounts it would make
dram apply                                                  # runs it, with the other hooks
findmnt /data/bulk; findmnt /backup                         # mounted, and from which disk

# a new or replaced SATA disk, from Arch (it wipes the disk)
sudo bash ~/git/dotfiles/system/sata-disk.sh --role backup --disk /dev/disk/by-id/ata-<870 EVO> --dry-run
sudo bash ~/git/dotfiles/system/sata-disk.sh --role backup --disk /dev/disk/by-id/ata-<870 EVO>
dram apply                                                  # mounts it; btrbk's next run sends everything again
```

## When it breaks

| Symptom | Check | Fix |
|---|---|---|
| `/data/bulk` or `/backup` is empty after a boot | `findmnt /data/bulk`, `lsblk -f`, `journalctl -b -u data-bulk.mount` | the disk is missing or failed: reseat its cables; `sudo mount /data/bulk` once it shows in `lsblk` |
| `disks-setup.sh` says a mount point has a line of its own | `grep /data/bulk /etc/fstab` | remove the hand-written line, then `dram apply` |
| `disks-setup.sh` says two filesystems carry a label | `lsblk -f` | `sudo btrfs filesystem label <mount point of the copy> <new label>` |
| `sata-disk.sh` refuses a disk you mean to wipe | its message names what it found | copy off what matters; `sudo wipefs -a` the partitions and the disk by hand, then run it again |

## Limits

- The bulk disk is not backed up: what it holds is either downloaded again, or archived elsewhere by hand until the NAS.
- Both SATA disks sit in the same box, unencrypted, as the NVMe disks do.
- The test systems that [decision 0017](../../../decisions/0017-cabin-bench-layout.md) planned for the 870 EVO are dropped; test systems will run in VMs on cabin's KVM instead.
