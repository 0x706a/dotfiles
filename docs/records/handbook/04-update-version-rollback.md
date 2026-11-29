# 4. Update, version, rollback

[Docs](../../README.md) › [Handbook](README.md) › Update, version, rollback

How a host moves to the next build, how to see what it runs, and how it goes back.
Use it for the weekly update, for an update that went wrong, and on the Mac to cut a release.
Two things can go back, and they are independent: the [build](../../glossary.md), which is this repo's checkout and its Home Manager generation (sections 1 to 9), and the system, which is the packages and `/etc` (section 10).

## Before you start

- Chapter 3 is done: `dram update` has run once on this host and `dram doctor` shows no warnings.
- `cat ~/.config/dram/release` prints nine `KEY=value` lines.
  Until a `dram switch` has written it, `dram version` refuses with `[x] no /home/<user>/.config/dram/release yet — dram switch writes it`.
- A terminal on the host's own screen (`SUPER+Q`), not a pipe.
  `dram update` asks about orphans and `dram rollback` asks before it moves; with no terminal the answer is `n`, and `ssh -t <user>@<host> dram rollback` keeps one.
  Once a desktop host's YubiKey second factor is on, the sudo inside these commands needs the key at that machine.
- For the release half: the Mac with a clean tree on `master`, and ssh to every host with `dram.address` in `modules/hosts/*.nix`.

## 1. Builds and releases

A build is a commit of `~/git/dotfiles`.
Its id is `<commit date>.<short sha>`, computed from git and never stored in the repo.
The hosts' `~/.local/bin` and `~/.config` are symlinks into that checkout, so the checkout is the running configuration once `dram switch` has activated it.

A [release](../../glossary.md) is an annotated tag `vYYYY.MM.N` on a build, cut on the Mac by `bin/release.sh` (section 8), with a section in `CHANGELOG.md`.
The hosts have no git remote: the tags and `master` arrive in the bundle `bin/push-host.sh` pipes over ssh, so a release exists on a host only after a [push](../../glossary.md).

```sh
git -C ~/git/dotfiles tag                  # v2026.10.1
git -C ~/git/dotfiles log --oneline -1     # ac23151 release v2026.10.1: first tagged release: handbook chapters 1–3
```

## 2. What a host runs

```sh
dram version
dram version --json        # the same as one JSON object, for scripts
```

`dram switch` writes `~/.config/dram/release` after each successful activation, and `dram rollback` after each activation it does.
It is `os-release` in shape, and `dram version` prints it as a card (lantern, 2026-10-06):

```text
dram v2026.10.1 · build 20261006.ac23151 · channel stable
  commit       ac23151 (release v2026.10.1: first tagged release: handbook chapters 1–3)
  host         lantern
  generation   58 (2026-10-06 21:13)
  switched     2026-10-06T21:44:22-04:00
  flake.lock   02075f20f275
```

| Line | Means |
|---|---|
| `v2026.10.1` | `VERSION_ID`: the nearest `v*` tag at or below the switched commit; `0.0.0-dev` before the first release reached this host |
| `build 20261006.ac23151` | `BUILD_ID`: the commit date and short sha |
| `channel stable` | what `dram update` follows (section 3) |
| `generation 58 (…)` | the Home Manager generation that activation produced, and its date |
| `switched` | when `dram switch` or `dram rollback` wrote the file |
| `flake.lock` | the first 12 hex digits of `sha256(flake.lock)`: two hosts with the same value run the same Nix pins |

Two more lines appear when they apply.
`N commits ahead of vX` shows when the switched build is past its nearest tag, as on a `main` host between releases.
`[!] the checkout is at <name>, not the switched build — dram switch` shows when the working tree has moved: a push landed, or `dram update` checked out a target and the switch failed.
That second state is built but not activated, and `dram switch` resolves it.

`dram version --json` adds `ahead_of`, which is `null` on a release, and `checkout`, what the tree is at now:

