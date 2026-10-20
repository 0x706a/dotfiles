# Boot screens

[Design](../README.md) › [Shell & bars](README.md) › Boot screens

rEFInd's menu, the Plymouth splash and the ly greeter come before the desktop, and the three share one fixed house palette.
It is washi's dark paper with its vermilion accent, and `dram theme` does not change it.
The chain itself, from the firmware to Hyprland, and its recovery are on [Boot chain](../../platforms/arch/boot-chain.md).

| | |
|---|---|
| Code | [`system/boot-screens/`](../../../system/boot-screens/README.md): `system/boot-screens/house-palette.sh`, [`system/boot-screens/refind-letterpress/`](../../../system/boot-screens/refind-letterpress/README.md), [`system/boot-screens/plymouth-letterpress/`](../../../system/boot-screens/plymouth-letterpress/README.md), [`system/boot-screens/host-marks/`](../../../system/boot-screens/host-marks/README.md), `system/boot-screens/gen-boot-assets.py`, and the old themes in `system/boot-screens/refind-catppuccin/` and `system/boot-screens/plymouth-catppuccin/`; `system/ly-setup.sh` and the other setup scripts beside the folder |
| Runs on | the Arch hosts with the desktop role (cabin, lantern, campfire); each PC's page is also the wallpaper and lock screen of the Windows hosts with the desktop role (cabin-win, thermos) |
| Needs | rEFInd 0.14.2, Plymouth 26.134.222 and ly 1.4.1 from pacman, tested 2026-10; Python 3 with Pillow and a Fraunces font file to render the images again |
| Decided in | rEFInd in front of the UKIs and Plymouth on them ([decision 0011](../../../decisions/0011-disk-boot-secure-boot-snapshots.md), amended 2026-10-12); the labels kept under rEFInd's icons, 2026-10-05 |

## How it works

| Screen | Drawn by | Its look |
|---|---|---|
| the boot menu | rEFInd | `system/boot-screens/refind-letterpress/`: a background, two selection frames and 90 icons, as PNGs |
| the splash | Plymouth's script plugin | `system/boot-screens/plymouth-letterpress/`: the PC's name and the rule as PNGs, the gradient and the text colors in the script |
| the greeter | ly on tty2 | `/etc/ly/config.ini`, which `system/ly-setup.sh` writes from the house palette |

The menu and the splash show the PC's name in the lower-left corner, in the same place on both.
One PC has one name: cabin's Arch and cabin-win's Windows both show `cabin`.
Neither rEFInd nor Plymouth can set a name in Fraunces, so `system/boot-screens/gen-boot-assets.py` renders each desktop PC's name and the other images, and the PNGs are committed.
`system/boot-screens-setup.sh` applies the three in boot order: `refind-setup.sh`, then `plymouth-setup.sh`, which rebuilds the UKIs, then `ly-setup.sh`.
`dram apply` runs it as a hook on hosts with the desktop role, and asks first.

## The house palette

`system/boot-screens/house-palette.sh` holds five colors as `HP_NAME=rrggbb` lines.
`ly-setup.sh` sources it, and `gen-boot-assets.py` reads the same lines for the PNGs.
The Plymouth script and the comment at the top of rEFInd's `theme.conf` repeat the values by hand.

| Name | Variable | Color | Used for |
|---|---|---|---|
| paper | `HP_PAPER` | `#1c140f` | the top of each background gradient, rEFInd's menu background, ly's `bg` |
| paper bottom | `HP_PAPER_BOTTOM` | `#100c09` | the bottom of the gradients, the dark end of the full-color icons' one-tone print |
| ink | `HP_INK` | `#e6d6cb` | the splash's text, the operating systems' icons, ly's `fg` and the heads of its matrix rain |
| subtext | `HP_SUBTEXT` | `#a89484` | the PC's name in the corner of rEFInd's background and of the splash, the other icons, the splash's rule track, ly's matrix rain |
| accent | `HP_ACCENT` | `#c0442b` | the splash's progress rule, rEFInd's selection frames, ly's `border_fg` and `error_fg` |

Paper, paper bottom, ink and accent are washi's `base`, `crust`, `text` and `accent`.
The subtext, `#a89484`, is a little darker than washi's `#ac9c92`.

