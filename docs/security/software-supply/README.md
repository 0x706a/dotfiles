# Software supply

[Security](../README.md) › Software supply

What gets onto a host, and through which channel: Arch's signed repos, my own signed `[dram]` repo for everything that came from the AUR, verified Flatpaks from Flathub, and Nix packages pinned by `flake.lock`.
Every installed name has a verdict against three rules, and every download the repo makes itself is pinned by a hash, a commit or a key.
The Arch hosts carry all of it.

| Branch | What it does | Code | Copy alone |
|---|---|---|---|
| [Register](register.md) | one verdict per installed name against FOSS, Origin and Community, and the waivers | `packages/register.tsv`, `bin/check-register.py` | yes: the checker, with your own rows |
| [Integrity](integrity.md) | asks whether what is on disk is what the packages shipped, and whether a binary could have come from its source | `dram doctor --supply`, `bin/repro.sh` | `bin/repro.sh` yes, on Arch |
| [Pins](pins.md) | lists every download the repo makes and what pins it | `flake.lock`, `install/iso.pin`, `install/nix-install.sha256`, `pkgbuilds/*/PIN`, `.github/workflows/` | the pattern, not the pins |

The `[dram]` repo itself (the vendored recipes, the build chroot, the signing key) is a Toolchain page: [packaging](../../toolchain/packaging/README.md) and `pkgbuilds/README.md`.

## The channels

| Channel | What guards it | Left open |
|---|---|---|
| Arch's core, extra, multilib | pacman checks every package and database signature against Arch's keyring; mirrors from a shipped list (`install/mirrorlist`) | a signature proves who signed, not what is inside ([Integrity](integrity.md#limits)) |
| `[dram]`, my own repo | every AUR recipe vendored into `pkgbuilds/`, its diff read on every bump; built in a clean chroot on cabin; signed; `SigLevel = Required DatabaseRequired`; listed above `[core]`, and `dram pkgs check` refuses a name that shadows an official package | the trust is in the git history of `pkgbuilds/` and the chroot build, not in the key |
| the AUR | never built on a host: a package from the AUR is vendored into `pkgbuilds/`, and no AUR helper is installed ([decision 0005](../../../decisions/0005-own-package-repo.md)) | |
| Flathub | verified apps only, least-privilege overrides, no other remote; `dram doctor --supply` checks the remotes | Flatpak is a sandbox, not provenance |
| Nix | `flake.lock` pins every input by revision and hash; binaries come from `cache.nixos.org` under its signing key | |
| vendor self-updaters: Steam, the Jagex Launcher, Spotify | waived ([Register](register.md#waivers)) | their binaries are trusted at launch, not at install |
| update plumbing: `checkupdates`, reflector, arch-audit, the keyring sync | read-only; pacman still checks every signature | |
| CI (`.github/workflows/`) | every action pinned to a commit, `shfmt` checked against its release checksums before it runs | it runs only once the repo has a remote |

A recipe update shows its diff in `dram pkgs update`, and that diff gets read.
What would have caught every AUR incident of 2025 and 2026: an unexplained extra file in `source=`, any change to an `.install` file, `sudo`, `/tmp`, `npm install` or `curl` in a build or install step, and a maintainer change on a package you did not expect to change.

## How the branches fit

The register decides what may be installed.
The pins fix which bytes arrive.
Integrity checks what landed.
`bin/check.sh` runs the register's check (§15) and the `[dram]` manifest and pins (§12, `dram pkgs check`) on every run, on the Mac too.
`dram update` ends with `dram doctor --brief`, which runs the supply checks on the host.
The rules: [decision 0013](../../../decisions/0013-software-rules-and-waivers.md); the own repo: [decision 0005](../../../decisions/0005-own-package-repo.md).

## Operating it

Adding or removing a package, and its register row: [handbook chapter 7](../../records/handbook/07-packages.md).
Monthly: `bin/repro.sh` on a host, and the register's `pass-flag` rows and waivers that come due ([handbook chapter 3](../../records/handbook/03-cadence.md)).
