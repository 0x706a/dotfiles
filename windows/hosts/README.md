# hosts

[Platforms](../../docs/platforms/README.md) › [Windows](../../docs/platforms/windows/README.md) › Host files

One Nix file per Windows PC: its roles on one line, its address and user for the push, and the settings that concern that PC alone.
The flake evaluates each one as `windowsConfigurations.<host>`, and `bin/render-windows.sh` renders it into `windows/build/<host>/`.

## Contents

| File | PC |
|---|---|
| `cabin-win.nix` | Windows 11 Pro on cabin's 1 TB SATA disk, beside Arch on the same PC |
| `thermos.nix` | the travel laptop, with Windows 11 Pro alone on its disk |

## How it is wired here

The file's basename is the host's name everywhere: `windows.host` in the file (the render refuses another), `windows/build/<host>/`, `packages/winget/host-<host>.txt` for the PC's own list, and the `HostKeyAlias` the Mac's ssh uses for the PC.
The PC's name without `-win` (cabin-win to cabin) is the name the Arch side and `dram.ps1` use for the same machine.
It is `windows.pc`, which a file sets as `pc = "<name>";` on one line only when the PC's name is something else; the wallpaper, the lock screen and the sign-in screen show it in their corner.
`dram.ps1`, `HostKeyAlias` and the wsl role's pairing with the WSL clone do not read `windows.pc`: they always take the host without `-win`.
Zebar's bar does the same at run time: it shows the computer name in lower case without `-win`.

| Reader | What it reads |
|---|---|
| `windows/default.nix` | every `*.nix` here, each with the option set, every role file and `windows/packages.nix` |
| `bin/render-windows.sh` | the `*.nix` names: the hosts it renders, and `--check` fails a host without a build or a build without a host |
| `install/lib/windows-host.sh` | `address` and `user`, for `bin/push-windows.sh`, `bin/win.sh` and `bin/forget-host.sh` |
| `system/boot-screens/gen-boot-assets.py`, `bin/check.sh` §11 | `roles` and `pc`, else `host`: each desktop PC's name to render into `system/boot-screens/host-marks/` |

Files other than `*.nix` are never read, and `bin/render-windows.sh --check` skips Markdown, so this README changes no build.
`bin/forget-host.sh --windows <host>` retires a PC: its host file, its build, its `host-<host>.txt` list and each unit only it names.
