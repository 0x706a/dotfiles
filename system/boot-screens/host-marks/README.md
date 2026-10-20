# host-marks

[Design](../../../docs/design/README.md) › [Shell & bars](../../../docs/design/shell-and-bars/README.md) › Boot screens

Each PC's name, rendered for the corner of its boot screens and of Windows' wallpaper and lock screen.
One folder per name, and one name per PC: cabin's Arch and cabin-win's Windows both show `cabin`.
`gen-boot-assets.py` writes every file here, and nothing is edited by hand.

## Contents

| File | What it holds |
|---|---|
| `<name>/background.png` | the 2560 × 1440 rEFInd page, paper and grain, with the name in subtext 96 px in from the bottom-left corner |
| `<name>/mark.png` | the name alone on transparent, the same pixels as that corner, for the Plymouth splash |

## How it is wired here

The names come from the host files whose one-line roles list has `"desktop"`: an Arch host's `hostName` in `modules/hosts/`, and a Windows host's `pc` in `windows/hosts/`, which is its `host` without `-win` unless the file sets it.
`system/refind-setup.sh` copies `<name>/background.png` over the theme's own `background.png` on the way to the ESP, and `system/plymouth-setup.sh` copies `<name>/mark.png` over the theme's blank `mark.png`.
Both take the name from `/etc/hostname`, as `dram` does, or from `--name`, and install the theme's unmarked page with a warning when the folder is missing.
`windows/roles/desktop.nix` stages `<pc>/background.png` as `C:\ProgramData\dram\wallpaper.png`, so a new render is a Windows render input too.

A new desktop host needs its folder before `bin/check.sh` passes (§11):

```sh
python3 system/boot-screens/gen-boot-assets.py --font <Fraunces.ttf> --name <name>
```

`gen-boot-assets.py --check` lists a folder whose name no desktop host has any more as stale.

A new or changed name reaches the screens in three steps: `bin/render-windows.sh` renders the Windows builds again, a release carries the folder to the hosts, and the boot-look hook of `dram apply` installs it on each Arch host ([Boot screens](../../../docs/design/shell-and-bars/boot-screens.md#use-it)).
A renamed host takes the new name's folder in place of the old one ([handbook chapter 9](../../../docs/records/handbook/09-move-or-rename.md#rename-same-house-new-hostname)).
