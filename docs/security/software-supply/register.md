# The software register

[Security](../README.md) › [Software supply](../README.md#software-supply) › Register

The register is how [the software rules](../../glossary.md) are kept: `packages/register.tsv` holds one verdict per name this repo installs.
The three rules are free software, no control from Russia or China, and a living community; an exception is a [waiver](../../glossary.md) with a re-check date.
`bin/check-register.py` fails the repo when an installed name has no verdict, a waiver is past its date, or a forbidden name is declared.
It warns from 30 days before a waiver's date.
The rules and why they exist: [decision 0013](../../../decisions/0013-software-rules-and-waivers.md).

| | |
|---|---|
| Code | `packages/register.tsv`, `bin/check-register.py`; `bin/check.sh` §15 runs the checker |
| Runs on | the Mac and any host, at every `bin/check.sh`; `dram apply --dry-run` shows the verdicts of what it would install |
| Needs | Python 3 alone (standard library) |
| Decided in | [0013](../../../decisions/0013-software-rules-and-waivers.md), and the log rows in [Decisions](#decisions) |

## The rules

| Rule | Passes when |
|---|---|
| FOSS | the shipped artifact has an OSI-approved license or one the FSF lists as free (ly's WTFPL, the Vim license). A `-bin` repack of free source passes; a proprietary binary does not |
| Origin | no controlling company, foundation or funder is headquartered in Russia or China, and the people who led the last 12 months of commits are not documented as based there. Hardware is out of scope unless its required software fails the rule |
| Community | two of four: in Arch's core or extra, or verified on Flathub; two or more active maintainers, or a steward organization; a release in the last 12 months; a public tracker that answers |

Evidence is documented facts only: profile location fields, project sites, registries, the news.
A name is never evidence of where a person lives.
Origin judges the people and the entity who lead a project, so one contributor in Russia or China inside a large project is noted and does not fail it.
A project whose leaders publish no location is "Origin unclear", and I rule each one myself, case by case.

## Reading a row

Four TAB-separated columns: the name, the verdict, the re-check date of a waiver (else `-`), and a note with the evidence.

| Verdict | Means | `bin/check.sh` |
|---|---|---|
| `pass` | passes all three rules | quiet |
| `pass-flag` | Origin unclear, accepted by a ruling | quiet; re-checked at the monthly review |
| `waiver` | fails a rule and stays, signed, with a re-check date | warns from 30 days before the date, with the date; fails once the date has passed |
| `swap` | decided to go; the note says what replaces it | warns; fails under `CHECK_ROLLOUT=1` |
| `pending` | waits for a ruling | warns; fails under `CHECK_ROLLOUT=1` for an Arch name |
| `fail` | forbidden: listed to block it | fails when anything declares it |

A note gives the license, who leads the project and where (as published), how many of the four Community criteria it meets, and any ruling with its date and decision ID.
A name with the prefix `manual:` is what no list declares.
It is a launcher a script installs (`manual:battle.net`, `manual:hytale`), a game Steam installs (`manual:helldivers-2`), or an editor extension (`manual:open-remote-ssh`).
It can also be what must never be installed by any route (`manual:curseforge`).
Its verdict and its waiver date count like any other row's, and no list needs to declare it.

The Mac's names carry a prefix too, `brew:<formula>` or `cask:<cask>`, each from a line of `packages/brew/Brewfile`.
A note that starts `= <name> (Arch)` makes a Mac row the twin of that Arch row, held to the same verdict and date.
Any other prefix fails: the Windows names, `winget:<id>` and `msstore:<id>`, left with Windows on 2026-11-28.

## Add a package

1. Score it against the three rules with documented facts; the note says what you found.
2. Add the manifest line and the register row in the same commit.
   The manifest line goes in `packages/<list>.txt`, `packages/roles/<role>.txt`, `packages/flatpak/<role>.txt`, `packages/brew/Brewfile`, or a `home.packages` line in `modules/`.
   What a script or a store installs gets a `manual:<name>` row instead.
3. An unclear Origin goes in as `pending` until I rule it.
4. Run `bash bin/check.sh`; §15 must say every declared name has a verdict.

A name the register lists that nothing declares is a warning: drop the row, or mark it `fail` to forbid it.

## Waivers

The register is also the waiver register: each waived name has a row with its re-check date, and the checker fails an expired one.
From 30 days before a date, every `bin/check.sh` warns with the waivers that fall due, listed by date.
That gives a month to re-check, because on the day after the date the waiver fails every check, and with it every release.
On 2026-11-28 the register carries 17 waivers.
One of them is the Mac's, for macOS itself, and it is warned and failed on a line of its own (`Mac:`).

| Waived | Rule failed | Scope | Signed | Re-check |
|---|---|---|---|---|
| Steam; NVIDIA's driver userspace; firmware and CPU microcode; Spotify; the Jagex Launcher; nmap; CUDA and cuDNN | FOSS | as each row says; CUDA only in the opt-in `ml-cuda` role | 2026-10-10 ([D6](../../../decisions/log.md#d6)) | 2027-10-10 |
| playerctl | Community: no release since 2021 | desktop | 2026-10-11 | 2027-04-11 |
| unzip, only as winetricks' dependency | Community and license | the Wine role | 2026-10-12 | 2027-10-12 |
| Battle.net on Arch, through umu-launcher | FOSS | cabin | 2026-11-28 ([D216](../../../decisions/log.md#d216)) | 2027-10-12 |
| Hytale's launcher on Arch, Hypixel's Flatpak bundle pinned by sha256 (`manual:hytale`) | FOSS | cabin | 2026-11-28 ([D219](../../../decisions/log.md#d219)) | 2027-10-12 |
| Helldivers 2 on Arch, through Steam and Proton, its Easy Anti-Cheat with no kernel driver | FOSS | cabin | 2026-11-28 ([D220](../../../decisions/log.md#d220)) | 2027-10-19 |
| macOS: no FOSS OS runs on the M4 Pro ([macOS](../../platforms/macos/README.md#the-software-rules-on-the-mac)) | FOSS | lodge | 2026-11-28 | 2027-11-28 |

Two waivers have no row, because no list installs them as a package:

| Waived | Rule failed | Scope | Signed | Re-check |
|---|---|---|---|---|
| the Discord service behind Vesktop (the client itself passes) | FOSS | desktop | 2026-10-10 ([D6](../../../decisions/log.md#d6)) | 2027-10-10 |
| tools a course requires (MATLAB, Quartus, Vivado and the like) | FOSS | per tool and per term | 2026-10-10 ([D6](../../../decisions/log.md#d6)) | the end of each term |

The waiver for Windows 11 and the closed software tested inside it lapsed when Windows left on 2026-11-28.
The Windows side of every waiver that named cabin-win or thermos lapsed with it.
A waiver class for tools a job mandates is still a proposal ([Decisions](#decisions)).

## Origin rulings

Each project whose leaders publish no location gets a ruling: accept (its row becomes `pass-flag`) or swap.
The evidence for each installed one is in its register row; a ruled project that nothing installed on 2026-10-13, such as SageMath, or FFmpeg as a dependency, has none.

| Ruled | Accepted |
|---|---|
| 2026-10-10 | yazi; strace (the maintainer's older profile named a Moscow employer, his 2026 profile does not); SageMath (one of several leaders lists Beijing, no steward in China); Logisim-evolution (Swiss leaders); the emulator group: Dolphin, PCSX2, xemu, RetroArch, RPCS3, shadPS4, Cemu, melonDS, mGBA, Flycast, MAME, ares, Supermodel, Xenia Canary, PrimeHack ([decision 0016](../../../decisions/0016-emulation-set-and-flatpak.md)) |
| 2026-10-11, base and desktop | FFmpeg, wireguard-tools, LibreWolf, socat, wl-clipboard, fzf, zoxide, git-delta, direnv, udiskie, gsimplecal, mission-center, thunar-archive-plugin, EB Garamond, Vesktop, libva-nvidia-driver, blueman, man-pages, diffoscope |
| 2026-10-11, gaming and dumping | MangoHud, game-devices-udev, redumper, xdvdfs, v4l2loopback-dkms |
| 2026-10-11, re-lab | pwndbg, pwntools, unicorn, capstone, jadx, OpenOCD, minicom, the PS2 and PSP Ghidra loaders, UEFITool |
| 2026-10-11, creator, dev, college, office | gpu-screen-recorder, MediaInfo, v4l-utils, VSCodium, Open Remote - SSH, Neovim, ngspice, Verilator, GTKWave, Xournal++, Anki, PDF Arranger, OCRmyPDF, Yate, just, ShellCheck, pre-commit, nvtop, avrdude, gnuplot |
| 2026-10-11, the YubiKeys | age-plugin-yubikey ([D38](../../../decisions/log.md#d38)) |
| 2026-10-12 | RuneLite, VLC (the SageMath precedent), Transmission; the Epic and Ubisoft launchers with a flag; PawnIO ([D124](../../../decisions/log.md#d124)); KiCad and LibreOffice with a flag, each with one documented core contributor in Moscow ([D139](../../../decisions/log.md#d139)) |

The rows of the rulings for Windows apps left the register with Windows on 2026-11-28; the tag `windows-final` keeps them.

Not every unclear project was accepted:

| Outcome | Projects |
|---|---|
| swapped | duf (Community: no commits in a year), 2026-10-11; qBittorrent (a lead with no location and a yandex.ru address), swapped for Transmission on 2026-10-12 |
| skipped, 2026-10-11 | flashprog (flashrom passes), Tenacity (Ardour and Kdenlive cover it), the Switch Ghidra loader (no Switch work) |
| left `[dram]` instead of being ruled | the lib32 Wine libraries |
| settled without a ruling, because nothing installs them | Rizin, Cutter, Logseq, OnlyOffice, Decky Loader, vkBasalt, the ChimeraOS session originals, Eden, Ryubing, Citron NEO, EmuDeck itself, GEF, Fava, Paperless-ngx, DocuSeal, OpenSign, aichat, mono, uwsm, wlogout, paru, Bibata, picocom, and the console-side homebrew tools |
| never ruled | sane-airscan and unpaper for the office role; their lines stay commented out in `packages/roles/office.txt` until they are |

Noted and not ruled: libfido2 and pam-u2f pass, although their second maintainer publishes no location.
He commits from a Yubico address, and Yubico AB is Swedish with no staff reported in China or Russia.
Transitive dependencies with no published location (python-pskc through ykman, libcbor through libfido2) are not scored.

## Never added

These are known failures for the planned roles, each forbidden by a `fail` row where it has a package name:

- Audacity (a Russian-founded owner);
- OnlyOffice, WPS Office, Logseq, AFFiNE, showmethekey;
- DuckStation, BigPEmu, the Model 2 emulator, and the libretro cores with non-commercial licenses;
- model weights from Chinese labs.

The Windows never-add list, the `fail` rows of the Windows section, left with Windows on 2026-11-28, and the tag `windows-final` keeps it.
Its `manual:` rows for what can reach an Arch host stayed:

- CurseForge's client, the Steam client mods Millennium and SFP, Spicetify, and RustDesk;
- the games ruled out on Origin or for their anti-cheat: Marvel Rivals, the Riot client, WARDOGS and Delta Force.

## Copy it alone

1. Copy `bin/check-register.py` and start `packages/register.tsv` empty: the rows are my verdicts, not yours.
2. Point `declared()` at your own package lists. It reads `packages/*.txt`, `packages/roles/*.txt`, `pkgbuilds/manifest.txt` minus `pkgbuilds/BUILD-ONLY`, `packages/flatpak/*.txt`, `packages/uv/*.txt`, `packages/ghidra-extensions.tsv` and the `home.packages`, `programs.*` and `${pkgs.<name>}` references in `modules/*.nix`.
3. Run `python3 bin/check-register.py --list`: every declared name with its source and verdict, `-` where a row is missing.
4. Add a row per name until `python3 bin/check-register.py` exits 0.

The Mac's half reads `packages/brew/Brewfile`, and without it reports nothing.

## How it is checked

`bin/check.sh` §15 runs `bin/check-register.py`, which fails on:

- a declared name without a row, an unknown verdict, or a duplicate row;
- a waiver without a date or past it;
- a declared name marked `fail`;
- a Mac twin that disagrees with its Arch row, or a Brewfile line that is not one `brew` or `cask` entry;
- a row name with a prefix other than `manual:`, `brew:` or `cask:`.

It warns on each waiver whose date is 30 days away or less.
`python3 bin/check-register.py --today <YYYY-MM-DD>` shows what falls due or lapses by a given day.
`tests/register-waivers.sh` proves the 30 days and the day after against a register of its own.
`CHECK_ROLLOUT=1 bash bin/check.sh`, run before a machine is rebuilt, turns the `swap` and `pending` warnings into failures.
The monthly review re-checks every `pass-flag` row and every waiver whose date comes due.

## Decisions

| Decision | Status | Log |
|---|---|---|
| Every package passes three rules or carries a signed waiver | decided 2026-10-10 | [D1](../../../decisions/log.md#d1) |
| An unclear Origin is ruled case by case, and an accepted project becomes `pass-flag` | decided 2026-10-10 | [D13](../../../decisions/log.md#d13) |
| A license the FSF calls free passes the FOSS rule | decided 2026-10-10 | [D14](../../../decisions/log.md#d14) |
| The lib32 Wine libraries left `pkgbuilds/` | decided 2026-10-11 | [D31](../../../decisions/log.md#d31) |
| The Windows swaps and never-add list as `fail` rows | decided 2026-10-12; left with Windows | [D61](../../../decisions/log.md#d61), [D175](../../../decisions/log.md#d175) |
| A waiver class for tools a job mandates | proposed | [D128](../../../decisions/log.md#d128) |
| The Windows 11 waiver | lapsed 2026-11-28 | [D148](../../../decisions/log.md#d148) |
| Battle.net runs on cabin's Arch through umu-launcher | decided 2026-11-28 | [D218](../../../decisions/log.md#d218) |
| Windows leaves cabin, and its side of each waiver lapses | decided 2026-11-28 | [D222](../../../decisions/log.md#d222) |
| The register drops its Windows rows; `manual:` means what no Arch list declares | decided 2026-11-28 | [D225](../../../decisions/log.md#d225) |
