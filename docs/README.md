# Docs

[dotfiles](../README.md) › Docs

The pages that explain what spans several folders: how a machine is built, how the look is made, and how a change reaches a host.
Each folder's own README says what that folder holds; start here when a question crosses folders.

## Where to start

| You are | Read first | Then |
|---|---|---|
| visiting, and want the picture | [How it works](how-it-works.md) | [Take a piece](../README.md#take-a-piece) on the front page, then the README of the folder you want |
| at one of my machines | [the handbook](records/handbook/README.md) | [Common tasks](operations/README.md#common-tasks), and `dram --help`, `dram doctor` and `dram update --check` on the host |
| changing the repo | [Common tasks](operations/README.md#common-tasks) | [Quality](operations/quality/README.md) for the checks, [Releases and pushes](operations/releases/README.md), [the style guide](records/style.md) |
| asking why something is so | [the decisions](../decisions/README.md) | the Decisions table at the end of each topic's index |
| stuck on a word | [the glossary](glossary.md) | |

## Topics

| Topic | What it covers |
|---|---|
| [How it works](how-it-works.md) | the whole repo on one page: what runs where, the two layers, the path of a change, what happens when a step fails |
| [Platforms](platforms/README.md) | the machines; Arch Linux on them: the installer, cabin's disks, roles and package lists, the system hooks, the boot chain; [macOS](platforms/macos/README.md) on lodge, where I edit and release |
| [Design](design/README.md) | Letterpress: the themes and their generators, [typography](design/typography/README.md), [iconography](design/iconography/README.md), the shell and the bars, the boot screens, the keybinds |
| [Toolchain](toolchain/README.md) | the app set, [development](toolchain/development/README.md), [packaging](toolchain/packaging/README.md) and the `[dram]` repo, the profiles a host takes for a job |
| [Security](security/README.md) | the YubiKeys, SSH and secrets; boot trust; the firewall and the network; the software register and the supply chain |
| [Operations](operations/README.md) | [the `dram` command](operations/dram/README.md), [releases and pushes](operations/releases/README.md), [backups](operations/backups/README.md), [the checks](operations/quality/README.md), and the common tasks |
| Records | [the handbook](records/handbook/README.md), [the decisions](../decisions/README.md) and their [log](../decisions/log.md), [the release notes](../CHANGELOG.md), [the style guide](records/style.md), [the glossary](glossary.md) |

[Open items](open.md) lists what is not done yet, in one place.

## For writers

The rest of this page is for whoever adds or changes a page.

### Kinds of page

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
A word used in the repo's own sense goes in [the glossary](glossary.md), and a page links its first use there.

### Rules

These rules are numbered sections of `bin/check.sh`, which its header lists.

- Every relative link and anchor in a page resolves, and so does each repo path a page puts in backticks or a script names on its `see:` line (§6).
- Each path pattern of `REUSE.toml` matches a tracked file (§22).
- The decision index equals what `bin/gen-org-doc.py` writes from the records and the log (§23).
- Tracked text carries no private word, such as an address, a serial number or a mail address, from a list each clone keeps outside the repo (§24).
- A decision number is permanent: never reused or renumbered, and a superseded one keeps its section in the log.

§6, §22 and §24 follow the `DOCS_GUARDS` switch at the top of `bin/check.sh`.
It is `fail`: a finding fails the check.
`CHECK_DOCS=warn` turns the findings into warnings for one run, with the first 25 of each listed.

### License

Everything I wrote is MIT: code, configuration and pages alike, so a command block in a page carries the same terms as the script it came from.
`LICENSE` holds the text, and `REUSE.toml` records each third-party file with its holder and license; those files keep their own terms.
A copied file carries two SPDX lines where it can hold a comment.
The rest take their license from `REUSE.toml`, and `reuse lint` checks both where it is installed.

### A pointer page

[`case-display.md`](case-display.md) only points to [the package's README](../pkgbuilds/dram-case-display/README.md).
It stays because the packaged script's `see:` line names it, until that package's next release changes the line.
