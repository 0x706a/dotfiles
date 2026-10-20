# snapper

[Platforms](../../docs/platforms/README.md) › [Arch Linux](../../docs/platforms/arch/README.md) › [Boot chain](../../docs/platforms/arch/boot-chain.md)

The snapper configurations of the metal hosts, one per snapshotted subvolume, installed into `/etc/snapper/configs/`.

## Contents

| File | Subvolume | Snapshots |
|---|---|---|
| `root` | `/` | from the pacman hooks in `system/pacman-hooks/`, one pair per transaction, kept by number; none from the clock |
| `home` | `/home` | a light daily and weekly timeline |

## How it is wired here

`system/snapshots-setup.sh` creates each config with `snapper create-config` the first time, then copies the file of the same name over it, so the file name is the config's name.
It reads `root` and `home` by name, so this README is never installed.
`system/units.tsv` enables `snapper-timeline.timer` for the `/home` timeline and `snapper-cleanup.timer` for the retention of both ([decision 0011](../../decisions/0011-disk-boot-secure-boot-snapshots.md)).