```text
{"id":"dram","version":"v2026.10.1","build":"20261006.ac23151","commit":"ac23151beae85ef3d09ac45835a627e78d30c210","channel":"stable","host":"lantern","generation":"58","generation_date":"2026-10-06 21:13","flake_lock":"02075f20f275","switched":"2026-10-06T21:44:22-04:00","ahead_of":null,"checkout":"v2026.10.1"}
```

`cat ~/.config/dram/release` is the raw file: `ID`, `VERSION_ID`, `BUILD_ID`, `COMMIT`, `BRANCH`, `HOST`, `HM_GENERATION`, `FLAKE_LOCK`, `SWITCHED`.

## 3. Channels

```sh
dram channel             # stable — the latest release tag (v2026.10.1, checked out)
dram channel --target    # stable v2026.10.1 0      (for scripts: channel, target, commits away)
```

`~/.config/dram/channel` holds one word, the [channel](../../glossary.md).
`dram channel` prints it with the target it resolves to on the host's local refs, and whether the checkout is there.

| Channel | `dram update` moves the checkout to | For a host that |
|---|---|---|
| `stable` | the highest `v*` tag on the host, with `git checkout --detach <tag>` | runs only cut releases; a push from the Mac makes a release available, and `dram update` applies it |
| `main` | `master` as last pushed from the Mac, with `git checkout master` | takes each push first, or is being worked on; each `bin/push-host.sh` resets it to the pushed tip at once |

Without the file the channel is `stable` once any `v*` tag exists on the host, and `main` before; `dram channel` then adds `(default: no /home/<user>/.config/dram/channel; dram channel stable|main writes it)`.
`dram channel stable` or `dram channel main` writes the file and says what it means:

```text
[ok] channel: stable — dram update follows the latest release tag (v*)
    the checkout is already at v2026.10.1
```

or `    target vX is N commits from the checkout: dram update`.
Writing the file moves nothing; the next `dram update` does (section 9).
A channel with nothing to follow yet, such as `stable` on a host that has never received a tag, says `[!] nothing to follow yet (no v* tag on this host)`, and `dram update` leaves the checkout where it is.

When the target is not the checkout, the welcome toast says `dram vX available (stable)`, and the bar's updates badge counts one more item, with the tooltip `dram: vX available (stable, N commits) — dram changelog`.
Both read `dram channel --target`.

## 4. Check what is pending

Use it before each update, and over ssh to see what a host has waiting.
It reads and changes nothing.

```sh
dram update --check; echo rc=$?
```

It lists the pending repo updates, `[dram]` included, and the Flatpak updates, whether `pacman -Syu` would resolve them, the fixable CVEs and the channel target.
Then it builds, never switches, the user layer, to prove the flake still evaluates.
On a current host (lantern, 2026-10-06):

```text
==> Pending repo updates (checkupdates into a private copy of the sync databases — read-only)
[ok] no repo updates

==> Pending Flatpak updates (flatpak remote-ls --updates)
[ok] no flatpak updates

==> Vulnerable packages with a fix available (arch-audit -u)

==> Dram (channel stable: the latest release tag)
dram: up to date (v2026.10.1)

==> Proving the dram still evaluates (build only — NOT switched)
$ home-manager build --flake /home/pj/git/dotfiles#pj@lantern --extra-experimental-features nix-command flakes --no-out-link
[ok] dram builds for pj@lantern

==> Check done. Nothing is pending (exit 7). Nothing was changed.
```

| Exit | Means | Last line |
|---|---|---|
| `7` | nothing at all is pending: no package, no Flatpak, no build | `Check done. Nothing is pending (exit 7). Nothing was changed.` |
| `0` | something is pending: the dram line reads `dram: v2026.10.1 -> v2026.10.2 (N commits)`, or a package list is printed, or both | `Check done. Nothing was changed.` |
| another | the flake failed to build: `[!] dram build FAILED for <user>@<host> — fix the flake before 'dram update'` | `Check done. Nothing was changed.` |

Exit 7 is SteamOS's `steamos-update check` convention, so `rc=7` is the healthy weekly answer.
A [checkpoint](../../glossary.md) on the way adds `    via checkpoint vX first (dram update twice)`.

