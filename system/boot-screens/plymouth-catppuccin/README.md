# plymouth-catppuccin

[Design](../../../docs/design/README.md) › [Shell & bars](../../../docs/design/README.md#shell-and-bars) › Boot screens

The Plymouth splash from before Letterpress: three marks in Catppuccin Mocha's colors circling the middle of the screen.
It is a `script` theme in two text files that draws its marks as text and loads no image.
It was the laptop's splash from 2026-07-02 until [the letterpress theme](../plymouth-letterpress/README.md) replaced it on 2026-10-06.

| | |
|---|---|
| Needs | Plymouth with its script plugin (untried with 26.134.222); `splash` on the kernel command line; Plymouth and one sans-serif font in the initramfs |
| Copy alone | yes |
| License | MIT |

## What it needs

- What the letterpress theme needs: Plymouth with the `script` plugin in the initramfs, `splash` on the kernel command line, and early kernel mode setting.
  It is untried with Plymouth 26.134.222.
- One sans-serif font in the initramfs for its marks, which are asterisks drawn as text.
- Not needed: Nix, Home Manager or `dram`.

## Copy it alone

1. Install `catppuccin.plymouth` and `catppuccin.script` into `/usr/share/plymouth/themes/catppuccin/`.
   `catppuccin.plymouth` names that directory in `ImageDir` and `ScriptFile`, so change both lines if you rename it.
2. Run `sudo plymouth-set-default-theme -R catppuccin`.
3. Try it without a reboot as [the letterpress theme's README](../plymouth-letterpress/README.md#copy-it-alone) shows.
   Three asterisks, mauve, blue and peach, circle the middle of a dark blue-gray screen.

## How it is wired here

`sudo bash system/plymouth-setup.sh --theme catppuccin` installs it without this README, makes it the default and rebuilds the UKIs.
`sudo bash system/refind-setup.sh --theme catppuccin` installs the matching rEFInd theme from [refind-catppuccin](../refind-catppuccin/README.md).
`dram apply` runs both scripts with their default, letterpress, so this theme is installed only on request.

## The scene

| Element | Where | Color |
|---|---|---|
| background | the whole screen, a vertical gradient | Mocha's base `#1e1e2e` at the top to crust `#11111b` at the bottom |
| first mark | an asterisk in Sans Bold 22, on a 30 px orbit, clockwise | mauve, `#cba6f7` |
| second mark | the same on a 47 px orbit, counterclockwise and slower | blue, `#89b4fa` |
| third mark | the same on a 64 px orbit, clockwise and slowest | peach, `#fab387` |
| messages | centered, 60 px above the bottom edge, Sans 12 | text, `#cdd6f4` |
| password prompt | `password` and one star per typed character, 130 px below the middle, Sans 14 | text, `#cdd6f4` |

The marks move on each refresh, by 0.055, 0.037 and 0.024 radians, and start a third of a turn apart.
The theme sets no progress function, so it does not show how far the boot has come.
It has no handler for hiding a message either, so a message stays up until the next one replaces it.

## Files

| File | What it does |
|---|---|
| `catppuccin.plymouth` | names the theme and its `script` module, and the directory its files live in |
| `catppuccin.script` | draws the three marks and answers Plymouth's message and password callbacks |

## License

MIT, Patrick Jordan.
I wrote this theme in this repo on 2026-07-02, the repo's first day, and its two files are unchanged since.
Catppuccin's own Plymouth theme, catppuccin/plymouth (MIT), is a different design: a `two-step` theme built from PNG frames, with no script.
No line here comes from it, and only the palette is Catppuccin's, from the palette Catppuccin publishes under MIT.
