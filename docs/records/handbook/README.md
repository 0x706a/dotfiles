# Handbook

[Docs](../../README.md) › Handbook

The steps for running the machines, from a blank disk to a working host and back out again, in the order the work happens.
Open a chapter when there is a job to do on a host; for a host that is broken or half updated, start at [chapter 11](11-troubleshooting.md), whose symptom index comes first.
They are written for someone with a machine, the Arch ISO and this repo, and each command in them exists in this repo and answers `--help`.
The machines and their names are on the [Platforms](../../platforms/README.md) page, and the words used in the repo's own sense in the [glossary](../../glossary.md).

## Three commands to know first

```sh
dram --help            # every subcommand on one screen; `dram <cmd> --help` for each
dram doctor            # read-only health report; every warning names its fix
dram update --check    # what is pending, nothing changed; exit 7 = nothing at all
```

## The chapters

| # | Chapter | Open it to |
|---|---|---|
| 11 | [Troubleshooting](11-troubleshooting.md) | fix a host: the symptom index first, then each failure by boot, session, updates, keys and secrets, network, packages |
| 4 | [Update, version, rollback](04-update-version-rollback.md) | update a host, see what it runs, check what is pending, rehearse a risky update, go back to the previous build or a system snapshot, cut a release on the Mac, change a host's channel |
| 3 | [Cadence](03-cadence.md) | know what runs on its own, what to run daily, weekly, monthly and quarterly, what to do after a change to the machine, and when to reboot |
| 5 | [Backup and restore](05-backup-restore.md) | get a file, a subvolume or the system back; run cabin's first btrbk backup; copy the irreplaceable set to the Mac; turn Borg on again with the NAS |
| 7 | [Packages](07-packages.md) | add or remove a package, vendor or update one in the `[dram]` repo, start that repo on a fresh builder, add a Flatpak |
| 1 | [Install](01-install.md) | install any machine from the pinned ISO: the firmware, `install/arch-install.sh`, `install/bootstrap.sh` phase by phase, Secure Boot, the laptop's TPM2 |
| 2 | [First login](02-first-login.md) | do the steps no installer can: the host's key, its state back to the Mac, the YubiKeys, groups, Bridge, browsers, Proton Pass, the roles' first runs, VPN |
| 6 | [Theme and look](06-theme-and-look.md) | switch among the twenty-three drinks, follow the sun, change the wallpaper and fonts, add a theme |
| 8 | [Secrets](08-secrets.md) | add a secret, add, re-key or remove a host, recover from a lost key |
| 9 | [Move or rename](09-move-or-rename.md) | move to a new LAN or time zone, or give a host a new name without losing its secrets |
| 10 | [Teardown](10-teardown.md) | reinstall a host under its own name, retire a host, a YubiKey, every machine or the Mac, and know what can never be undone |

## How every chapter is written

| Rule | What it means |
|---|---|
| Purpose first | Each chapter opens with what it is for and when you need it. |
| One shape per procedure | When to run it, what you need, numbered steps with one command each where possible, how you know it worked, how to undo it. |
| Warnings before the step | A warning sentence starts with "Never" or "Do not", says what happened the last time, and stands before the step it guards. |
| Before you start | Each chapter lists what it assumes: usually the previous chapter, a password from Proton Pass, a terminal on the host. |
| Every command has its output | `# prints:` comments and quoted blocks are real output from a host on the date the chapter was written; a placeholder is in angle brackets (`<host>`, `<sha>`). |
| Done when | Each chapter closes with a checklist of commands whose output proves the chapter took; the checklist is the test. |
| Background last | The history, the reasons and the decisions behind a chapter come after its checklist, under Background. |
| Dry run first | Every writer in `system/` and `install/bootstrap.sh` takes `--dry-run` without root, except the opt-in `backup-eva.sh` (a Borg archive on a plugged-in drive); the teardown scripts default to `--plan`. Chapters show the dry run before the real run. |

## The reference pages

The depth behind each chapter lives in [the topic pages](../../README.md):

| Topic | For |
|---|---|
| [Platforms](../../platforms/README.md) | the machines, and how Arch is installed and kept |
| [Design](../../design/README.md) | Letterpress: the themes, the fonts, the bars, the boot screens, the keybinds |
| [Toolchain](../../toolchain/README.md) | the app set, development, packaging and the `[dram]` repo, the profiles |
| [Security](../../security/README.md) | the YubiKeys and secrets, boot trust, the network and the software register |
| [Operations](../../operations/README.md) | `dram`, releases and pushes, backups, the checks and tests |

Each script answers `--help`, and [Common tasks](../../operations/README.md#common-tasks) says which command to reach for.
The decisions behind the chapters are indexed in [decisions](../../../decisions/README.md).

## Background

The install and first-boot path ran end to end in the VM tests (`tests/install-vm.sh`, `tests/bootstrap-vm.sh`) before the chapters were written; the rest ran on a host or as a dry run.
The command was called `rice` until 2026-10-06; `dram` is the same tool under its new name.

Decided in [0007](../../../decisions/0007-rename-rice-to-dram.md) (the name `dram`).
