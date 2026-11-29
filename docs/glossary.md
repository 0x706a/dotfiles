# Glossary

[Docs](README.md) › Glossary

The words this repo uses in its own sense, each with where to read more.
A page uses a term from here without defining it again, and links here the first time.

| Term | Means | Read more |
|---|---|---|
| `dram` (the command) | the command every Arch host runs to update, apply, check and roll itself back; `dram --help` lists its subcommands, and the name is a measure of whiskey, after the drink-named themes | [dram CLI](operations/dram/README.md) |
| `[dram]` (the repo) | the signed pacman repository of packages this repo builds itself, from the reviewed recipes in `pkgbuilds/`; cabin builds and signs it, and every Arch host installs from it as from Arch's own repos | [The `[dram]` repo](../pkgbuilds/README.md) |
| host | one machine this repo manages, named by its hostname: cabin, lantern, campfire; its file is `modules/hosts/<host>.nix` | [Platforms](platforms/README.md) |
| lodge | the Mac, where the repo is edited, checked and released; it is not a host and applies nothing to the hosts | [macOS](platforms/macos/README.md) |
| role | a named set of packages, settings and setup scripts a host opts into, such as `gaming` or `dev`; a host's roles are one line in its host file | [Roles](platforms/arch/roles.md) |
| the user layer | what Home Manager manages: `~/.config`, the command-line tools and the look, applied by `dram switch` | [The user layer](platforms/README.md#the-user-layer) |
| the system layer | everything outside the home folder: packages, services, files under `/etc`, the boot chain; applied by `dram apply` | [System hooks](platforms/arch/system-hooks.md) |
| hook | a root script under `system/` that `dram apply` runs for a role; an `auto` hook runs by itself, an `ask` hook asks first | [System hooks](platforms/arch/system-hooks.md) |
| converge | to bring a host to what its roles declare, adding what is missing and changing nothing that is already right; `dram apply` converges, and running it twice changes nothing the second time | [System hooks](platforms/arch/system-hooks.md) |
| build | one commit of this repo, as a host runs it | [Releases](operations/releases/README.md) |
| release | a build with a tag, `vYYYY.MM.N`, cut on the Mac by `bin/release.sh` with a section in `CHANGELOG.md` | [Releases](operations/releases/README.md) |
| checkpoint | a release every host must stop at on its way to a newer one, because something in it has to run first | [Releases](operations/releases/README.md) |
| channel | what `dram update` moves a host to: `stable`, the newest release (the default), or `main`, the newest commit of `master` | [Releases](operations/releases/README.md) |
| push | carrying the repo from the Mac to a host with `bin/push-host.sh`; the hosts have no remote of their own, and a push changes nothing until `dram update` runs there | [Pushes](operations/releases/pushes.md) |
| harvest | recording what a host actually has (packages, services, `/etc` files) into `inventory/<host>/` with `dram harvest`, to compare it with what the repo declares | [Inventory](../inventory/README.md) |
| the register | `packages/register.tsv`: one row per package with its verdict under the software rules, checked by `bin/check-register.py` | [Register](security/software-supply/register.md) |
| the software rules | every package is free and open source, has a strong community, and is not backed from Russia or China; an exception is a waiver with a date it is checked again | [Software supply](security/README.md#software-supply) |
| waiver | a signed exception to the software rules, for one package or one machine, with a re-check date | [Register](security/software-supply/register.md) |
| Letterpress | the look: a printed page, one accent color, and words where other desktops put icons | [Design](design/README.md) |
| theme | one of the 17 color sets of the look, such as `washi` or `nord`; `dram theme` switches it on every app at once | [Themes](design/README.md) |
| decision | a numbered entry, `D1` onward, in `decisions/log.md`: one choice and the reason for it | [Decisions](../decisions/README.md) |
| ADR | a decision record: a longer page in `decisions/` for a choice with real alternatives, such as `0029` | [Decisions](../decisions/README.md) |
| the canary | the daily GitHub job that checks this repo against today's Arch repos and opens an issue when an upgrade would fail | [Quality](operations/quality/README.md) |
| T0 to T4 | the test tiers, from static checks on the Mac (T0) to smoke tests on the real machines (T4) | [tests](../tests/README.md) |
