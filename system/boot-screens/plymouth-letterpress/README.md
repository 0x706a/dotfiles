# plymouth-letterpress

[Design](../../../docs/design/README.md) › [Shell & bars](../../../docs/design/shell-and-bars/README.md) › Boot screens

The boot splash in the house palette: dark paper with the PC's name in the lower-left corner, and a vermilion rule at the middle that grows as the boot goes on.
It is a Plymouth `script` theme of two text files and three images, shown between rEFInd's menu and the ly greeter.
The splash from before Letterpress is [plymouth-catppuccin](../plymouth-catppuccin/README.md).
The palette and the design behind both are in [Boot screens](../../../docs/design/shell-and-bars/boot-screens.md).

| | |
|---|---|
| Needs | Plymouth 26.134.222 with its script plugin, tested 2026-10; `splash` on the kernel command line; Plymouth in the initramfs |
| Copy alone | yes; `mark.png` is blank until you put your own name in it |
| License | MIT |

## What it needs

- Plymouth 26.134.222 from Arch's `extra` repo, tested on cabin in 2026-10, with the `script` plugin it ships.
- Plymouth in the initramfs.
  With mkinitcpio, `plymouth` goes in `HOOKS` right after `systemd`, and dracut adds it by itself.
- `splash` on the kernel command line, and `quiet` for a silent boot.
- Early kernel mode setting for the GPU, or the splash comes up late or not at all.
- One sans-serif font for the messages and the password prompt.
  Arch's initramfs hook copies the system's match for `Sans` in as `Plymouth.ttf`, and the splash can use no other face, which is why the mark is an image.
- Not needed: Nix, Home Manager or `dram`.

## Copy it alone

1. Copy the five files into `/usr/share/plymouth/themes/letterpress/`:

   ```sh
   sudo install -Dm644 -t /usr/share/plymouth/themes/letterpress/ letterpress.plymouth letterpress.script mark.png bar.png track.png
   ```

   `letterpress.plymouth` names that directory in `ImageDir` and `ScriptFile`, so change both lines if you rename it.
2. Put your name in `mark.png`, a transparent pixel as it comes.
   Use any PNG with an alpha channel, drawn for a 2560 × 1440 screen: the script scales it as rEFInd's `fillscreen` scales a 2560 × 1440 page, and sets it 96 px in from the bottom-left corner at that scale.
   `system/boot-screens/gen-boot-assets.py --font <a serif .ttf> --name <name>` renders one in the house subtext as `host-marks/<name>/mark.png`.
3. Make it the default theme and rebuild the initramfs:

   ```sh
   sudo plymouth-set-default-theme -R letterpress
   ```

4. Try it without a reboot, as root on a text console (Ctrl+Alt+F3):

   ```sh
   plymouthd; plymouth --show-splash; sleep 5; plymouth --quit
   ```

   For five seconds the screen turns to dark brown paper with your mark in the lower-left corner and a faint gray rule at the middle.
5. Reboot.
   The splash holds from the end of the boot menu to the greeter.
   Its vermilion rule grows from the middle as the boot goes on and is full at the hand-off.

## How it is wired here

`system/plymouth-setup.sh` installs the theme's directory, without this README, into `/usr/share/plymouth/themes/letterpress/` and makes it the default theme.
It puts the PC's own `system/boot-screens/host-marks/<name>/mark.png` in place of the blank `mark.png`, the name taken from `/etc/hostname` or `--name`, and warns and keeps the blank one when the PC has none.
The initramfs hook packs that directory into each UKI, so a README there would ride in every boot image, and each edit to it would rebuild the UKIs.
The script puts `plymouth` after `systemd` in the mkinitcpio file that sets `HOOKS`.
It adds `quiet splash loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0` to `/etc/kernel/cmdline`, and writes `/etc/kernel/cmdline.fallback` without those words, so the fallback UKIs boot verbose.
When something changed, it rebuilds the UKIs with `mkinitcpio -P` and checks that sbctl signed them again.
`system/boot-screens-setup.sh` runs it after `refind-setup.sh` on hosts with the desktop role, as a `dram apply` hook that asks first.
`sudo bash system/plymouth-setup.sh --theme catppuccin` installs [the old theme](../plymouth-catppuccin/README.md) instead.
`dram doctor --boot` warns when `splash` is missing from the kernel command line, or when the fallback command line has gone stale.

`system/boot-screens/gen-boot-assets.py` renders the images from the colors in `system/boot-screens/house-palette.sh`.
Each PC's mark is its name in Fraunces at 112 px, in the subtext gray, with the variable axes at `opsz` 144, `wght` 600, `SOFT` 100 and `WONK` 1: the same pixels as the corner of its rEFInd page.
The script scales it with the screen, so the name stays where rEFInd's menu showed it.
`letterpress.script` writes the house colors out as numbers, so a change to the palette means changing them there too.

## The scene

| Element | Where | Color |
|---|---|---|
| background | the whole screen, a vertical gradient | `#1c140f` at the top to `#100c09` at the bottom |
| `mark.png` | the PC's name, 96 px in from the bottom-left corner of a 2560 × 1440 screen, scaled with the screen as rEFInd scales its page | subtext gray, `#a89484` |
| `track.png` | a rule 240 px wide and 1 px high, at the middle of the screen, at 35 % opacity | subtext gray, `#a89484` |
| `bar.png` | over the track, `progress` × 240 px wide, grown from its center | vermilion, `#c0442b` |
| messages from fsck and errors | centered, 60 px above the bottom edge, Sans at 12 | ink |
| password prompt | `password` and one star per typed character, 48 px under the rule, Sans at 14 | ink |

Plymouth's script API has no call that returns the progress.
The rule redraws from the `progress` value that Plymouth passes to the function set with `Plymouth.SetBootProgressFunction`.
At quit the rule fills to its full width, so the greeter takes over from a whole line.
A script error does not stop the boot: Plymouth keeps the background, and the kernel carries on.
The message and password handlers come from the old Catppuccin theme.

## Limits

- The password prompt is untried on hardware.
  As of 2026-10 neither cabin nor lantern has an encrypted disk, and [decision 0011](../../../decisions/0011-disk-boot-secure-boot-snapshots.md) gives LUKS2 to the laptop alone.
- With mkinitcpio's `systemd` hook, the ArchWiki's Plymouth page notes that a script theme's password prompt may not redraw as you type.
  This repo builds its UKIs with that hook.
- The messages and the prompt are set in the initramfs's one Sans font, outside the house faces.

## Files

| File | What it does |
|---|---|
| `letterpress.plymouth` | names the theme and its `script` module, and the directory its files live in |
| `letterpress.script` | draws [the scene](#the-scene) and answers Plymouth's callbacks |
| `mark.png` | one transparent pixel: the splash without a name, which `plymouth-setup.sh` replaces with the PC's own |
| `bar.png` | 240 × 1 px of vermilion: the progress |
| `track.png` | 240 × 1 px of the subtext gray: the rule's track |
| `system/plymouth-setup.sh` | installs the theme, the hook and the two command lines, and rebuilds the UKIs |
| `system/boot-screens/gen-boot-assets.py` | renders the three images and each PC's mark |
| `system/boot-screens/host-marks/<name>/mark.png` | each desktop PC's name, which `plymouth-setup.sh` installs as `mark.png` |

## License

MIT, Patrick Jordan.
The marks in `system/boot-screens/host-marks/` are the PCs' names, set in Fraunces.
`letterpress.script` follows the API as Plymouth's example theme, `themes/script/script.script`, uses it, and shares only the API's own calls with that file.