The palette does not follow `dram theme`, for two reasons.
`dram theme` runs without sudo, and the boot screens live on the ESP, in `/etc` and in the initramfs, so following the desktop would make each switch a root job and a UKI rebuild.
The boot screens are also what I see when the desktop is broken, so they look the same on each host: I debugged the pam_faillock lockout and the ly `dur` crash from them.
Nothing checks that the three screens match `house-palette.sh`.

## The rEFInd theme

`system/boot-screens/refind-letterpress/` follows the layout of the rEFInd-minimal theme.
`refind-setup.sh` copies it to `<ESP>/EFI/refind/themes/letterpress/`, and the `refind.conf` it writes includes `theme.conf`.
`banner` puts `background.png` behind the menu, and `banner_scale fillscreen` stretches it to the screen.
The image is 2560 × 1440 px of the paper gradient with a faint grain, and the PC's name small in subtext at the bottom left.
The theme's own `background.png` has no name: `refind-setup.sh` puts the PC's page, `system/boot-screens/host-marks/<name>/background.png`, in its place on the way to the ESP, the name taken from `/etc/hostname`, as `dram` takes it.
A PC with no page gets the plain one, and the script warns.
rEFInd takes the menu's background color from the banner's top-left pixel, so that pixel is plain paper.
`selection_big.png` and `selection_small.png` draw a 1 px accent frame on transparent, 144 px around the chosen entry and 64 px around the chosen tool.
The entries show `os_arch.png` for both Arch kernels, `os_win.png` for Windows and `os_systemd.png` for "Snapshots & recovery", and `showtools shutdown` leaves one tool, power off.
`hideui singleuser,hints,arrows,badges` keeps the label under each icon: on 2026-10-05, `hideui label` left five icons on cabin without names.
`theme.conf` sets no `font`, so the labels are in rEFInd's built-in font.

