# macs

[Platforms](../../docs/platforms/README.md) › [macOS](../../docs/platforms/macos/README.md) › Mac files

One Nix file per Mac: its name, login, roles and hardware flags, as a host file holds them.
`flake.nix` builds each into a Home Manager configuration for aarch64-darwin, `<user>@<mac>`, from the same modules as the hosts ([decision 0030](../../decisions/0030-mac-user-layer.md)).

## Contents

| File | Mac |
|---|---|
| `lodge.nix` | the MacBook Pro where I edit, check and release |

## How it is wired here

The files sit outside `modules/hosts/` on purpose.
Every reader of that folder takes a file there for an Arch host: `install/lib/roles.sh` installs its roles with pacman, `bin/release.sh` and `bin/push-host.sh` push releases to it, `dram` checks it against the platform, and `bin/check.sh` §2 and §11 want its `inventory/<host>/` and its boot-screen mark.
Here only `flake.nix` reads the files, with `builtins.readDir`, and `bin/mac-switch.sh` looks for the Mac's own by its `LocalHostName`.
A Mac takes none of the roles whose Home Manager side is Linux's (desktop, gaming, creator, recording, ml), and `modules/mac.nix` fails the evaluation of one that does.
`bin/check-register.py` reads `modules/*.nix` and not this folder, so a Mac's packages go in `modules/mac.nix`, never in its file here.
Files other than `*.nix` are never read, so this README changes no Mac.
