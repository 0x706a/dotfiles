# btrbk

[Operations](../../docs/operations/README.md) › [Backups](../../docs/operations/backups/README.md) › btrbk

cabin's nightly local backups: what btrbk snapshots, where it sends the snapshots, and how long it keeps them.

| | |
|---|---|
| Needs | btrbk 0.32.7 from Arch's extra, btrfs-progs, systemd; source pools mounted at their top level and a btrfs target, as `system/disks-setup.sh` sets them up; tested 2026-11 against stand-ins, the first real run is on cabin |
| Copy alone | yes, after naming your own pools, subvolumes and target in `btrbk.conf`, and the same paths in `btrbk-service.conf` |
| License | MIT |

## Contents

| File | Installed as | What it does |
|---|---|---|
| `btrbk.conf` | `/etc/btrbk/btrbk.conf` | `@home` and `@sbctl` from the system pool, `@emulation` and `@recordings` from the data pool, sent to `/backup/cabin`; snapshots kept 2 days whole and 7 days in all on the sources, backups 14 daily, 8 weekly and 12 monthly |
| `btrbk-service.conf` | `/etc/systemd/system/btrbk.service.d/dram.conf` | `btrbk.service` waits for `/backup` and both pools' top levels, and runs at the lowest CPU and disk priority |

## How it is wired here

`system/disks-setup.sh` copies both files by name, with the `local-backup` role, so this README is never installed.
`system/files.tsv` lists them with their targets, and `dram doctor` compares the installed copies with these.
`system/units.tsv` enables Arch's `btrbk.timer`, which starts `btrbk.service` at midnight.
How a night runs, the first run and a restore are on the [Backups](../../docs/operations/backups/README.md#btrbk-to-the-backup-disk) page ([decision 0029](../../decisions/0029-cabin-four-disks.md)).

## License

MIT, Patrick Jordan.