The 90 icons are those of `system/boot-screens/refind-catppuccin/assets/mocha/icons/`, recolored.
A one-tone icon becomes flat ink for an operating system (`os_*`) and flat subtext for the rest.
A full-color icon is printed in one tone, its brightness mapped from the bottom paper to ink.
[Iconography](../iconography/README.md) has the icon rule, and [the theme's README](../../../system/boot-screens/refind-letterpress/README.md) has its files, which icons Catppuccin drew, and their licenses.

## The Plymouth splash

`system/boot-screens/plymouth-letterpress/` is a script theme, which `plymouth-setup.sh` installs as `/usr/share/plymouth/themes/letterpress/` and makes the default.
The script paints the paper gradient, `#1c140f` at the top to `#100c09` at the bottom, and draws `mark.png`, the PC's name, in the lower-left corner.
`plymouth-setup.sh` installs the PC's `system/boot-screens/host-marks/<name>/mark.png` as `mark.png`; the theme's own is one transparent pixel.
The mark is the corner of the rEFInd page: the script scales it by the screen's width over 2560 and its height over 1440, and sets it 96 px in from the corner at that scale, so the name stays where rEFInd's `fillscreen` showed it.
A 1 px rule runs across the middle of the screen.
It is `bar.png`, a 240 × 1 accent strip scaled to the boot's progress and growing from the center, over `track.png`, a subtext strip at 35 % opacity.
The progress comes from the callback of `Plymouth.SetBootProgressFunction`, because the script API has no `Plymouth.GetProgress()`.
When Plymouth quits, the script fills the rule, so the hand-off to ly shows a full line.

Messages, such as fsck's, appear in ink in Sans at 12, 60 px above the bottom edge.
A LUKS prompt shows `password` and a star per typed character in Sans at 14, 48 px under the rule.
Both handlers come from the Catppuccin script.
An error in the script costs the splash and leaves the boot alone: Plymouth keeps the background, and the kernel carries on.
The colors are written into the script, so a palette change means editing its two background calls and the ink of its two text handlers.
[The theme's README](../../../system/boot-screens/plymouth-letterpress/README.md) has its files and how to copy it.

## ly's look

`system/ly-setup.sh` writes the whole of `/etc/ly/config.ini`, or `config.lua` where the installed ly ships one, from the house palette.
ly takes a color as `0xSSRRGGBB`, where `SS` is a style byte: `00` plain, `01` bold.
Which file ly reads, and the keys that are not about the look, are on [Boot chain](../../platforms/arch/boot-chain.md).

| Key | Value | What it does |
|---|---|---|
| `bg` | `0x001c140f` | paper behind the whole screen |
| `fg` | `0x00e6d6cb` | ink for the text |
| `border_fg` | `0x00c0442b` | the accent for the box's border, which `hide_borders` hides |
| `error_fg` | `0x01c0442b` | errors in the accent, bold |
| `hide_borders` | `true` | no border around the box |
| `blank_box` | `true` | the box filled with paper, so an animation does not show through it |
| `bigclock`, `bigclock_12hr` | `en`, `false` | a large 24-hour clock |
| `clock` | `%A, %-d %B` | the date as "Tuesday, 13 October" |
| `box_title` | the hostname | the name over the box |
| `text_in_center` | `true` | the text centered in the box |
| `lang` | `en` | English labels |
| `animation` | `none` | no motion; `ly-setup.sh --anim matrix` writes `matrix` |
| `cmatrix_fg`, `cmatrix_head_col` | `0x00a89484`, `0x01e6d6cb` | with `matrix`: the rain in subtext, its heads in bold ink |
| `cmatrix_min_codepoint`, `cmatrix_max_codepoint` | `0x21`, `0x2f` | with `matrix`: the characters `!` to `/` |
| `dur_file_path` | empty | no `.dur` animation file |

**Never** set `animation = dur`: it faulted the greeter at boot twice on lantern on 2026-07-02 and forced a recovery from an ISO.
`ly-setup.sh` refuses it, and on each run it blanks `dur_file_path` and deletes `/etc/ly/*.dur`, so the animation cannot come back.
`matrix` runs in ly's own process, a different code path, and it is the only motion the script allows.
The greeter shows a change at the next logout.

## The boot assets

`system/boot-screens/gen-boot-assets.py` renders the PNGs from `house-palette.sh` and a serif font.
The committed files are set in Fraunces (OFL), the variable font from the Google Fonts repository: `https://github.com/google/fonts/raw/main/ofl/fraunces/Fraunces%5BSOFT,WONK,opsz,wght%5D.ttf`.
The render of 2026-10-20 used the file with sha256 `177ff6c0f14e5550a3c624247cd1189611d4eb65d000b14944c63d967958abbb` and Pillow 13.0.0, and with them it writes the committed PNGs byte for byte.
I fetch the font into a scratch directory for a render: the Mac I render on has no Fraunces, and the repo does not keep it.
The script prints the font file, its sha256 and Pillow's version, which go here when they change.
The script sets the font's axes to `opsz` 144, `wght` 600, `SOFT` 100 and `WONK` 1, each held within the font's range.
Without `--font`, it asks `fc-list` for Fraunces, then EB Garamond, Hoefler Text, Iowan Old Style, Baskerville, Charter, Noto Serif and DejaVu Serif.
It prefers a semibold file, then a regular one, and prints the file it used.
With none of them installed, it falls back to Pillow's bitmap font and prints a warning.

| File | Pixels | What |
|---|---|---|
| `plymouth-letterpress/mark.png` | 1 × 1 | one transparent pixel: the splash with no name |
| `plymouth-letterpress/bar.png`, `track.png` | 240 × 1 | the rule in the accent, and its track in subtext |
| `refind-letterpress/background.png` | 2560 × 1440 | the gradient and the grain, with no name |
| `host-marks/<name>/background.png` | 2560 × 1440 | the same page with the name at 112 px in subtext, 96 px in from the bottom-left corner |
| `host-marks/<name>/mark.png` | as the name | the name alone on transparent, the same pixels as that corner |
| `refind-letterpress/selection_big.png`, `selection_small.png` | 144 × 144, 64 × 64 | 1 px accent frames on transparent |
| `refind-letterpress/icons/*.png` | as the source | the mocha icons, recolored; `--icons-from` names another source directory |

The grain moves about 1.5 % of the background's pixels 4 or 6 levels lighter or darker, picked by a random generator seeded with 1.
It leaves the top-left 4 × 4 pixels alone and sets the first one to paper, since rEFInd samples it.
The names are those of the host files whose one-line roles list has `"desktop"`: `hostName` in `modules/hosts/`, and `pc` in `windows/hosts/`, which is the host without `-win` unless the file sets it.
They are `cabin`, `campfire`, `lantern` and `thermos`, and `--name` renders one alone.
Every name sits on one baseline, the font's ascent below the top of its image, so a name with a descender stands where one without does.
With the same font file, a second render writes byte-identical PNGs, and a file whose pixels did not change is not written again.
`--check` lists the main files and each desktop host's two with their sizes, and it exits 1 when one is missing or larger than 300 KB; a folder in `host-marks/` that no host names is listed as stale.
Each Windows desktop host's wallpaper and lock screen is its page, `host-marks/<pc>/background.png` (`windows/roles/desktop.nix`), so a new render is a Windows render input as well.

## The Catppuccin themes

The themes from before Letterpress stay in the repo, and each apply script installs its own on request.
`system/boot-screens/refind-catppuccin/` is catppuccin/refind as of commit e92ad6f (2025-03-01), with its `LICENSE` (MIT, Catppuccin, 2021) and its Mocha flavor alone ([its README](../../../system/boot-screens/refind-catppuccin/README.md)).
Three of its files differ from that commit: `os_linux.png`, a copy of `os_arch.png`, and `mocha.conf` and `background.png`.
`refind-setup.sh --theme catppuccin` installs it with `mocha.conf`, and its mocha icons are the source of the Letterpress icons.
51 of those 90 icons are rEFInd's own stock icons, unchanged, under rEFInd's licenses: mostly CC-BY-SA-3.0, with `os_devuan` under CC-BY-SA-4.0 and `os_endeavouros` under GPL-3.0.
[The rEFInd theme's README](../../../system/boot-screens/refind-letterpress/README.md) lists each icon's license.
`system/boot-screens/plymouth-catppuccin/` is the splash I wrote in Catppuccin Mocha's colors on 2026-07-02, and `plymouth-setup.sh --theme catppuccin` installs it ([its README](../../../system/boot-screens/plymouth-catppuccin/README.md)).

## Use it

```sh
bash system/boot-screens-setup.sh --dry-run                          # each screen's diff; writes nothing, needs no root
python3 system/boot-screens/gen-boot-assets.py --check                 # the committed PNGs and their sizes
python3 system/boot-screens/gen-boot-assets.py --font <Fraunces.ttf>   # renders them again and prints the font file it used
python3 system/boot-screens/gen-boot-assets.py --font <Fraunces.ttf> --name <name>   # one PC's page and mark
sudo bash system/boot-screens-setup.sh                               # rEFInd, Plymouth with a UKI rebuild, ly, one Hyprland session
```

To change the palette:

1. Change the five lines of `system/boot-screens/house-palette.sh`.
2. Change the same colors in `system/boot-screens/plymouth-letterpress/letterpress.script`, in its two background calls and the ink of its message and password text, and in the comment at the top of `system/boot-screens/refind-letterpress/theme.conf`.
3. Render the PNGs again with `gen-boot-assets.py --font`, and commit them with the two files.
4. Render the Windows builds again with `bin/render-windows.sh`, since each PC's page is its wallpaper.
5. On each host, answer yes when `dram apply` asks about the boot look, or run `sudo bash system/boot-screens-setup.sh`.

To add a desktop host:

1. Give it its host file with `"desktop"` in its roles.
   A Windows host whose name is not its host without `-win` sets `pc = "<name>";` on one line.
2. Render its name with `gen-boot-assets.py --font <Fraunces.ttf> --name <name>`; `bin/check.sh` fails until both files are in `host-marks/<name>/`.
3. For a Windows host, render its build with `bin/render-windows.sh <host>`.

To go back to the Catppuccin themes:

```sh
sudo bash system/refind-setup.sh --theme catppuccin
sudo bash system/plymouth-setup.sh --theme catppuccin
```

## Limits

- The boot screens keep washi's colors under each desktop theme.
- The Plymouth script and the comment in `theme.conf` repeat the palette by hand, and nothing compares them with `house-palette.sh`.
- Only the names are Fraunces: rEFInd sets its labels in its built-in font, and Plymouth sets its messages in the initramfs's one Sans font.
- The names are images, so a renamed host shows the plain page until its new name is rendered and released.
- `fillscreen` stretches the 2560 × 1440 page on a screen that is not 16:9, and the splash scales its mark the same way, so the name keeps its place but not its proportions.
- Windows' wallpaper and lock-screen units compare only the picture's path, so a page rendered again at the same path can leave Windows showing its cached copy.
- `boot-screens-setup.sh` installs the Letterpress themes and runs `ly-setup.sh --anim none`, so the Catppuccin themes and the matrix last until the next `dram apply` that runs the hook.
- The WSL clones have no boot screens, and cabin-win's Windows tile hands over to Windows' own boot screens.
