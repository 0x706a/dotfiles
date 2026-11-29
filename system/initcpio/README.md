# initcpio

[Platforms](../../docs/platforms/README.md) › [Arch Linux](../../docs/platforms/README.md#arch-linux) › [Boot chain](../../docs/platforms/arch/boot-chain.md)

The mkinitcpio install hook the snapshot boot entries need, installed into `/etc/initcpio/install/`.

## Contents

| File | What it does |
|---|---|
| `dram-volatile` | adds the overlay module and `systemd-volatile-root` to an initramfs, which `systemd.volatile=overlay` needs; Arch's own `systemd` hook carries neither |

## How it is wired here

`system/snapshots-setup.sh` copies `dram-volatile` by name to `/etc/initcpio/install/dram-volatile` on every host, so this README is never installed.
Only the snapshot boot entries use it: `system/dram-snapshot.sh` builds their initramfs with `mkinitcpio -A dram-volatile`, and the live system's `HOOKS` never name it ([decision 0011](../../decisions/0011-disk-boot-secure-boot-snapshots.md)).
`system/files.tsv` lists it, and `dram doctor` compares the installed copy with this one.
