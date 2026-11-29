# How it works

[Docs](README.md) › How it works

This page is the whole repo on one screen: which machine does what, the layers a machine is built from, the path a change takes, and what happens when a step fails.
Read it before the other pages, which hold the detail.
A word used in this repo's own sense links to its row in the [glossary](glossary.md).

## What runs where

I edit, check and release on [lodge](glossary.md#lodge), the Mac.
Each Arch machine, a [host](glossary.md#host), then applies the release by itself.
The Mac never runs Home Manager or [the `dram` command](glossary.md#dram-command) for a host.

| Where | What runs there | Its job |
|---|---|---|
| lodge, the Mac | git, `bin/check.sh`, `bin/release.sh`, `bin/push-host.sh`, the VM tests | edits, checks and releases the repo, and carries each release to the hosts |
| each host: cabin, lantern, and campfire once built | the `dram` command | upgrades itself, moves to the release, converges its system and checks its own health |
| cabin | `dram pkgs` and [the rehearsal](glossary.md#rehearsal) as well | builds and signs [the `[dram]` repo](glossary.md#dram-repo), as [the builder](glossary.md#builder) |
| GitHub | `.github/workflows/check.yml` and `canary.yml` | checks each push, and checks every day that today's Arch still takes what the repo declares |

The hosts have no git remote.
A release reaches them only from the Mac, over ssh, and they never fetch from GitHub.

## The layers of a host

A host is built in two layers.
Home Manager can own the home folder on Arch, but not the kernel, the bootloader or pacman's packages.
So the rest is a layer of its own.

| Layer | Owns | Declared in | Applied by |
|---|---|---|---|
| [the user layer](glossary.md#user-layer) | `~/.config`, the command-line tools, the look, the user services | `flake.nix`, `modules/`, `dotfiles/` | `dram switch`, through Home Manager |
| [the system layer](glossary.md#system-layer) | packages, system units, files under `/etc`, the boot chain | `packages/`, `system/`, the roles in the host file | `dram apply`, through root scripts |

### The user layer

`flake.nix` builds one Home Manager configuration for each [host file](glossary.md#host-file) in `modules/hosts/`, named `<user>@<host>`.
A host file sets flags only: the host's name, its login, its [roles](glossary.md#role), its GPU vendor and whether it is a laptop.
The modules in `modules/` turn those flags into configuration, one module per concern.
Each configuration file sits in `dotfiles/`, at the path it has below `~`.
Home Manager links it into the home folder through the checkout at `~/git/dotfiles`, not through the Nix store.
So the checkout is the live configuration: an edit to a linked file shows at once, and a `git checkout` changes what the host runs.
[`dram switch`](glossary.md#switch) builds the configuration and activates it as a new [generation](glossary.md#generation).

### The system layer

The system layer is plain files: package lists in `packages/`, and root scripts with three tables in `system/`.
[`dram apply`](operations/dram/README.md) [converges](glossary.md#converge) a host to them, in this order:

1. It reads the host's roles, adds [`base`](glossary.md#base), and detects the CPU, the GPUs and whether the machine is a laptop.
   `install/lib/roles.sh` turns those into the lists the host takes: `base.txt`, `metal.txt`, the hardware lists, one list per role, and the host's own where it has one.
2. It looks up each name in [the register](glossary.md#register), `packages/register.tsv`, and stops on a forbidden one.
3. It runs the `pre` [hooks](glossary.md#hook) of `system/apply-hooks.tsv`, which add the `[dram]` repo before anything installs from it.
4. It installs what is missing with `pacman -S --needed`, never `-Syu`, and enables the units that `system/units.tsv` lists for the host's roles.
5. It runs the `post` hooks from top to bottom, such as pacman's upkeep, the firewall, snapshots, Secure Boot and each role's setup.
6. It lists the explicit packages that no role declares, and removes them only with `--prune`.

`system/files.tsv` names each file a hook copies into place, most of them under `/etc`, so that [the doctor](glossary.md#doctor) can compare it with the repo.
`dram apply --dry-run` prints the plan and runs each hook with `--dry-run`, which changes nothing.
A hook that touches sshd, the firewall or the boot chain is an `ask` hook: it runs only after a yes at the terminal.
At a new machine's first login, `install/bootstrap.sh` runs `dram apply` for the first time.

### The `[dram]` repo

Some packages are not in Arch's repos and would come from the AUR or a vendor.
Each one lives in `pkgbuilds/` as a recipe I have read, with its sources pinned by a hash or a commit.
cabin builds each recipe in a clean chroot, signs the package, and publishes the repo into its own `/var/lib/dram-repo`.
The Mac carries a copy to the other hosts with `bin/sync-dram-repo.sh`.
Each host's pacman reads `[dram]` as one more signed repo, so `pacman -Syu` upgrades its packages together with Arch's.

### The boot chain

The firmware holds my own Secure Boot keys beside Microsoft's, and each image it starts is signed.
A UKI, a unified kernel image, is the kernel, its initramfs and its command line in one signed file.

```mermaid
flowchart LR
  fw["firmware<br/>Secure Boot on"] --> refind["rEFInd<br/>signed"]
  refind --> uki["a signed UKI<br/>per kernel"]
  uki --> splash["Plymouth<br/>splash"]
  splash --> ly["ly<br/>greeter"]
  ly --> hypr["Hyprland"]
  refind --> sdboot["systemd-boot<br/>fallback and snapshot entries"]
```

Before and after each pacman transaction, snapper takes a snapshot.
The newest five "pre" snapshots each get a signed UKI, under rEFInd's "Snapshots & recovery" tile.
A snapshot entry boots read-only, with a throwaway overlay, so a host that no longer boots still has a way back.
lantern also unlocks its encrypted disk with its TPM2 and a PIN, bound to the Secure Boot state.
The hooks `system/uki-presets.sh`, `system/snapshots-setup.sh`, `system/secureboot-setup.sh` and `system/boot-screens-setup.sh` set the chain up.
The [Boot chain](platforms/arch/boot-chain.md) page and [Boot trust](security/README.md#boot-trust) have the detail.

## The path of a change

```mermaid
flowchart TD
  subgraph mac["lodge, the Mac"]
    edit["edit and commit"] --> check["bin/check.sh<br/>the repo's checks"]
    check --> release["bin/release.sh<br/>checks again, evaluates the flake,<br/>writes CHANGELOG.md, tags vYYYY.MM.N"]
    release --> push["bin/push-host.sh<br/>master and its tags<br/>as a git bundle over ssh"]
  end
  subgraph host["each host"]
    update["dram update<br/>keyring, pacman -Syu with [dram],<br/>checkout of the release, dram switch"]
    update --> apply["dram apply<br/>the roles' packages, units and hooks"]
    apply --> doctor["dram doctor<br/>a read-only health report"]
  end
  push --> update
  release -.->|"git push"| gh["GitHub<br/>check.yml on each push,<br/>canary.yml every day"]
```

1. I edit and commit on lodge.
   Each commit subject reads `area: what changed`, and its `Changelog:` trailer picks its group in the release notes.
2. `bin/check.sh` checks the repo without Nix, on the Mac's own bash 3.2.
   It covers the links and paths in the pages, the package lists, the register, the host files, the themes, and the T0 tests.
3. `bin/release.sh` refuses to run unless the tree is clean, on `master`, and `bin/check.sh` passes.
   Then the flake must evaluate, with Nix or in a throwaway Nix container under Colima.
   lodge has no Nix as of 2026-11-28, so it takes the container.
   It writes the release's section of `CHANGELOG.md`, commits it, and tags the commit `vYYYY.MM.N`.
4. `bin/release.sh` then runs `bin/push-host.sh` for each host file that sets `dram.address`.
   The push sends `master` and its tags as a git bundle over ssh, and the host fetches from it.
   A host on the `stable` [channel](glossary.md#channel), the default, keeps its checkout until `dram update` runs.
5. `dram update` on the host refreshes the keyring when it is behind, trims the package cache, and runs `pacman -Syu`.
   That one transaction upgrades Arch's packages and `[dram]`'s together, and the Flatpak apps follow.
   Only once the upgrade has gone through does it check out the channel's target and run `dram switch`.
   On `stable` the target is the newest release, unless a [checkpoint](glossary.md#checkpoint) lies on the way: then it stops there, and the next run goes on.
6. `dram apply` follows when the release changed what the host's roles declare, because `dram update` never reads the package lists.
   The doctor's short form, which ends each `dram update`, says when.
   It warns about a declared package or unit that is missing, or an `/etc` file that differs from the repo.
7. `dram doctor` reads and changes nothing, and each warning names the command that fixes it.

When I push `master` to GitHub, `check.yml` runs `bin/check.sh` and `nix flake check` on it.
[Releases and pushes](operations/releases/README.md) has each step's detail.

## The daily canary

The repo pins its inputs, so its own checks cannot see Arch's repos move.
[The canary](glossary.md#canary), `.github/workflows/canary.yml`, runs on GitHub every day at 04:41 UTC against Arch's live repos.
It runs two checks:

- `bin/check-pkgdeps.py` holds each `[dram]` recipe's dependencies against today's core, extra and multilib.
- `tests/host-packages-container.sh` resolves each host's whole declared package set with `pacman -Sp`, in an `archlinux:base` container.

When either check fails, the canary opens an issue labelled `canary`, or comments on the open one, and a green run closes it.
So when Arch moves past a pin, I learn it that day, before a host's `pacman -Syu` refuses.
The canary reads GitHub's copy of the repo, so it is only as current as my last push there.
Before a risky upgrade, the rehearsal on cabin, `tests/upgrade-rehearsal.sh`, runs that upgrade on a VM replica of the host and boots the result.

## When something fails

A `dram update` that stops at any step leaves `~/.local/state/dram/last-update-failed`, with the step and the reason.
The doctor, the bar's update badge and the welcome toast show it until a run goes through.

| What fails | What happens | What I do |
|---|---|---|
| `bin/check.sh`, or the flake's evaluation | `bin/release.sh` cuts no release | fix it, commit, and release again |
| a push to a host | the release stays tagged on the Mac, and the run names the host it missed | `bin/push-host.sh <user>@<address>` once the host is up |
| `pacman -Syu` in `dram update` | the update stops before the checkout moves, so the host keeps the dotfiles and the `dram` made for the packages it still has | `dram update --check` prints `blocked:` with pacman's reason; fix that, often by rebuilding a `[dram]` package, then `dram update` |
| `dram switch` in `dram update` | the previous generation stays active | `dram switch` shows why; then `dram update` |
| a hook in `dram apply` | the other hooks still run, and `dram apply` ends by listing the problems | fix it, then `dram apply` again |
| a release that broke the user layer | the host keeps running it | `dram rollback` goes back to the previous [build record](glossary.md#build-record): its commit and generation; it prints the `pacman -U` lines for the packages and runs none of them |
| a host that no longer boots | rEFInd's "Snapshots & recovery" tile still offers the snapshot entries | boot the last good snapshot, then `dram rollback --system <n>` makes it the root at the next boot |

[Handbook chapter 11](records/handbook/11-troubleshooting.md) goes from a symptom to its check and its fix.

## Where each part lives

| Part | Lives in | Read |
|---|---|---|
| the host files and the Home Manager modules | `modules/` | [modules](../modules/README.md) |
| the configuration files | `dotfiles/` | [dotfiles](../dotfiles/README.md) |
| the `dram` command | `dotfiles/.local/bin/dram` | [dram CLI](operations/dram/README.md) |
| the package lists and the register | `packages/` | [packages](../packages/README.md) |
| the system scripts and their three tables | `system/` | [system](../system/README.md) |
| the `[dram]` repo's recipes | `pkgbuilds/` | [pkgbuilds](../pkgbuilds/README.md) |
| the installer and the first-boot bootstrap | `install/` | [install](../install/README.md) |
| the checks, the release and the push | `bin/` | [bin](../bin/README.md) |
| the tests, T0 to T4, and the rehearsal | `tests/` | [tests](../tests/README.md) |
| CI and the canary | `.github/workflows/` | [workflows](../.github/workflows/README.md) |
| what each host actually has | `inventory/` | [inventory](../inventory/README.md) |
| the public keys and the encrypted secrets | `keys/`, `secrets/` | [keys](../keys/README.md), [secrets](../secrets/README.md) |
| why each choice was made | `decisions/` | [Decisions](../decisions/README.md) |

## Decisions

| Record | Decides |
|---|---|
| [0001](../decisions/0001-approach.md) | documented manifests on Arch, not a NixOS rebuild |
| [0005](../decisions/0005-own-package-repo.md) | a signed package repo of my own for everything from the AUR |
| [0006](../decisions/0006-flake-layout.md) | the flake finds the hosts in their directory |
| [0008](../decisions/0008-system-layer-converge.md) | `dram apply` converges the system layer |
| [0009](../decisions/0009-roles-and-host-shape.md) | a host is a hostname, its detected hardware and a list of roles |
| [0011](../decisions/0011-disk-boot-secure-boot-snapshots.md) | btrfs with bootable snapshots, signed UKIs, and Secure Boot with my keys and Microsoft's |
| [0013](../decisions/0013-software-rules-and-waivers.md) | every package passes three rules or carries a waiver |
| [D26](../decisions/log.md#d26) | Nix on the Mac runs in a throwaway container under Colima |
