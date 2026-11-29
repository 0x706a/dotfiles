# Quality

[Operations](../README.md) › Quality

What checks the repo before anything reaches a host, and what to run before a risky update.
Read it when `bin/check.sh` or CI fails, when a GitHub issue labelled `canary` opens, and before an update that moves a kernel, systemd, NVIDIA or Hyprland.
`bin/check.sh` runs on the Mac, on each host through `dram check`, and in CI on each push to GitHub.
`bin/release.sh` cuts no release unless it passes.

| Part | What it does | Code | Copy alone |
|---|---|---|---|
| Repo checks | the invariants, without Nix, on the Mac's bash 3.2 or a host, in numbered sections that the script's header lists | `bin/check.sh` and its helpers | no: each section knows this repo's layout |
| Tests | the tiers T0 to T4: static checks, real packages in a container, installs in a VM, a rollback drill, hardware smoke; an upgrade rehearsed on a replica of a host | `tests/` | the harness, in parts ([tests](../../../tests/README.md)) |
| The register checker | each installed name has a verdict against the FOSS, Origin and Community rules | `bin/check-register.py`, `bin/check-pkgnames.py` | yes, with a register of your own |
| The generators' checks | each generated file matches what its generator writes | `--check` modes, listed below | with each generator |
| CI | `nix flake check` and `bin/check.sh` on each push; the daily upgrade canary against Arch's live repos | `.github/workflows/check.yml`, `.github/workflows/canary.yml` | yes, a GitHub Actions workflow |
| Lint and format | the statix lints, treefmt's formatters, the editor settings | `statix.toml`, `treefmt.toml`, `.editorconfig` | yes |

## How the parts fit

`dram check` runs `bin/check.sh`, then `nix flake check` where Nix is installed.
`bin/check.sh` runs the T0 tests itself, each in the section of what it tests, and the checkers and the generators' `--check` modes in theirs.
The header of `bin/check.sh` lists every section, and its switches: `CHECK_STRICT`, `CHECK_DOCS`, `CHECK_PKGDB` and `CHECK_ROLLOUT`.
Its §6 reads Markdown pages and the `see:` lines of script headers; a path in any other comment or in a string is not checked.
The T1 tests run in a throwaway amd64 Arch container, the T2 and T3 tests in QEMU, under KVM on cabin or under TCG on the Mac, and T4 on the machines ([tests](../../../tests/README.md)).
The canary sees Arch move past a pin; the upgrade rehearsal on cabin (`tests/upgrade-rehearsal.sh`) runs the upgrade itself on a replica of a host's record, with the real `[dram]` packages, and boots the result.
On the Mac, Nix runs in a throwaway `nixos/nix` container under Colima, and `bin/release.sh` starts it itself.

## The register checker

`bin/check-register.py` reads `packages/register.tsv`, the machine-readable half of the [software rules](../../glossary.md).
It collects the names this repo installs from the pacman lists, the `[dram]` install set, the Flatpak lists and the Nix user layer, and reads a `manual:` row as what no list declares.
It fails on a declared name without a row, an unknown verdict, a duplicate row, a waiver past its date, and a declared name whose verdict is `fail`.
A waiver warns from 30 days before its date, listed with the date, so the day after it does not stop a release unannounced.
Names still marked `swap` or `pending` warn, and fail with `--rollout`, which `CHECK_ROLLOUT=1` passes from `bin/check.sh`; set it before rebuilding a machine.
The rules, the verdicts and the rulings themselves belong to [Software supply](../../security/README.md#software-supply).

`bin/check-pkgnames.py` checks that each name in the pacman lists resolves in core, extra, multilib or `[dram]`.
It downloads the sync databases from a mirror, so it runs only with `CHECK_PKGDB=1`.
`bin/check-pkgdeps.py` reads the same databases for the `[dram]` recipes: each `depends`, `makedepends` and `checkdepends` of every `.SRCINFO`, and each versioned `conflicts`, must hold by alpm's version rules, so a pin Arch has moved past fails the day it moves.
It runs with `CHECK_PKGDB=1` too, and `tests/pkgdeps-offline.py` tests it offline on every run.

## The generators' checks

| Generator | Writes | Checked by |
|---|---|---|
| `bin/gen-gtk-css.py` and the other theme generators | each theme's adapter files | `--check`, `bin/check.sh` §14 |
| `dotfiles/.local/bin/keybind-cheatsheet.sh --markdown` | `docs/design/shell-and-bars/keybinds.md` | nothing yet |

To change a generated file, edit its source, run the generator, and commit both in one commit.

## CI

`.github/workflows/check.yml` runs the same two gates as a host: `nix flake check --all-systems --no-build` and `bin/check.sh`.
Its actions are pinned to a commit, and shfmt is a pinned binary checked by sha256.
A weekly run checks the same pinned tree again, on a newer runner and against the lock's age; it cannot see Arch or nixpkgs move.

`.github/workflows/canary.yml` runs every day against what Arch serves that day, which the pinned tree cannot show.
It runs `bin/check-pkgdeps.py` on the `[dram]` recipes, and `tests/host-packages-container.sh` in an `archlinux:base` container: there `pacman -Sp` resolves each Arch host's whole declared set in one transaction, against a stand-in `[dram]` built from the recipes.
A failure opens an issue labelled `canary`, or comments on the open one, and a green run closes it.
Arch moving past a recipe's pin, as `hyprland` 0.57.0 did on 2026-10-29, opens that issue on the day, before any host's `pacman -Syu` refuses.
When one opens, read its failing lines, rebuild and publish the `[dram]` recipe they name on cabin before any host updates, and sync it ([chapter 11](../../records/handbook/11-troubleshooting.md#pacman-refuses-the-upgrade)); the next green run closes the issue.
The canary checks what GitHub's copy of the repo holds, so it is only as current as the last push.

## Operating it

Before a release: `bash bin/check.sh` on the Mac, which `bin/release.sh` runs again before it evaluates the flake.
On a host: `dram check`.
Before a risky update on cabin, a kernel, systemd, NVIDIA or Hyprland jump or the first after a long absence: `tests/upgrade-rehearsal.sh`, as [handbook chapter 4](../../records/handbook/04-update-version-rollback.md#rehearse-a-risky-one-first) says; it was written on 2026-11-28 and has not had a full run yet.
The tests' commands and run times are in [tests/README.md](../../../tests/README.md).

Decided in [0013](../../../decisions/0013-software-rules-and-waivers.md) (the software rules the register checker holds), [D26](../../../decisions/log.md#d26) (Nix on the Mac in a container) and [D243](../../../decisions/log.md#d243) (the upgrade rehearsal).
