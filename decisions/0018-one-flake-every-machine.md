# 0018: One flake for every machine

[Platforms](../docs/platforms/README.md) · proposed 2026-10-11 · amended 2026-10-12 · amended 2026-11-28

One repository and one flake describe every machine I own, each OS taking what Nix can declare there; the cost is a module tree that grows one OS family at a time.

## Context

I want Nix to apply to all my machines, while the core of this repo stays my Arch Linux, declared and riced.
The question was whether the other machines belong in projects of their own.
The fleet (docs/platforms/README.md): cabin (Arch + a bench of Windows, Debian,
Fedora, NixOS), lantern (Arch, travel), thermos (Windows, travel), lodge (macOS), campfire
(the recorder, Arch, later), a Steam Deck (SteamOS, much later).

## Decision (proposed)

Keep it **one repository and one flake**. Nix flakes are built to describe many machines;
splitting into repos would duplicate the shared modules (shell, git, editor, themes) that
are the point of having one config. The Arch system layer stays as it is.

| Machine / OS | What Nix can declare | Output in flake.nix |
|---|---|---|
| Arch (cabin, lantern, campfire) | the user layer (Home Manager) | `homeConfigurations."<user>@<host>"` |
| Debian, Fedora on cabin's bench | the same user layer | `homeConfigurations."pj@cabin-debian"` … |
| NixOS on cabin's bench | the whole system + Home Manager | `nixosConfigurations.cabin-nixos` |
| macOS (lodge) | the user layer, Home Manager standalone (no nix-darwin; [0030](0030-mac-user-layer.md)) | `homeConfigurations."pj@lodge"` |
| SteamOS (the Deck) | the user layer in /home (Nix installs on SteamOS's read-only root) | `homeConfigurations."deck@smores"` |

Shared modules (shell, git, editors, the theme palette) would move into a common
subfolder of modules, with one subfolder per OS family beside it (Arch, macOS, NixOS). The Arch rice
stays the reference; the others take what applies.
NixOS-WSL is not part of this: it was struck on 2026-10-12 ([D139](log.md#d139)).
Windows has no row since 2026-11-28: its outputs, `windowsConfigurations` and the WSL clones of [0021](0021-wsl-clone.md), left with Windows and are kept at the tag `windows-final` ([D222](log.md#d222)).
macOS may still come, as the lodge row has it.

## Consequences

- lodge would get Nix (and nix-darwin): a change to the Mac I approve when this starts; until
  then the Mac only edits and releases.
- `bin/check.sh` and the nixos/nix container check would evaluate every output.
- Not started until Arch runs on cabin and lantern.

## How it is checked

`nix flake check --all-systems --no-build` evaluates every output that exists: the Arch homes.
Nothing checks the outputs that are not built yet.

## History

- 2026-10-11: proposed, for after the Arch rollout.
- 2026-10-12: amended: the Windows row built by [0020](0020-windows-from-the-flake.md) (accepted 2026-10-12) and the WSL row by [0021](0021-wsl-clone.md); NixOS-WSL struck ([D139](log.md#d139)).
- 2026-11-28: amended: the Windows and WSL rows went with Windows, whose outputs the tag `windows-final` keeps ([D222](log.md#d222), [D230](log.md#d230)); the flake declares the Arch hosts, and macOS may join them later.
- 2026-11-28: amended: the macOS row is Home Manager alone, `pj@lodge`, applied after the Mac's move to macOS 27 ([0030](0030-mac-user-layer.md), [D241](log.md#d241)); nix-darwin is not used.
