# hosts

[Platforms](../../docs/platforms/README.md) › [Arch Linux](../../docs/platforms/arch/README.md) › Host files

One Nix file per Arch host and WSL clone: its name, roles, hardware flags and address, and nothing else.
`modules/default.nix` turns those flags into the host's configuration ([decision 0006](../../decisions/0006-flake-layout.md)).
Adding a host is adding its file ([The host file](../../docs/platforms/arch/install.md#the-host-file)), its `inventory/<host>/` directory from its first `dram harvest` (`bin/check.sh` §2), and for a desktop host its name rendered in `system/boot-screens/host-marks/<host>/` (§11); [handbook chapter 1](../../docs/records/handbook/01-install.md) and [chapter 2](../../docs/records/handbook/02-first-login.md) walk through it.

## Contents

| File | Host |
|---|---|
| `cabin.nix` | the bench: an AMD and NVIDIA desktop with every role but the opt-in ml-cuda |
| `lantern.nix` | the laptop |
| `campfire.nix` | the recorder, a desktop not installed yet |
| `cabin-wsl.nix` | the Arch clone in WSL 2 on cabin's Windows (`form = "wsl"`) |
| `thermos-wsl.nix` | the Arch clone in WSL 2 on thermos, the travel laptop (`form = "wsl"`) |

## How it is wired here

The file's basename is the host's name everywhere: `/etc/hostname` and `dram.hostName`, the flake's `pj@<host>`, `inventory/<host>/` for its harvested records, and `packages/host-<host>.txt` for a list of its own.

| Reader | What it reads |
|---|---|
| `flake.nix` | every `*.nix` here (`builtins.readDir`), one Home Manager configuration each |
| `install/lib/roles.sh` | the one-line `roles = [ … ];`, with grep, and `form`, `address` and the `wsl` values ([decision 0009](../../decisions/0009-roles-and-host-shape.md)) |
| `dram` | the host's own file, by `/etc/hostname`: it refuses a metal host file inside WSL and a clone's file outside it |
| `bin/check.sh` | §2: each file has its `inventory/<host>/`; §11: each sets `hostName`, a one-line `roles`, `isLaptop` and `gpu` |
| `bin/release.sh` | `address`, the Mac's ssh name for the host it pushes the release to |
| `bin/push-host.sh --wsl` | a clone's `form` and `wsl.windowsHost`, the PC that receives its bundle |
| `windows/lib.nix` | a clone's file, for the Windows PC that carries it (`windows.wsl.clone`) |

Files other than `*.nix` are never read, so this README changes no host.
`bin/forget-host.sh <host>` removes a host's file and its records together.