With updates pending, `checkupdates` syncs a private copy of the sync databases and lists them, and `pacman -Sup` then resolves the upgrade against that copy, without root.
It prints `[ok] pacman -Syu resolves`, or pacman's reason as `blocked: failed to prepare transaction (could not satisfy dependencies)`, with one line per broken dependency, such as `installing hyprland (0.58.0-1) breaks dependency 'hyprland=0.57.2' required by hyprland-plugin-hyprfocus`, and `[!] dram update would stop at pacman -Syu; …`.
A blocked upgrade still counts as pending: exit 0.
What to do about one is [chapter 11, "Pacman refuses the upgrade"](11-troubleshooting.md#pacman-refuses-the-upgrade).

### Rehearse a risky one first

Use it when `dram update --check` lists a kernel (`linux`, `linux-lts`), `systemd`, NVIDIA's driver (`nvidia-open`, `nvidia-utils`), or Hyprland and its libraries (`hyprland`, `hypr*`, `aquamarine`), and before the first update after three weeks or more away.
It runs on cabin, under KVM: `tests/upgrade-rehearsal.sh` installs a replica of the host's record and runs the upgrade on it before the host meets it ([tests](../../../tests/README.md)).
It was written on 2026-11-28 and has not had a full run yet.

1. See the plan, starting nothing.
   ```sh
   tests/upgrade-rehearsal.sh --dry-run
   ```
   It names the Archive day the record matches, the replica's plan, and, after `worth a rehearsal:`, the packages that make it worth one.
2. Rehearse.
   ```sh
   tests/upgrade-rehearsal.sh
   ```
   The first run for a record and day builds the replica, in 15 to 40 minutes; each rehearsal after it takes 10 to 20.
   `--host lantern` rehearses lantern's record instead of cabin's.
3. Read the verdict, the last line; the exit says the same.

| Exit | Verdict | Then |
|---|---|---|
| `0` | the upgrade resolves and boots, and every check is clean | `dram update` on the host |
| `3` | it resolves and boots, and a check or a pacman hook failed | read the failed line and its log first |
| `4` | it blocks, with pacman's reason | the host would stop at the same place: for a `[dram]` pin, rebuild and publish first ([Packaging](../../toolchain/packaging/README.md) §9), then rehearse again |
| `5` | it breaks boot | do not update the host; `--keep` keeps the run's disk for a look |
| `1` | no verdict: the network, a tool or the replica failed | the line above it says which |

The replica is the host's record, `inventory/<host>/packages/versions.lock`, as old as its last [harvest](../../glossary.md).
Run `bin/harvest.sh` from the Mac after a good update, so the next rehearsal starts where the host is.
It proves packages and boot, not the desktop: the replica has no NVIDIA card, and neither gamescope nor Hyprland runs in it, so the T4 checks in [tests](../../../tests/README.md) still follow a risky update.

## 5. Update a host

Use it weekly, and when the badge or the welcome toast says a build or packages are waiting.
You need a terminal on the host's own screen: sudo asks for the password once, and over ssh without a terminal the run stops at its sudo step.

1. See what is pending (section 4).
   ```sh
   dram update --check
   ```
   A `blocked:` line means the update would stop at pacman: [chapter 11](11-troubleshooting.md#pacman-refuses-the-upgrade) first.
   A kernel, systemd, NVIDIA or Hyprland jump: rehearse it first (section 4).
2. Update.
   ```sh
   dram update
   ```
3. Answer the orphan question: `y` removes them, `n` keeps them and prints the command for later.
4. Reboot when the `Reboot?` section says so (section 7).
5. When the run ends with `==> checkpoint vX reached, run dram update again`, run `dram update` once more.

It worked when the run ends with `==> Done.`, the `dram doctor --brief` at its end prints `[ok] doctor: all clear`, and `dram version` names the channel's target with no `[!]` line.
To undo it, `dram rollback` returns to the build before it (section 6), and `dram rollback --system` to the packages before it (section 10).

### What each step prints

The system steps come first, and the checkout moves only after `pacman -Syu` went through.
A refused upgrade leaves the checkout, the build record and the switched build as they were, so the dotfiles and `dram` stay those of the running build, over the packages they were made for.
Each heading is a `==>` line, and the `[ok]` lines are what a healthy run prints.

1. Resolve the channel: `Channel stable`, then one of:
   - `[ok] the checkout is the channel target (v2026.10.1 = v2026.10.1)`: nothing to move.
   - `    v2026.10.1 -> v2026.10.2 (N commits), checked out once the upgrade has gone through`: the move waits for step 10.
   - a refusal, before anything changed: uncommitted edits to tracked files, listed, then `[x] uncommitted edits to tracked files in /home/<user>/git/dotfiles — commit them (…), stash them (…), or discard (…); then dram update again`.
     Untracked and ignored files are never in the way.
     The `pkgbuilds/BUILDLOG` case on the builder is [chapter 11, "A dirty checkout blocks an update"](11-troubleshooting.md#a-dirty-checkout-blocks-an-update).
2. Record the running build: `Recording the running build (dram rollback goes back to it)`, then `[ok] taken: v2026.10.1, generation 58; filed under builds/ once the upgrade has gone through`.
3. sudo, once; a background loop keeps the ticket fresh through the upgrade.
4. Keyring: `[ok] archlinux-keyring is current`, or `archlinux-keyring refreshed first` when `pacman -Qu archlinux-keyring` said it was behind.
5. Package cache: `$ sudo paccache -rk2`.
   Two versions of each package stay in `/var/cache/pacman/pkg`, the offline downgrade path section 6 prints.
6. Upgrade: `sudo pacman -Syu`, the official repos and `[dram]` in one transaction.
   Then `[ok] system software up to date` and `[ok] builds/20261006.ac23151.<epoch> (v2026.10.1, generation 58)`: the record of step 2 lands under `~/.local/state/dram/builds/` (section 6).
   A refusal ends the run with `[x] pacman -Syu failed — the checkout, the build record and the switched build are unchanged, and nothing below was run`.
7. Flatpak: `$ sudo flatpak update -y --noninteractive`.
8. pacnew and pacsave: `[ok] none`, or the list and `[!] merge them with: dram pacnew`.
9. Orphans: `[ok] none`, or the list and `Remove them (sudo pacman -Rns)? [y/N]`; `n` prints `kept. Later: sudo pacman -Rns $(pacman -Qqdt)`.
10. Checkout: `$ git -C /home/<user>/git/dotfiles checkout -q --detach v2026.10.2`, or `checkout -q master`, then `[ok] checkout at v2026.10.2`, or `[ok] the checkout stays at v2026.10.1`.
    When the commit is right and the attachment wrong, it is fixed here: `[ok] detached at v2026.10.1 (a push from the Mac waits for dram update)` on stable, `[ok] attached to master (follows pushes from the Mac)` on main.
11. Switch: `Rebuilding the dram (home-manager flake at /home/<user>/git/dotfiles)`, then `[ok] dram rebuilt (current generation active)`, which writes `~/.config/dram/release`.
    A failure prints `[!] dram rebuild FAILED — the PREVIOUS generation is still active, nothing broke`: the checkout has moved and the generation has not, and `dram version` says so until `dram switch` succeeds or `dram rollback` returns.
12. Reboot: `[ok] no reboot needed`, or the reasons and `[!] reboot when convenient` (section 7).
13. Doctor: `dram doctor --brief`, only the warnings, each with its fix.
14. `==> Done.`

A run that stops, at any step, leaves `~/.local/state/dram/last-update-failed` and ends with `[!] dram update stopped at its <step> step: recorded in …`.
The file holds when, the step, pacman's first error line or `dram`'s own message, and the dependency pacman could not satisfy.
Until a run goes through, `dram doctor` warns with the fix for that step, the bar's badge reads "сбой обновления" in red, and the welcome toast adds `dram update failed — dram doctor`.
A failed switch (step 11) counts too: the run goes on to steps 12 and 13, then exits 1.
`dram doctor` also warns when no run has gone through for 10 days.
The fix for each step is [chapter 11, "A dram update that stopped"](11-troubleshooting.md#a-dram-update-that-stopped).

The flags (`dram update --help`):

| Flag | Adds |
|---|---|
| `--clean` | Home Manager generations older than 7 days expired and the Nix store garbage-collected, after the switch (chapter 3); a build whose generation has expired cannot be rolled back to |
| `--full` | `nix flake update` first; `flake.lock` is restored when the new pins fail to switch |
| `--no-switch` | skips step 11 |

## 6. The previous build

Use it when an update left the desktop, a dotfile or a tool wrong, and the packages are fine.
For broken packages or `/etc`, use section 10.

1. List the recorded builds.
   ```sh
   dram builds
   ```
   It is `dram rollback --list`: newest first, with `  (= the running build)` on the current row, in the columns `build  version  commit  gen  recorded`.
   A host that has recorded none prints `    no builds recorded yet (dram update records one before it changes anything)`.
2. Roll back, and answer `y`.
   ```sh
   dram rollback
   ```
3. Paste the printed `sudo pacman -U` lines you want, one per package.
   Nothing in pacman runs by itself.
4. Reboot when one of the pasted lines was a kernel.

It worked when `dram version` names the old build with no `[!]` line, and the desktop is as it was.
To undo it, run `dram rollback` again, which goes forward to the build it just recorded, or `dram update`.

`dram rollback` with no argument goes to the newest record whose commit or generation differs from what runs.
In order, it records the current build (so a second `dram rollback` is forward), asks, checks out the recorded commit (`master` when that is where `master` points, detached otherwise, with the same refusal over uncommitted edits as an update), activates the recorded generation with a dated `bak-<stamp>` suffix, rewrites `~/.config/dram/release`, and prints the package side.
These are the code's own strings (`dotfiles/.local/bin/dram`):

```text
==> Previous build: 20261006.ac23151 (v2026.10.1, recorded 2026-10-06 21:44)
    commit      ac23151 release v2026.10.1: first tagged release: handbook chapter  (now: v2026.10.2)
    generation  58 /nix/store/…-home-manager-generation  (now: 59)
    Roll back to it? (the checkout moves, the generation is activated; pacman lines are printed, not run) [y/N] y
==> Recording the running build first (dram rollback again = forward)
[ok] builds/20261006.<sha>
==> Checkout
$ git -C /home/pj/git/dotfiles checkout -q --detach <commit>
[ok] checkout at v2026.10.1
==> Home Manager generation 58
$ /nix/store/…/activate
[ok] generation 58 active
==> Packages that differ from the previous build (printed, not run — the cache keeps 2 versions)
    sudo pacman -U /var/cache/pacman/pkg/<name>-<old>-x86_64.pkg.tar.zst   # <name> <new> -> <old>
    <name> <new> -> <old>   (not in /var/cache/pacman/pkg: paccache trimmed it; downgrade from the ALA)
    <name> <ver> was not installed in the previous build:  sudo pacman -Rns <name>

[ok] back on v2026.10.1 build 20261006.ac23151. Forward again: dram rollback (to the build just recorded) or dram update
```

Each `dram rollback`, and each `dram update` whose `pacman -Syu` went through, records the build that ran before it under `~/.local/state/dram/builds/<BUILD_ID>.<epoch>/`: `release` (the identity file as it was), `pkgs.txt` (`pacman -Q`), `hm-generation` (`<id> <store path>`) and `commit`.
The last five are kept.

What does not roll back by itself:

- pacman.
  One `sudo pacman -U /var/cache/pacman/pkg/<file>` line is printed per package whose previous version is still in the cache (`paccache -rk2` keeps two), a note for each that is not (the Arch Linux Archive is the way then), a `pacman -Rns` line for a package that did not exist in that build, and `sudo pacman -S <name>` for one removed since.
  `[ok] packages: identical to the previous build` shows when nothing differs.
  The system layer, `/etc` and the hooks and timers of `system/maintenance.sh`, is not part of a build at all: to put packages and `/etc` back together, roll the system back (section 10).
- The kernel.
  It is a package on that list like any other: pasting its `pacman -U` line reinstalls the old kernel and the hook builds the initramfs again, but the running kernel changes only at the next boot, and until then `dram doctor` says `reboot needed`.
- An expired generation.
  After `dram update --clean` has expired it, the record is still listed but cannot be activated: `[x] generation N is gone (… dram update --clean expired it); check out <commit> and dram switch instead`.

`[x] no previous build differs from the running one (<BUILD_ID>); dram rollback --list` means every record is the build that runs now.
`dram rollback N` goes N Home Manager generations back and leaves the checkout alone; it ends with `[ok] generation from <date> is active. Forward again: dram switch`.

## 7. Reboots and checkpoints

`dram update` ends with `Reboot?`, and `dram doctor` has a `reboot needed` line.
Both fire for three reasons:

- `running kernel <ver> is no longer on disk (kernel updated)`;
- `the running Hyprland binary was replaced (hyprland updated)`;
- `~/.local/state/dram/reboot-required` is newer than this boot, which `dram update` writes when `nvidia-utils` or `hyprland` changed version.

While that file is newer than the boot, the welcome toast adds `update applied — reboot to finish`.
After a kernel update the old kernel's modules are gone from disk, so reboot before relying on a USB device or a VPN that needs a module not loaded yet.
`dram switch`, `dram channel`, and a `dram rollback` whose printed pacman lines you did not paste need no reboot; a pasted kernel line does.

A checkpoint is a release whose tag annotation contains the word `checkpoint` (`bin/release.sh --checkpoint`): a build every host passes through, for a change the next build assumes has run.
The way is counted from the build `dram switch` last applied, not from the checkout.
When a checkpoint lies on it, `dram update` warns `[!] checkpoint vX lies between the switched build and <target> — applying it first`, runs the whole flow for it, and ends with `==> checkpoint vX reached, run dram update again` and `    the channel target is vY; this build had to be passed through on the way there`, exit 0.
The second run continues to the target.
A run that checked out a checkpoint or a later tag and then failed before its switch still passes through the checkpoint on the next run, even when the checkout has to step back to it ([Releases](../../operations/releases/README.md#checkpoints)).

## 8. Cut a release on the Mac

Use it to carry commits on `master` to the hosts on channel `stable`.
You need the Mac on `master` with a clean tree, `bash bin/check.sh` green, and Nix or Colima's docker answering for the flake's evaluation.

1. Check the tree.
   ```sh
   cd ~/git/dotfiles
   git status --short                       # prints nothing; on master
   ```
2. See the release, changing nothing.
   ```sh
   bin/release.sh --dry-run
   ```
   It prints the next tag, the `CHANGELOG.md` section, the push targets, and a warning for each commit without a `Changelog:` trailer.
3. Cut it.
   ```sh
   bin/release.sh -m "<one line: what this is>"
   ```
   Variants: `--checkpoint` for a build every host must pass through (section 7); `--no-push` to tag only and push later with `bin/push-host.sh <user>@<address>`; `--no-eval` with no Nix and Colima down, which writes `released without flake evaluation` into the annotation.
4. On each host on channel `stable`, update (section 5).

It worked when `bin/release.sh` exits 0, which it does only when every push went through, and `dram update --check` on a host prints `dram: <current> -> <the new tag> (N commits)`.
A release is not undone by deleting its tag, since the hosts already hold it: commit the fix and cut the next one, and roll a host back with `dram rollback` meanwhile.

Do not push to a host whose login does not exist yet.
While a host is being reinstalled, or still runs an install from before 2026-10, release with `--no-push` and push to the others by hand: such a push fails.

The real run, in order:

1. The tree is clean and on `master`, and `bash bin/check.sh` is green.
2. The flake evaluates: `nix flake check --all-systems --no-build`, in the `nixos/nix` container under Colima on the Mac.
   It exits 1 otherwise, and exits 1 when neither Nix nor Colima's docker answers, unless `--no-eval`.
3. The next tag is `vYYYY.MM.N`, one above the highest N this month.
4. `CHANGELOG.md` gets that section at the top, with the commits since the previous tag in their groups: Removed, Added, Changed, Fixed and Security, picked by each commit's `Changelog:` trailer; a commit without one is Changed, and `Changelog: skip` leaves it out.
5. The file is committed as `release vX: <summary>`, and the annotated tag goes on that commit.
6. `bin/push-host.sh <user>@<address>` runs for each host with `dram.address`, as that host's login (`dram.user`: `ranger@` for lantern).
   A host without an address, like campfire before its reservation, is listed as `not pushed`.

"Nothing new since the last tag" is exit 1 too.
The release notes on a host are `dram changelog` (the latest section), `dram changelog v2026.10.1` (one) and `dram changelog --since v2026.10.1` (each one newer).

What a push does to a host depends on its channel (`bin/push-host.sh --help`).
A host on a branch (`main`) is `git reset --hard` to the pushed tip at once.
A host detached at a release (`stable`) gets its refs updated and keeps its checkout until `dram update` moves it.
On a branch the host refuses a push over uncommitted edits to tracked files and names them, and `--force` discards them.

The dry run of 2026-10-06, two commits after the first tag, for the shape of the output:

```text
==> Preconditions
[ok] tree clean, on master at fc6b90b dram doctor: compare modules/ commits against the last dram sw
[ok] bin/check.sh: all checks passed, 30 warning(s)

==> Release v2026.10.2 (previous: v2026.10.1; N commit(s))

==> CHANGELOG.md section
## v2026.10.2 — 2026-10-06

(dry run: no summary given)

### dram
- dram doctor: compare modules/ commits against the last dram switch, not the generation date

### other
- handbook: chapters 05 backup, 06 theme, 07 packages, 08 secrets (final text)

==> Push targets (bin/push-host.sh)
    cabin  pj@cabin
    lantern  ranger@lantern

==> Dry run: nothing written, tagged or pushed. Next: bin/release.sh -m "<summary>"
```

Since 2026-10-13 the section's heading reads `## v2026.10.2 (2026-10-06)`, and its groups are the five above (`bin/release.sh --help`).

## 9. Change a host's channel

Use it to make a host take each push (`main`), to take it back to releases (`stable`), or to hold it at one release.

To make a host follow each push:

1. Set the channel.
   ```sh
   dram channel main
   ```
2. Update: it checks out `master` and runs the whole flow.
   ```sh
   dram update
   ```

From then on each push from the Mac is live on it at once, since the scripts are symlinks; `dram switch` is still needed after a `modules/` change, and `dram doctor` says so.

To take a host back to releases:

1. Set the channel; the line it prints says `N commits away` before anything moves.
   ```sh
   dram channel stable
   ```
2. Update.
   ```sh
   dram update
   ```
   It checks out the newest tag, which can be older than the commit the host was on when `master` is ahead of the last release: the checkout and generation go back, the packages do not.

To hold a stable host at one release: there is no pin command, since a stable host runs the newest release that has reached it, so the hold is on the Mac's side.
Release with `bin/release.sh -m "…" --no-push`, then `bin/push-host.sh <user>@<address>` only to the hosts meant to move.
To hold a host at an older release after newer tags have landed on it:

```sh
git -C ~/git/dotfiles checkout --detach vX && dram switch
```

`dram doctor` then warns `behind channel stable: vY is N commits from the checkout`, with the fix `dram update`.
Do not run `dram update` while the hold lasts: it moves the checkout to the newest tag.
Update the packages with `sudo pacman -Syu` meanwhile, which does not touch the checkout.

It worked when `dram channel` ends `checked out` and the doctor's dram section shows:

```text
[i] running v2026.10.1 · build 20261006.ac23151 · channel stable · generation 58 (dram version)
[ok] the switched build is the checkout (v2026.10.1)
[ok] channel stable: the checkout is the target (v2026.10.1)
```

Its two warnings: `the checkout (<name>) is not the switched build (<BUILD_ID>)`, fixed by `dram switch`, and `behind channel <ch>: <target> is N commits from the checkout`, fixed by `dram update  (dram changelog for the notes)`.
To undo a change of channel, set the other one and run `dram update`.

## 10. The system, snapshots and rollback

Use it when packages or `/etc` broke the machine: it does not boot right, or a service fails after an update.
Each pacman transaction (`dram update`, `dram apply`, a `pacman -S`) takes a snapper pre snapshot of `/` before and a post snapshot after (`system/pacman-hooks/00-dram-snap-pre.hook`, `system/pacman-hooks/zz-dram-snap-post.hook`).
The newest five pre snapshots get a signed boot entry each, built from that snapshot's own kernel and modules (`system/dram-snapshot.sh`).
systemd-boot lists them below Arch Linux as `Arch snapshot <n> — <date> <description>`, and they are never the default.
`/home` has its own light timeline; `/data/*`, `/var/log`, the pacman cache, the Flatpaks and the Secure Boot keys are separate subvolumes that no rollback touches.

To try an old state, changing nothing: reboot and pick the snapshot's entry, behind rEFInd's Snapshots & recovery tile.
It boots read-only with a RAM overlay: everything works, and nothing written survives the next boot.

To make it the system:

1. List the snapshots and which have a boot entry.
   ```sh
   dram rollback --system
   ```
2. Restore one; it shows a dry run first, then asks `Make snapshot <n> the new root (reboot to finish)? [y/N]`.
   ```sh
   dram rollback --system <n>
   ```
3. Reboot.
   ```sh
   sudo reboot
   ```

`@` becomes `@.broken-<stamp>`, a writable copy of snapshot `<n>` becomes `@`, and the live UKI is built again inside it.
The QEMU drill of 2026-10-11 ended with:

```text
==> done — reboot into the restored root. The old one is @.broken-20261011-100258:
    when the restored system is good: sudo mount -o subvolid=5 /dev/vda2 /mnt && sudo btrfs subvolume delete /mnt/@.broken-20261011-100258
```

It worked when the host boots the normal Arch Linux entry into the restored state.
To undo it, the old root is still there as `@.broken-<stamp>` until you delete it.
Do not delete it until the restored system is good; then use the command the run printed, which names your own device.

The build is not part of it: after a system rollback, `dram version` still names the switched build, and `dram rollback` (section 6) moves that side.
A snapshot from before the YubiKey second factor was switched on lets the password alone in until it ages out ([YubiKeys](../../security/identity/yubikeys.md)).

## Done when

- [ ] `dram version` prints a card whose `commit` is the one `git -C ~/git/dotfiles log -1` shows, with no `[!]` line
- [ ] `dram channel` ends `checked out` (or, with no `~/.config/dram/channel` yet, adds the `(default: …)` note), and `dram channel --target` ends in `0`
- [ ] `dram update --check; echo rc=$?` ends `Nothing is pending (exit 7)` and `rc=7` on a current host
- [ ] `dram update` has run once since this chapter, so `dram builds` lists at least one build marked `(= the running build)`
- [ ] `dram changelog` prints the section for the tag `dram version` names
- [ ] on the Mac, `bin/release.sh --dry-run` reaches `Dry run: nothing written, tagged or pushed`
- [ ] `dram doctor` prints the three dram lines of section 9 with no `behind channel` warning
- [ ] `ls -d ~/.config/dram ~/.config/rice` finds the first and says `No such file` for the second (the first `dram switch` after the rename of 2026-10-06 moved it)
- [ ] `dram rollback --system` lists the pre and post pairs of the last update, and the boot menu shows their entries

## Background

The vocabulary is the Steam Deck's: a build is what runs, a release is a build with a name and notes, a channel decides which build a host follows, and the previous build is one command away.
[Releases and pushes](../../operations/releases/README.md) has the model and what does not map from SteamOS, the [dram page](../../operations/dram/README.md) every flag, and [Common tasks](../../operations/README.md#common-tasks) which command to reach for.
The quoted blocks are from lantern on 2026-10-06 and the Mac for section 8, except the `dram update` and `dram rollback` blocks in sections 5 and 6, which are the code's own strings.

Decided in [0011](../../../decisions/0011-disk-boot-secure-boot-snapshots.md) (the snapshots and their boot entries) and [0013](../../../decisions/0013-software-rules-and-waivers.md) (no AUR helper on the hosts since 2026-10-10).
