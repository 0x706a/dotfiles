# dotfiles

The whole setup of my own computers in one repo: the installer, the packages, the system and desktop configuration, and the look.
It runs two Arch Linux PCs, cabin and lantern, and I edit it on lodge, my Mac.
It is public so that anyone can see how the machines are built and take the parts they want.
It names my machines, my login and my keys, so it is not meant to be installed whole.
Instead, each folder's README says how to copy its part alone.
Every screen shares one look, [Letterpress](docs/glossary.md#letterpress): a printed page, one accent color, and words in place of icons.

## How it works

I change the repo only on the Mac, and each Arch PC, a [host](docs/glossary.md#host), applies what I [release](docs/glossary.md#release).
A host has two layers.
Home Manager, a Nix tool, owns the home folder: `~/.config`, the command-line tools and the look.
That is [the user layer](docs/glossary.md#user-layer).
The rest is [the system layer](docs/glossary.md#system-layer): package lists and root scripts, chosen by the [roles](docs/glossary.md#role) each host takes.
[The `dram` command](docs/glossary.md#dram-command) applies both on each host.
A package that would come from the AUR or a vendor comes from [the `[dram]` repo](docs/glossary.md#dram-repo) instead.
That is a signed pacman repo, which cabin builds from recipes I have read.

```mermaid
flowchart LR
  edit["edit on lodge"] --> check["bin/check.sh"] --> release["bin/release.sh"] --> push["bin/push-host.sh"]
  push --> update["dram update on a host"] --> apply["dram apply"] --> doctor["dram doctor"]
```

[How it works](docs/how-it-works.md) is the whole picture on one page, with what each step does and what happens when one fails.
The words this repo uses in its own sense are in the [glossary](docs/glossary.md).

## Machines

| Name | Hardware | Runs | Job |
|---|---|---|---|
| cabin | desktop, Ryzen 9 5950X, RTX 3080 Ti | Arch Linux, on all four disks | the desktop, with every role but the opt-in ml-cuda; builds and signs the `[dram]` repo |
| lantern | laptop, Intel Tiger Lake | Arch Linux, its disk encrypted | the travel Arch machine |
| lodge | MacBook Pro | macOS | where I edit, check and release this repo; not a host |
| campfire | 32 GB, RTX 3060, a capture card | Arch Linux | the recorder; not built yet |
| thermos | Lenovo L14 | Windows 11 | the travel Windows machine; not managed here since 2026-11-28 |

Windows 11 on cabin and thermos was managed here until 2026-11-28.
The tag `windows-final` keeps that work, and a Windows PC managed here again starts from it ([D222](decisions/log.md#d222)).
How each platform's machines are installed and kept: [Platforms](docs/platforms/README.md).

## Take a piece

Most folders stand on their own.
Each one's README opens with a [fact box](docs/glossary.md#fact-box): what the part needs, whether it can be copied without the rest of this repo, and its license.

| Piece | Where | Needs |
|---|---|---|
| Letterpress Waybar masthead | [`dotfiles/.config/waybar/`](dotfiles/.config/waybar/README.md) | Waybar under Hyprland, four fonts, a palette file, three scripts |
| 23 themes and their generators | [`dotfiles/.config/themes/`](dotfiles/.config/themes/README.md), [`bin/gen-*.py`](bin/README.md#generators) | Python 3 |
| rEFInd and Plymouth themes | [`system/boot-screens/refind-letterpress/`](system/boot-screens/refind-letterpress/README.md), [`system/boot-screens/plymouth-letterpress/`](system/boot-screens/plymouth-letterpress/README.md) | rEFInd, Plymouth |
| Firewall and host hardening | [`system/nftables.conf`](system/nftables.conf), [`system/harden.sh`](system/harden.sh) | Arch, nftables |
| Secure Boot with your own keys | [`system/secureboot-setup.sh`](system/secureboot-setup.sh), [`system/secureboot-test.sh`](system/secureboot-test.sh) | sbctl, systemd-boot |
| Snapshots with boot entries | [`system/snapshots-setup.sh`](system/snapshots-setup.sh), [`system/snapper/`](system/snapper/README.md) | btrfs, snapper |
| A signed pacman repo | [`pkgbuilds/`](pkgbuilds/README.md) | devtools, GnuPG |
| A software register and its check | [`packages/register.tsv`](packages/register.tsv), [`bin/check-register.py`](bin/check-register.py) | Python 3 |
| An Arch installer with btrfs and UKIs | [`install/`](install/README.md) | the Arch ISO |
| YubiKey login over SSH and at sudo | [`keys/`](keys/README.md) | OpenSSH 8.2, pam-u2f, a YubiKey |
| yazi flavors | [`dotfiles/.config/yazi/flavors/`](dotfiles/.config/yazi/README.md#the-flavors) | yazi |

![cabin's rEFInd background from system/boot-screens/host-marks/: dark paper and the name cabin in the lower left.](system/boot-screens/host-marks/cabin/background.png)

cabin's boot menu background, drawn by [`system/boot-screens/gen-boot-assets.py`](system/boot-screens/README.md) from the house palette with the PC's name in the corner.
[Boot screens](docs/design/shell-and-bars/boot-screens.md#use-it) says how to change it.

## The folders

Each folder's README says what it holds and who reads it.

| Folder | What it holds |
|---|---|
| [`bin/`](bin/README.md) | the repo's own tools: the checks, the generators, and the scripts that carry a release from the Mac to the hosts |
| [`decisions/`](decisions/README.md) | why the repo is the way it is: the decision records and the log of every numbered decision |
| [`docs/`](docs/README.md) | the pages that explain what spans several folders, the handbook, and [what is not done yet](docs/open.md) |
| [`dotfiles/`](dotfiles/README.md) | the configuration files Home Manager links into the home folder, at the same paths as below `~` |
| [`install/`](install/README.md) | the Arch installer and the first-boot bootstrap |
| [`inventory/`](inventory/README.md) | what each host actually has, as `dram harvest` last recorded it, and a page on its hardware |
| [`keys/`](keys/README.md) | the public keys the hosts trust: the YubiKeys' and the `[dram]` repo's signing key |
| [`modules/`](modules/README.md) | the Home Manager modules, and one host file per host in `modules/hosts/` |
| [`packages/`](packages/README.md) | every package list, and the register of each package's verdict |
| [`pkgbuilds/`](pkgbuilds/README.md) | the reviewed, pinned recipes of the `[dram]` repo |
| [`secrets/`](secrets/README.md) | secrets encrypted with sops; only the ciphertext is tracked |
| [`system/`](system/README.md) | the system layer: root scripts, the files they install under `/etc`, and the tables `dram apply` reads |
| [`templates/`](templates/README.md) | starting points a command copies out once, after which the copy is the user's own |
| [`tests/`](tests/README.md) | the tests, from static checks (T0) to smoke tests on the machines (T4) |

At the top level, [`flake.nix`](flake.nix) builds each host's Home Manager configuration.
[`CHANGELOG.md`](CHANGELOG.md) says what changed in each release, and [`REUSE.toml`](REUSE.toml) names the license of each file from another project.

## Where to start

| You are | Start with |
|---|---|
| visiting | [How it works](docs/how-it-works.md), then [Take a piece](#take-a-piece) and the README of the folder you want |
| me, at a host | [the handbook](docs/records/handbook/README.md), which goes from a blank disk to a running host and back; first `dram --help`, `dram doctor` and `dram update --check` |
| changing the repo | [Common tasks](docs/operations/README.md#common-tasks), which names the command and the page for each job; then [Quality](docs/operations/quality/README.md) and [Releases and pushes](docs/operations/releases/README.md) |
| asking why | [Decisions](decisions/README.md), and the [changelog](CHANGELOG.md) for what changed in each release |

Every page, by topic: [Docs](docs/README.md).

## License and credits

Everything I wrote is under the [MIT license](LICENSE), Patrick Jordan, 2026.
Files from other projects keep their own licenses, and [`REUSE.toml`](REUSE.toml) names each one with its holder: Catppuccin's rEFInd theme and the icons recolored from it (MIT, and CC-BY-SA for rEFInd's own icons among them), the six palettes ported from ryoku-arch (GPL-3.0), EB Garamond (OFL-1.1), and the package recipes under `pkgbuilds/`, which keep their sources' terms.

This repo stands on Arch Linux, Nix and Home Manager, Hyprland, Waybar, rEFInd and yazi.
The package recipes started as the work of the Arch and AUR maintainers named in each PKGBUILD.
Letterpress is set in Fraunces, Literata and EB Garamond, and the boot icons are Catppuccin's.
