# host-marks

[Design](../../../docs/design/README.md) › [Shell & bars](../../../docs/design/shell-and-bars/README.md) › Boot screens

Each PC's name, rendered for the corner of its boot screens.
One folder per name, and one name per PC.
`gen-boot-assets.py` writes every file here, and nothing is edited by hand.

## Contents

| File | What it holds |
|---|---|
| `<name>/background.png` | the 2560 × 1440 rEFInd page, paper and grain, with the name in subtext 96 px in from the bottom-left corner |
| `<name>/mark.png` | the name alone on transparent, the same pixels as that corner, for the Plymouth splash |

## How it is wired here

The names come from the host files in `modules/hosts/` whose one-line roles list has `"desktop"`, each by its `hostName`.
`system/refind-setup.sh` copies `<name>/background.png` over the theme's own `background.png` on the way to the ESP, and `system/plymouth-setup.sh` copies `<name>/mark.png` over the theme's blank `mark.png`.
Both take the name from `/etc/hostname`, as `dram` does, or from `--name`, and install the theme's unmarked page with a warning when the folder is missing.

A new desktop host needs its folder before `bin/check.sh` passes (§11):

```sh
python3 system/boot-screens/gen-boot-assets.py --font <Fraunces.ttf> --name <name>
```

`gen-boot-assets.py --check` lists a folder whose name no desktop host has any more as stale.

A new or changed name reaches the screens in two steps: a release carries the folder to the hosts, and the boot-look hook of `dram apply` installs it on each host ([Boot screens](../../../docs/design/shell-and-bars/boot-screens.md#use-it)).
A renamed host takes the new name's folder in place of the old one ([handbook chapter 9](../../../docs/records/handbook/09-move-or-rename.md#rename-same-house-new-hostname)).
