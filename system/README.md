# system

[Platforms](../docs/platforms/README.md) › [Arch Linux](../docs/platforms/README.md#arch-linux) › [System hooks](../docs/platforms/arch/system-hooks.md)

The [system layer](../docs/glossary.md#system-layer) of an Arch host: root scripts, the files they install under `/etc`, and the three tables `dram apply` reads.
Read it to find the script behind a part of a host, or to copy one script to an Arch machine of your own.

| | |
|---|---|
| Needs | Arch Linux, bash, root for a real run; `dram` for the tables; each script's header names its own packages |
| Copy alone | each script yes, after reading its header's notes; the tables need `dotfiles/.local/bin/dram` |
| License | MIT |

The tables tell `dram apply` which script, file and unit each [role](../docs/glossary.md#role) takes.
A script that `dram apply` runs as a [hook](../docs/glossary.md#hook) can run again safely: a second run changes nothing.
That is what lets `dram apply` [converge](../docs/glossary.md#converge) a host.
Every script answers `--help`, and `bin/check.sh` §13 checks it.
The writers take `--dry-run` without root, write a file only when its content changes, and keep the previous one once as `<file>.bak-<stamp>`.
`decommission.sh` takes `--plan` instead, and `backup-eva.sh` has no dry run.
A single script carries its facts in its header; this page indexes them and describes the three components here that span several files.

## What it needs

- Arch with pacman and systemd; each script's header lists what else it uses.
- `install/lib/detect.sh` and `install/lib/roles.sh`, which several scripts source.
- For the tables: `dram apply` and `dram doctor` from `dotfiles/.local/bin/dram`, which read them.

## Copy it alone

1. Copy the script and read its header: what it writes, its flags, what to change first (`harden.sh` needs your LAN's subnet in `nftables.conf`, for example).
2. Run it with `--dry-run`, read the diff, then run it as root.
3. Run it again: an idempotent script reports nothing to do.

## How it is wired here

`dram apply` runs the scripts as role hooks from `apply-hooks.tsv` and enables the units listed in `units.tsv`.
The hooks write the files listed in `files.tsv`, each beside the name of the hook that owns it.
`dram doctor` reports drift from all three tables, and [System hooks](../docs/platforms/arch/system-hooks.md) explains them.

| Entry | What it does | Page |
|---|---|---|
| `apply-hooks.tsv`, `files.tsv`, `units.tsv` | the hooks, the `/etc` files and the units each role takes | [System hooks](../docs/platforms/arch/system-hooks.md) |
| `maintenance.sh`, [`pacman-hooks/50-pkglist.hook`](pacman-hooks/README.md), `pacman-hooks/70-proton-pass-sandbox.hook`, `pacman-contrib.conf`, `reflector.conf`, `reflector-tolerant.conf` | pacman's upkeep, its timers and hooks | [System hooks](../docs/platforms/arch/system-hooks.md) |
| `boot-screens-setup.sh`, `refind-setup.sh`, `pacman-hooks/99-refind.hook`, `plymouth-setup.sh`, `ly-setup.sh`, `uki-presets.sh` | the boot chain from rEFInd to the greeter | [Boot chain](../docs/platforms/arch/boot-chain.md) |
| `snapshots-setup.sh`, `dram-snapshot.sh`, [`snapper/`](snapper/README.md), [`initcpio/dram-volatile`](initcpio/README.md), `pacman-hooks/00-dram-snap-pre.hook`, `pacman-hooks/zz-dram-snap-post.hook` | snapshots and their boot entries | [Boot chain](../docs/platforms/arch/boot-chain.md#snapshots) |
| `locale-setup.sh` | generates `en_US.UTF-8` and `ru_RU.UTF-8`, run by hand once | [Install](../docs/platforms/arch/install.md) |
| `decommission.sh` | a host's local teardown before a reinstall or retirement | [handbook chapter 10](../docs/records/handbook/10-teardown.md) |
| `disks-setup.sh`, `sata-disk.sh` | mounts cabin's SATA SSDs by label from fstab, and lays one out again | [Disks](../docs/platforms/arch/disks.md) |
| [`boot-screens/`](boot-screens/README.md) | the boot screens' palette and themes, each PC's name in `host-marks/`, which the three boot setup scripts install, and `gen-boot-assets.py`, run by hand to render their images | [Boot screens](../docs/design/shell-and-bars/boot-screens.md) |
| `limits-hyprland.conf` | Hyprland's real-time limits | [Shell & bars](../docs/design/README.md#shell-and-bars) |
| `harden.sh`, `nftables.conf`, `network-setup.sh`, [`networkmanager/`](networkmanager/README.md) | firewall, sshd, DNS, NetworkManager | [Network](../docs/security/README.md#network) |
| `secureboot-setup.sh`, `secureboot-test.sh`, `tpm2-enroll.sh` | Secure Boot keys and signing, the enforcement test, lantern's TPM2 unlock | [Boot trust](../docs/security/README.md#boot-trust) |
| `yubikey-setup.sh`, `fido2-enroll.sh`, `pam-u2f.conf`, `u2f-selftest.py`, `secrets-bootstrap.sh` | the YubiKeys and the secrets | [Identity](../docs/security/README.md#identity) |
| `pacman-dram-repo.sh`, `dram-builder-setup.sh`, `flatpak-setup.sh` | the `[dram]` repo, its builder, Flatpak | [Packaging](../docs/toolchain/packaging/README.md) |
| `gaming-setup.sh`, `emulation-setup.sh`, `creator-setup.sh`, `recording-setup.sh`, `re-lab-setup.sh`, `printing-setup.sh`, `virt-setup.sh`, [`udev/`](udev/README.md), `v4l2loopback.conf`, `v4l2loopback-load.conf` | the work and play roles' setup | [Profiles](../docs/toolchain/README.md#profiles) |
| [`btrbk/`](btrbk/README.md) | cabin's nightly btrbk backups to its backup disk: the configuration and `btrbk.service`'s drop-in | [Backups](../docs/operations/backups/README.md) |
| `backup-eva.sh` | the optional copy to the eva drive | [Backups](../docs/operations/backups/README.md) |

### The convergence tables and `maintenance.sh`

| | |
|---|---|
| Needs | `dram`; pacman-contrib, reflector, arch-audit, rebuild-detector for `maintenance.sh` |
| Copy alone | `maintenance.sh` yes, with `MAINT_COUNTRY` for your mirrors; the tables only with `dram` |
| License | MIT |

`apply-hooks.tsv` is tab-separated: role, script, mode (`auto` or `ask`), when (`pre` or `post`), note.
`files.tsv` maps a source here to its target under `/etc`, its role and the hook that writes it; `units.tsv` lists unit, role and note.
A unit, a udev rule or a pacman hook keeps its installed name here, so the name `systemctl`, `udevadm` or pacman prints greps back to its source.
A drop-in or a fragment is named for what it configures: `reflector-tolerant.conf` becomes `reflector.service.d/dram.conf`.
A role column takes a role, `base`, `!role` in `units.tsv`, or several joined by `,` that must all hold.
`maintenance.sh` on its own: `sudo bash system/maintenance.sh --dry-run`, then without `--dry-run`; `dram doctor` or `systemctl list-timers` shows the timers afterwards.

### The boot chain

| | |
|---|---|
| Needs | refind, plymouth, ly, mkinitcpio, systemd-boot with UKIs at `/efi/EFI/Linux`, sbctl once Secure Boot is set up; the themes from `system/boot-screens/refind-letterpress/` and `system/boot-screens/plymouth-letterpress/` |
| Copy alone | yes, on a UKI layout: copy the scripts with the `boot-screens/` folder beside them, then `sudo bash system/boot-screens-setup.sh --dry-run` |
| License | MIT; the vendored Catppuccin themes are MIT, Catppuccin's |

`boot-screens-setup.sh` runs the other three in boot order and collapses the greeter's two Hyprland sessions into one.
`refind-setup.sh` also installs `dram-refind-first.service`, which puts rEFInd first at every boot, and `99-refind.hook`, which signs rEFInd again after each upgrade.

### Snapshots

| | |
|---|---|
| Needs | btrfs with `@snapshots` and `@home_snapshots` subvolumes, snapper, mkinitcpio, systemd-boot, sbctl to sign the snapshot UKIs |
| Copy alone | yes, on that subvolume layout: copy the seven files, run `sudo bash system/snapshots-setup.sh --dry-run`, then without it |
| License | MIT; the snapper configs follow snapper's own template |

After a pacman transaction, `/usr/local/lib/dram/dram-snapshot list` shows the new pre and post snapshots and which have a boot entry; it replaces snap-pac, which has had no release since 2021.

## License

MIT, Patrick Jordan.
`boot-screens/refind-catppuccin/` is Catppuccin's, MIT, with rEFInd's own stock icons under their licenses, as `REUSE.toml` records; the recolored icons in `boot-screens/refind-letterpress/icons/` come from it.
`boot-screens/plymouth-catppuccin/` is mine, in Catppuccin Mocha's colors.
