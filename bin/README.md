# bin

[Operations](../docs/operations/README.md) › [dram CLI](../docs/operations/dram/README.md) › bin

The repo's own tools: the checks, the generators, and the scripts that carry a release from the Mac to the hosts.
I run most of them on [lodge](../docs/glossary.md#lodge), the Mac, when I check or release the repo; look here for the script behind a job.

Three of them also run on the Arch [hosts](../docs/glossary.md#host), through [the `dram` command](../docs/glossary.md#dram-command): `check.sh`, `pkgs.sh` and `yubikey.sh`.
The commands the hosts run themselves, `dram` among them, are in `dotfiles/.local/bin/`.
Each bash and Python script here answers `--help` with its own header.
A § number below is a numbered section of `bin/check.sh`, which its header lists.
[How it works](../docs/how-it-works.md#the-path-of-a-change) shows where the checks, the release and the push sit in the path of a change.

## Contents

### Checks

| Script | What it checks | In `check.sh` |
|---|---|---|
| `check.sh` | the repo's invariants, without Nix, on the Mac (bash 3.2) or a host | it is the gate; `dram check` runs it |
| `check-docs.py` | relative links, anchors, backticked repo paths and `see:` lines; the paths of `REUSE.toml`; private words | §6, §22, §24 |
| `check-pkgnames.py` | every name of the pacman lists resolves in core, extra, multilib or `[dram]` | §3, with `CHECK_PKGDB=1` |
| `check-pkgdeps.py` | every dependency and versioned conflict of the `[dram]` recipes holds against core, extra, multilib and `[dram]`, by alpm's version rules | §12, with `CHECK_PKGDB=1`; its test `tests/pkgdeps-offline.py` always |
| `check-register.py` | every installed name has a verdict in `packages/register.tsv` | §15 |
| `check-themes.py` | every theme under `dotfiles/.config/themes/` has the same files and keys, and its colors reach their contrast floors | §14 |
| `check-waybar.py` | Waybar's `*.jsonc` parse; captions and spacing follow the design rules | §10 |

### Generators

| Script | What it writes | Kept current by |
|---|---|---|
| `gen-browser-css.py`, `gen-gtk-css.py`, `gen-halloy-themes.py`, `gen-kitty-tabs.py`, `gen-rofi-themes.py`, `gen-tui-themes.py`, `gen-vscode-themes.py`, `gen-yazi-flavors.py` | the theme outputs under `dotfiles/`, from each theme's palette files | §14 (`--check`) |
| `gen-themes.py` | nothing itself: runs those eight in order, then `check-themes.py` | by hand, after a palette changes |
| `new-theme.py` | a new theme under `dotfiles/.config/themes/`, copied from the closest one and named, then `gen-themes.py` for it | by hand, once per new theme |
| `gen-avatar.sh` | the "pj" seal, the account picture, in `dotfiles/.local/share/dram/avatar/` | by hand, after a change to the seal |
| `gen-org-doc.py` | `decisions/README.md`, from the decision records and the log | §23 (`--check`) |

One generator sits beside its outputs instead: [`system/boot-screens/gen-boot-assets.py`](../system/boot-screens/README.md) renders the boot screens' PNGs and each desktop PC's name, by hand, and §11 fails a desktop host without its name.

### Hosts and releases

| Script | What it does |
|---|---|
| `release.sh` | cuts a release: the tag, the `CHANGELOG.md` section, the push to each host |
| `push-host.sh` | carries the repo's commits and tags to a host's `~/git/dotfiles` |
| `harvest.sh` | copies a host's packages, units, `/etc` files and hardware facts into `inventory/<host>/` over ssh |
| `diff-hosts.sh` | compares the package sets two hosts' harvests record |
| `forget-host.sh` | retires a host from the repo: its host files, records, keys and backups |
| `pull-backups.sh` | pulls each host's Borg repository to the Mac |
| `mac-launchd.sh` | installs the Mac's launchd job that runs `pull-backups.sh` daily ([macOS](../docs/platforms/macos/README.md)) |
| `serve-clone.sh` | hands a clone of the repo to a machine booted from the Arch ISO, as a tar over HTTP |
| `pkgs.sh` | the `[dram]` package repo: check, update, build, publish; `dram pkgs` runs it |
| `sync-dram-repo.sh` | carries the `[dram]` repo from the builder to the other hosts through the Mac |
| `repro.sh` | rebuilds packages in a clean container and reports which ones reproduce |
| `yubikey.sh` | the YubiKeys: status, enrolment, the ssh keys; `dram yubikey` runs it |

## How it is wired here

These paths are read by code that runs outside this folder, so a rename here changes them too:

| Path | Read by |
|---|---|
| `bin/check.sh` | `dram check` on every host, and the CI workflow in `.github/workflows/check.yml` |
| `bin/pkgs.sh` | `dram pkgs` and `dram doctor` on the hosts, and phase 2 of `install/bootstrap.sh` |
| `bin/yubikey.sh` | `dram yubikey` on the hosts |
| `bin/pull-backups.sh` | the Mac's launchd job, whose plist `bin/mac-launchd.sh` writes with this path |

`bin/check.sh` §13 runs `--help` for each `bin/*.sh` and `bin/*.py`.
It reads this folder's top level only, so a script in a subfolder of `bin/` has no `--help` check.
Each script names its own documentation on its `see:` line.
