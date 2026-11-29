# Glossary

[Docs](README.md) › Glossary

The words this repo uses in its own sense, each with its meaning and the page that explains it.
A page uses a term from here without defining it again, and links its first use to the term's row.
For the whole picture first, read [How it works](how-it-works.md).

## Machines

| Term | Means | Read more |
|---|---|---|
| <a id="host"></a>host | one Arch Linux machine this repo manages, named by its hostname: cabin, lantern, and campfire once it is built | [Platforms](platforms/README.md) |
| <a id="host-file"></a>host file | `modules/hosts/<host>.nix`: a host's name, login, roles, GPU vendor and whether it is a laptop, as flags; the roles sit on one line | [Host files](../modules/hosts/README.md) |
| <a id="lodge"></a>lodge | the Mac, where I edit, check and release the repo; it is not a host and applies nothing to the hosts | [macOS](platforms/macos/README.md) |
| <a id="builder"></a>the builder | the host with the `builder` role, cabin, which builds and signs the packages of the `[dram]` repo | [The `[dram]` repo](../pkgbuilds/README.md) |

## The command and the repo

| Term | Means | Read more |
|---|---|---|
| <a id="dram-command"></a>`dram` (the command) | the command each Arch host runs to update, apply, check and roll itself back; `dram --help` lists its subcommands, and the name is a measure of whiskey, after the themes named for drinks | [dram CLI](operations/dram/README.md) |
| <a id="dram-repo"></a>`[dram]` (the repo) | the signed pacman repository of the packages this repo builds itself, from the reviewed recipes in `pkgbuilds/`; the builder signs it, and each host installs from it as from Arch's own repos | [The `[dram]` repo](../pkgbuilds/README.md) |
| <a id="switch"></a>switch | `dram switch`: build the host's Home Manager configuration from the flake and activate it, which renews the links in the home folder | [dram CLI](operations/dram/README.md) |
| <a id="doctor"></a>the doctor | `dram doctor`: a read-only health report of a host, in which each warning names the command that fixes it; `dram update` ends with its short form | [dram CLI](operations/dram/README.md) |

## Layers and roles

| Term | Means | Read more |
|---|---|---|
| <a id="user-layer"></a>the user layer | what Home Manager manages from the flake: `~/.config`, the command-line tools and the look; `dram switch` applies it | [The user layer](platforms/README.md#the-user-layer) |
| <a id="system-layer"></a>the system layer | everything outside the home folder: packages, services, files under `/etc`, the boot chain; `dram apply` converges it | [System hooks](platforms/arch/system-hooks.md) |
| <a id="role"></a>role | a named set of packages, settings and setup scripts a host opts into, such as `gaming` or `dev`; a host's roles are one line in its host file | [Roles](platforms/arch/roles.md) |
| <a id="base"></a>`base` | the role every host has without listing it; a `base` row of a `system/*.tsv` table applies to every host | [System hooks](platforms/arch/system-hooks.md) |
| <a id="hook"></a>hook | a root script under `system/` that `dram apply` runs for a role, as `system/apply-hooks.tsv` lists; an `auto` hook runs unasked under `--yes`, and an `ask` hook always waits for a yes at the terminal | [System hooks](platforms/arch/system-hooks.md) |
| <a id="converge"></a>converge | to bring a host to what its roles declare, adding what is missing and changing nothing that is already right; `dram apply` converges, and running it twice changes nothing the second time | [System hooks](platforms/arch/system-hooks.md) |
| <a id="generation"></a>generation | one activation of the user layer, numbered by Home Manager; `dram rollback <n>` goes back n generations | [dram CLI](operations/dram/README.md) |
| <a id="seed"></a>seed | a tracked `<name>.default` file that a command copies once into a live file, which the app or `dram theme` may then rewrite without making git dirty | [Seeds and live files](../dotfiles/README.md#seeds-and-live-files) |
| <a id="harvest"></a>harvest | recording what a host actually has (packages, services, `/etc` files) into `inventory/<host>/` with `dram harvest`, to compare it with what the repo declares | [Inventory](../inventory/README.md) |

## Releases

| Term | Means | Read more |
|---|---|---|
| <a id="build"></a>build | one commit of this repo, as a host runs it; its id is the commit's date and short hash, such as `20261006.74acdbe` | [Releases](operations/releases/README.md) |
| <a id="release"></a>release | a build with a tag, `vYYYY.MM.N`, cut on the Mac by `bin/release.sh` with a section in `CHANGELOG.md` | [Releases](operations/releases/README.md) |
| <a id="checkpoint"></a>checkpoint | a release every host must stop at on its way to a newer one, because something in it has to run first | [Releases](operations/releases/README.md) |
| <a id="channel"></a>channel | what `dram update` moves a host to: `stable`, the newest release (the default), or `main`, `master` as last pushed from the Mac | [Releases](operations/releases/README.md) |
| <a id="push"></a>push | carrying the repo from the Mac to a host with `bin/push-host.sh`, since the hosts have no remote of their own; a host on `stable` changes nothing until `dram update` runs there, and a host on `main` is reset to the pushed commit at once | [Pushes](operations/releases/pushes.md) |
| <a id="build-record"></a>build record | what `dram update` and `dram rollback` keep of the running build before they change it: its commit, its generation and `pacman -Q`; the last five stay, and `dram rollback` returns to one | [Releases](operations/releases/README.md) |

## Rules and checks

| Term | Means | Read more |
|---|---|---|
| <a id="software-rules"></a>the software rules | the three rules each package passes: FOSS (free and open source), Origin (not controlled from Russia or China) and Community (an active project); one that fails needs a waiver | [Software supply](security/README.md#software-supply) |
| <a id="register"></a>the register | `packages/register.tsv`: one row per package with its verdict under the software rules, checked by `bin/check-register.py` | [Register](security/software-supply/register.md) |
| <a id="waiver"></a>waiver | a written exception to the software rules, for one package and the machines it covers, with a date it is checked again | [Register](security/software-supply/register.md) |
| <a id="canary"></a>the canary | the daily GitHub job that checks the `[dram]` recipes and each host's package set against today's Arch repos, and opens an issue when today's Arch would refuse them | [CI](operations/quality/README.md#ci) |
| <a id="tiers"></a>T0 to T4 | the test tiers: T0 static checks on any machine, T1 real packages in a container, T2 an install in a VM, T3 a rollback drill, T4 smoke tests on the real machines | [tests](../tests/README.md) |
| <a id="rehearsal"></a>the rehearsal | `tests/upgrade-rehearsal.sh` on cabin: today's upgrade run on a VM replica of a host, and booted, before the host meets it | [tests](../tests/README.md) |
| <a id="fact-box"></a>fact box | the three-row table at the top of a folder's README: what the part needs, whether it can be copied without the rest of the repo, and its license | [Module README](records/templates/module.md) |

## Look and records

| Term | Means | Read more |
|---|---|---|
| <a id="letterpress"></a>Letterpress | the look: a printed page, one accent color, and words where other desktops put icons | [Design](design/README.md) |
| <a id="theme"></a>theme | one of the 23 color sets of the look; the bar names each for a drink, such as Boulevardier, and `dram theme` takes that name or its id, `washi` | [Themes](design/README.md#themes) |
| <a id="decision"></a>decision | a numbered entry, `D1` onward, in `decisions/log.md`: one choice and the reason for it | [Decisions](../decisions/README.md) |
| <a id="adr"></a>ADR | a decision record: a longer page in `decisions/` for a choice with real alternatives, such as `0029` | [Decisions](../decisions/README.md) |
