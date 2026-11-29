# presets

[Platforms](../../docs/platforms/README.md) › [Arch Linux](../../docs/platforms/README.md#arch-linux) › [Install](../../docs/platforms/arch/install.md)

The disk layouts `install/arch-install.sh` installs, one per kind of machine.
`--preset <name>` picks `<name>.env`, which the installer sources: a few shell variables and nothing else.

## Contents

| Preset | Host | Layout |
|---|---|---|
| `bench.env` | cabin | NVMe 1: ESP 4 GiB, a 512 GiB system pool and a data pool; NVMe 2 (`--work-disk`): the work pool; no LUKS; the SATA SSDs are not the installer's ([decision 0029](../../decisions/0029-cabin-four-disks.md)) |
| `laptop.env` | lantern | ESP 4 GiB, LUKS2 and one btrfs pool, a swapfile the size of RAM for hibernation |
| `desktop.env` | campfire, and other single-disk desktops | ESP 4 GiB, a 256 GiB system pool and a data pool on the rest, no LUKS |
| `admin.env` | none yet | a homelab admin box: ESP 2 GiB, LUKS2 and one btrfs pool, zram only |
| `vm-test.env` | the VM install test | one disk, a 12 GiB system pool and a data pool, the serial console and sshd on (`tests/install-vm.sh`) |

## How it is wired here

`install/arch-install.sh` reads `presets/<name>.env` by name and lists the `*.env` files here when the name is wrong.
Each preset sets `PRESET_DESC`, `ESP_MIB`, `ENCRYPT` (`none` or `luks2`), `SYS_GIB` (0 for one pool), `SWAP` (`zram` or `hibernate`), `SERIAL_CONSOLE` and `DATA_SUBVOLS`.
The bench preset also sets `WORK_REQUIRED=1` and `WORK_SUBVOLS` for the second disk.
A subvolume is written `name:mountpoint`, with `:nocow` after it to turn copy-on-write off.
`tests/install-vm.sh` installs `vm-test`, or `bench` at VM scale with `--bench`.
