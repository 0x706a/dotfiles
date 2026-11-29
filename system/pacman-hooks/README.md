# pacman-hooks

[Platforms](../../docs/platforms/README.md) › [Arch Linux](../../docs/platforms/README.md#arch-linux) › [System hooks](../../docs/platforms/arch/system-hooks.md)

The pacman hooks this repo installs into `/etc/pacman.d/hooks/`, each copied byte for byte under its own name.
They are pacman's transaction hooks, not the `dram apply` hooks of `system/apply-hooks.tsv`.

## Contents

| File | When it runs | What it does | Installed by |
|---|---|---|---|
| `00-dram-snap-pre.hook` | before each transaction | a snapper snapshot of `/` before the change ([decision 0011](../../decisions/0011-disk-boot-secure-boot-snapshots.md)) | `system/snapshots-setup.sh`, on every host |
| `50-pkglist.hook` | after each transaction | writes the explicit and foreign package lists to `/var/lib/pacman/` | `system/maintenance.sh`, on every host |
| `70-proton-pass-sandbox.hook` | after proton-pass-bin is installed or upgraded | strips the setuid bit from its bundled `chrome-sandbox` | `system/maintenance.sh`, on every host |
| `99-refind.hook` | after refind is installed or upgraded | runs `/usr/local/lib/dram/refind-update`, which renews rEFInd on the ESP, signed when sbctl has keys | `system/refind-setup.sh`, on desktop hosts |
| `zz-dram-snap-post.hook` | after each transaction, after mkinitcpio's hook | the matching post snapshot, then the snapshot boot entries | `system/snapshots-setup.sh`, on every host |

## How it is wired here

Each installer copies its hooks by name, so this README is never installed.
`system/files.tsv` lists the other four hooks with their targets and owning scripts, and `dram doctor` compares each installed copy with the one here.
`system/refind-setup.sh` installs `99-refind.hook` beside the helper it calls, and `system/maintenance.sh` reports whether it is there.
A comment edit here changes the installed file on the next run of its script, so a hook's comments change with its next real change.
