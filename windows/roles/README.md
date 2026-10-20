# roles

[Platforms](../../docs/platforms/README.md) › [Windows](../../docs/platforms/windows/README.md) › [Renderer](../../docs/platforms/windows/renderer.md)

The settings of each Windows role: registry values, Script units, staged files, scripts and Start's pins.
A role exists when its list `packages/winget/<role>.txt` does, and a role with settings also has a file here.

## Contents

| File | Role |
|---|---|
| `base.nix` | every PC: Microsoft's privacy switches, the hardening beside Arch's (sshd keys only, Defender, the firewall), the shell, the keyboard, and the converge's own passes |
| `desktop.nix` | a PC with a screen: the Letterpress look, the fonts and pointer, the masthead, the seal |
| `chat.nix`, `college.nix`, `office.nix` | Start's pins, and no settings of their own |
| `creator.nix` | OBS with its virtual camera and background removal |
| `dev.nix` | the editor, which reaches the WSL clone |
| `gaming.nix` | the game launchers |
| `wsl.nix` | the PC's Arch clone in WSL 2: the features, `.wslconfig`, the distro and its receive task ([decision 0021](../../decisions/0021-wsl-clone.md)) |

The sysadmin and re-lab roles have a list in `packages/winget/` and no file here.

## How it is wired here

`windows/default.nix` loads every `*.nix` here for every host, and each file sets `windows.role.<role>`, which counts only on a host whose roles line names the role.
The options each file may set are declared in `windows/options.nix`, and `windows/lower.nix` turns the roles a host plays into units.
A host takes one setting of a role back in its own file, with `lib.mkForce null` on that entry.
Every file here is a render input, so an edit to one makes each build stale until `bin/render-windows.sh` renders it again; this README is not one.
