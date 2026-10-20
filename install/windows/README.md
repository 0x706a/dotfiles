# Windows install and payload

[Platforms](../../docs/platforms/README.md) › [Windows](../../docs/platforms/windows/README.md)

Everything a Windows PC takes from this repo besides its rendered build: the answer file that installs it, the scripts that converge it, the WSL clone's settings, and the pinned fonts and pointer.
The build itself is rendered from `windows/` ([renderer](../../docs/platforms/windows/renderer.md)).

| | |
|---|---|
| Needs | a Windows 11 ISO and a removable USB stick for the install; Windows' OpenSSH and an administrator login for the converge; bash, python3, curl and bsdtar on the Mac or Arch; tested on cabin-win 2026-10-12 |
| Copy alone | the answer file yes, after changing its names and locale; `apply-windows.sh` needs a build in this repo's manifest format |
| License | MIT; `upstream/` holds third-party theme sources under their own licenses |

## What it needs

- For the install: `autounattend.xml` and the `dram-windows` folder on a removable FAT32 stick beside a Windows 11 ISO; Setup reads an answer file only from a removable drive.
  In that folder, the Mac's public key as `authorized_keys` and `windows/units/sshd-keys-only.ps1` as `units\sshd-keys-only.ps1` let the first sign-in open OpenSSH to the Mac, keys only.
- For the converge: a committed build in `windows/build/<host>/`, the staging library `install/lib/windows-stage.sh`, and Windows' OpenSSH with the Mac's key in `C:\ProgramData\ssh\administrators_authorized_keys`.
- Not needed: Nix on the Mac or on the PC; the build is committed.

## Copy it alone

1. Copy `autounattend.xml` and `dram-windows/firstlogon.ps1`.
2. Change the computer name (CABIN-WIN), the time zone (Eastern Standard Time), the local administrator (pj) and the locales; the first-logon script's app list is at its section 3.
3. Put both on a removable FAT32 stick, with `firstlogon.ps1` in a `dram-windows` folder, and boot the Windows ISO beside it.
4. Setup asks only for the edition and the disk; the first sign-in runs `firstlogon.ps1`, whose log is `C:\Windows\Setup\Scripts\dram-windows\firstlogon.log`.
   Its section 5 opens OpenSSH only when the stick also carries a public key as `dram-windows\authorized_keys`, and makes sshd take keys only when it carries this repo's `windows/units/sshd-keys-only.ps1` as `dram-windows\units\sshd-keys-only.ps1`.

## How it is wired here

The Windows side of the repo is split in two by one rule.
Every file under `windows/` except its Markdown pages and `build/` is a render input, read by Nix, so an edit there makes each build stale until `bin/render-windows.sh` renders it again.
This folder holds what that declaration points at: the install media, `dram.ps1` and the scripts it runs, the pins, and the generated look.
A file here reaches a PC only when a role stages it by path, and each build's `inputs.json` lists the files here that its render read.

| File | What it does | Branch |
|---|---|---|
| `autounattend.xml` | installs Windows 11: English (US), the name, US Eastern time, the UTC clock, Fast Startup off, no automatic device encryption, the local administrator pj, one automatic sign-in that runs `firstlogon.ps1`, which opens OpenSSH to the Mac, keys only, when the stick carries the Mac's key | [Windows](../../docs/platforms/windows/README.md#install-a-windows-pc) |
| `dram-windows/` | `dram.ps1`, the converge and its phase scripts ([dram-windows/README.md](dram-windows/README.md)) | [dram.ps1](../../docs/platforms/windows/dram-ps1.md) |
| `apply-windows.sh` | stages a build over SSH from the Mac or Arch, checks every file's sha256, and runs `converge.ps1` on the PC | [dram.ps1](../../docs/platforms/windows/dram-ps1.md) |
| `wslconfig` | the PC's `%UserProfile%\.wslconfig` for the WSL clone, one host's sizes per `#:` row; the `wsl` role fills its body for the PC | [WSL](../../docs/platforms/wsl/README.md) |
| `wsl-image.pin` | the official Arch WSL image the clone is made from, URL and sha256, verified against its Sigstore bundle by `bin/pin-wsl-image.sh` | [WSL](../../docs/platforms/wsl/README.md) |
| `fonts.pin`, `fonts.lock` | the house fonts the build stages, pinned by sha256 | [Design](../../docs/design/README.md) |
| `cursors.pin`, `cursors.notice` | Arch's Adwaita pointer for Windows, pinned, with its license notice | [Design](../../docs/design/README.md) |
| `modules.pin` | the shell's PowerShell modules (PSFzf), each a PowerShell Gallery package pinned by sha256 | [Terminal](../../docs/design/shell-and-bars/terminal.md#windows) |
| [`letterpress/`](letterpress/README.md) | the generated per-app themes and the Zebar pack, written by `bin/gen-windows-look.py` | [Design](../../docs/design/README.md) |
| `fancyzones-layout.json` | FancyZones' Letterpress layout, two columns, which `look.ps1` keeps among the user's custom layouts; hand-written, since nothing in it comes from the palette | [Zebar masthead](../../docs/design/shell-and-bars/zebar.md#limits) |
| [`upstream/`](upstream/README.md) | the third-party theme sources the generator starts from | [Design](../../docs/design/README.md) |

`tests/windows-vm.sh` installs the ISO with the answer file in a VM on cabin first; its replacement of the windowsPE block between the `dram:pe` markers is the only change it makes.
`tests/windows-push.sh` checks `apply-windows.sh` and the push against a stand-in ssh, in `bin/check.sh` §19.
`letterpress/` takes no hand-written file: `bin/gen-windows-look.py --check` fails on any file it didn't write, and a plain run deletes it.

## License

MIT, Patrick Jordan, for what I wrote here.
`upstream/` holds Mumble's dark theme (Unlicense, with its LICENSE), and Notepad++'s and Wireshark's default theme files, under the GPL as their projects ship them.
