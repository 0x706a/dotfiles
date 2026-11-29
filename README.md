# dotfiles

Configuration for my computers.
cabin is an Arch Linux desktop, lantern an Arch laptop, and lodge the Mac where I edit and release.
One Nix flake describes the Arch hosts: Home Manager owns `~/.config` and my command-line tools, and the rest of an Arch host is package lists and idempotent scripts that `dram apply` converges.
Packages come from per-role lists and a signed pacman repo I build on cabin.
The look is Letterpress: a printed page with one accent color and words in place of icons.
The command that runs all of it is `dram`, a measure of whiskey, after the drink-named themes.

![cabin's rEFInd background from system/boot-screens/host-marks/: dark paper and the name cabin in the lower left.](system/boot-screens/host-marks/cabin/background.png)

cabin's boot menu background, drawn by [`system/boot-screens/gen-boot-assets.py`](system/boot-screens/README.md) from the house palette with the PC's name in the corner; [Boot screens](docs/design/shell-and-bars/boot-screens.md#use-it) says how to change it.

## Take a piece

Most directories stand on their own.
Each one's README says what it needs, how to copy it without the rest of this repo, and its license, in the fact box at its top.

| Piece | Where | Needs |
|---|---|---|
| Letterpress Waybar masthead | [`dotfiles/.config/waybar/`](dotfiles/.config/waybar/README.md) | Waybar under Hyprland, four fonts, a palette file, three scripts |
| 17 themes and their generators | [`dotfiles/.config/themes/`](dotfiles/.config/themes/README.md), [`bin/gen-*.py`](bin/README.md#generators) | Python 3 |
| rEFInd and Plymouth themes | [`system/boot-screens/refind-letterpress/`](system/boot-screens/refind-letterpress/README.md), [`system/boot-screens/plymouth-letterpress/`](system/boot-screens/plymouth-letterpress/README.md) | rEFInd, Plymouth |
| Firewall and host hardening | [`system/nftables.conf`](system/nftables.conf), [`system/harden.sh`](system/harden.sh) | Arch, nftables |
| Secure Boot with your own keys | [`system/secureboot-setup.sh`](system/secureboot-setup.sh), [`system/secureboot-test.sh`](system/secureboot-test.sh) | sbctl, systemd-boot |
| Snapshots with boot entries | [`system/snapshots-setup.sh`](system/snapshots-setup.sh), [`system/snapper/`](system/snapper/README.md) | btrfs, snapper |
| A signed pacman repo | [`pkgbuilds/`](pkgbuilds/README.md) | devtools, GnuPG |
| A software register and its check | [`packages/register.tsv`](packages/register.tsv), [`bin/check-register.py`](bin/check-register.py) | Python 3 |
| yazi flavors | [`dotfiles/.config/yazi/flavors/`](dotfiles/.config/yazi/README.md#the-flavors) | yazi |

## How it is organized

The code sits where the flake, `dram`, the installer and the hosts expect it, and the README in each folder says what that folder holds.
The pages that explain what spans several folders are in [`docs/`](docs/README.md), by topic: platforms, design, toolchain, security, operations, and the records.

### The folders

| Folder | What it holds |
|---|---|
| [`bin/`](bin/README.md) | the repo's own tools: the checks, the generators, and the scripts that carry the repo to the hosts |
| [`decisions/`](decisions/README.md) | why the repo is the way it is: the decision records and the log of every numbered decision |
| [`docs/`](docs/README.md) | the pages by topic, the handbook, and [what is not done yet](docs/open.md) |
| [`dotfiles/`](dotfiles/README.md) | the files Home Manager links into `$HOME`, at the same paths below `dotfiles/` as below `~` |
| [`install/`](install/README.md) | the Arch installer and the first-boot bootstrap |
| [`inventory/`](inventory/README.md) | one directory per Arch host: what `dram harvest` last recorded there, and a page on its hardware |
| [`keys/`](keys/README.md) | the public keys the hosts trust: the YubiKeys' SSH keys and pam-u2f credentials, and the `[dram]` repo's signing key |
| [`modules/`](modules/README.md) | the Home Manager modules each host's configuration is built from, and the host files in `modules/hosts/` |
| [`packages/`](packages/README.md) | every package list: what each Arch host installs |
| [`pkgbuilds/`](pkgbuilds/README.md) | the reviewed, pinned recipes of the signed `[dram]` pacman repo |
| [`secrets/`](secrets/README.md) | sops-encrypted YAML that sops-nix decrypts at login; only ciphertext is tracked |
| [`system/`](system/README.md) | the system layer of an Arch host: idempotent root scripts, the files they install under `/etc`, and the tables `dram apply` reads |
| [`templates/`](templates/README.md) | starting points a command copies out once, after which the copy is the user's own |
| [`tests/`](tests/README.md) | the tests behind the tiers T0 to T4, from static checks to smoke tests on the machines |

At the top level, [`flake.nix`](flake.nix) builds the Arch hosts' Home Manager configurations, [`CHANGELOG.md`](CHANGELOG.md) says what changed in each release, and [`REUSE.toml`](REUSE.toml) names the license of each file from another project.

## Machines

| Name | Hardware | Runs | Job |
|---|---|---|---|
| cabin | desktop, Ryzen 9 5950X, RTX 3080 Ti | Arch Linux, on all four disks | every role but the opt-in ml-cuda; builds and signs the `[dram]` repo |
| lantern | laptop, Intel Tiger Lake | Arch Linux, its disk encrypted | the travel Arch machine |
| thermos | Lenovo L14 | Windows 11, not managed here since 2026-11-28 (tag `windows-final`) | the travel Windows machine |
| lodge | MacBook Pro | macOS | where I edit, check and release this repo |
| campfire | 32 GB, RTX 3060, a capture card | Arch Linux | the recorder; not built yet |

Each platform's page says how its machines are installed and kept: [Platforms](docs/platforms/README.md).
Windows 11 on cabin and thermos, with an Arch clone in WSL inside it, was managed here until 2026-11-28; the tag `windows-final` keeps that work, and a Windows PC managed again starts from it ([D222](decisions/log.md#d222)).

## Running it on my machines

[The handbook](docs/records/handbook/README.md) takes a fresh Arch install to a `dram` host and back out again, one chapter per task, with real output and a "Done when" list.
Three commands to know first: `dram --help`, `dram doctor`, `dram update --check`.
[Operations](docs/operations/README.md) has the everyday commands and the rules that have each cost a machine once.
To change something, [Common tasks](docs/operations/README.md#common-tasks) names the command and the page for each job.

## Records

- [Decisions](decisions/README.md): why things are the way they are, as decision records and a log of every numbered decision.
- [Changelog](CHANGELOG.md): what changed in each release.
- [Handbook](docs/records/handbook/README.md): how to run a host, from install to teardown.

## License and credits

Everything I wrote is under the [MIT license](LICENSE), Patrick Jordan, 2026.
Files from other projects keep their own licenses, and [`REUSE.toml`](REUSE.toml) names each one with its holder: Catppuccin's rEFInd theme and the icons recolored from it (MIT, and CC-BY-SA for rEFInd's own icons among them), the six palettes ported from ryoku-arch (GPL-3.0), EB Garamond (OFL-1.1), and the package recipes under `pkgbuilds/`, which keep their sources' terms.

This repo stands on Arch Linux, Nix and Home Manager, Hyprland, Waybar, rEFInd and yazi.
The package recipes started as the work of the Arch and AUR maintainers named in each PKGBUILD.
Letterpress is set in Fraunces, Literata and EB Garamond, and the boot icons are Catppuccin's.
