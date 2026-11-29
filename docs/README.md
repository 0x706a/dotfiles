# Docs

[dotfiles](../README.md) › Docs

The pages of this repo, by topic. The words they use in their own sense, such as role, hook, build and checkpoint, are in the [glossary](glossary.md).
The code stays where the flake, `dram`, the installer and the hosts expect it, and the README in each folder says what that folder holds; the pages here explain what spans several folders.

| Topic | What it covers |
|---|---|
| [Platforms](platforms/README.md) | the machines; Arch Linux on them: the installer, cabin's disks, roles and package lists, the system hooks, the boot chain; [macOS](platforms/macos/README.md) on lodge, where I edit and release |
| [Design](design/README.md) | Letterpress: the themes and their generators, [typography](design/typography/README.md), [iconography](design/iconography/README.md), the shell and the bars, the boot screens, the keybinds |
| [Toolchain](toolchain/README.md) | the app set, [development](toolchain/development/README.md), [packaging](toolchain/packaging/README.md) and the `[dram]` repo, the profiles a host takes for a job |
| [Security](security/README.md) | the YubiKeys, SSH and secrets; boot trust; the firewall and the network; the software register and the supply chain |
| [Operations](operations/README.md) | [`dram`](operations/dram/README.md), [releases and pushes](operations/releases/README.md), [backups](operations/backups/README.md), [the checks](operations/quality/README.md), and the common tasks |
| Records | [the handbook](records/handbook/README.md), [the decisions](../decisions/README.md) and their [log](../decisions/log.md), [the release notes](../CHANGELOG.md), [the style guide](records/style.md) |

[Open items](open.md) lists what is not done yet, in one place.

## Kinds of page

| Kind | What it does | Where it lives |
|---|---|---|
| Topic index | lists a topic's pages and says how they fit together | `docs/<topic>/README.md` |
| Topic page | explains what spans several folders: how it works, how to use it, how it fails | `docs/<topic>/`, or a folder of it |
| Module README | a part someone can copy alone: what it needs, how to copy it, how it is wired here | next to its code, from [the template](records/templates/module.md) |
| Folder README | what a folder holds and who reads it, for a folder that is not a part to copy alone | in that folder |
| Handbook | tasks, step by step, with real output | [`docs/records/handbook/`](records/handbook/README.md) |
| Decision record and log | why things are the way they are | [`decisions/`](../decisions/README.md) |
| Generated page | written by a script from the files that hold the facts | [keybinds](design/shell-and-bars/keybinds.md), [the decision index](../decisions/README.md) |

How the pages are written: [the style guide](records/style.md).
A new page goes in the topic it explains, and its topic index links it.

## Rules

- Every relative link and anchor in a page resolves, and so does each repo path a page puts in backticks or a script names on its `see:` line (`bin/check.sh` §6).
- Each path pattern of `REUSE.toml` matches a tracked file (§22).
- The decision index equals what `bin/gen-org-doc.py` writes from the records and the log (§23).
- Tracked text carries no private word: no address, serial number or mail address, from a list each clone keeps outside the repo (§24).
- A decision number is permanent: never reused or renumbered, and a superseded one keeps its section in the log.

§6, §22 and §24 follow the `DOCS_GUARDS` switch at the top of `bin/check.sh`.
It is `fail`: a finding fails the check. `CHECK_DOCS=warn` turns the findings into warnings for one run, with the first 25 of each listed.

## License

Everything I wrote is MIT: code, configuration and pages alike, so a command block in a page carries the same terms as the script it came from.
`LICENSE` holds the text, and `REUSE.toml` records each third-party file with its holder and license; those files keep their own terms.
A copied file carries two SPDX lines where it can hold a comment; the rest take their license from `REUSE.toml`, and `reuse lint` checks both where it is installed.

## A pointer page

[`case-display.md`](case-display.md) only points to [the package's README](../pkgbuilds/dram-case-display/README.md); it stays because the packaged script's `see:` line names it, until that package's next release changes the line.
