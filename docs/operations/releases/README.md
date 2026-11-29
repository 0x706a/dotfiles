# Releases and pushes

[Operations](../README.md) › Releases and pushes

How a commit on the Mac becomes what a host runs, and how a host that missed some of it catches up.
Read it to understand what `dram update` moves a host to, and for the two catch-up runbooks at the end: [a host that missed releases](#a-host-that-missed-releases) and [a host that fell behind](#a-host-that-fell-behind).
A [build](../../glossary.md) is a commit, a [release](../../glossary.md) is a tagged build with release notes, a [channel](../../glossary.md) decides which build a host follows, and the previous build is one command away.
The vocabulary is the Steam Deck's, and the hosts are the Arch machines.
The steps to update, roll back and cut a release are [handbook chapter 4](../../records/handbook/04-update-version-rollback.md).

| Part | What it does | Code | Copy alone |
|---|---|---|---|
| Releases | tags the next `vYYYY.MM.N`, writes its `CHANGELOG.md` section, pushes it to every host | `bin/release.sh` | yes, with `bin/push-host.sh` and a check script to gate on |
| Channels | decides whether a host follows the newest release or the newest push | `dram channel`, `dram update` | no: part of `dram` |
| Pushes | carries commits and tags to the hosts as a git bundle, and the `[dram]` repo from the builder to the other hosts | `bin/push-host.sh`, `bin/sync-dram-repo.sh` | each script's header says ([Pushes](pushes.md)) |
| Host records | writes a host's packages, units and `/etc` copies into `inventory/<host>/`, compares two hosts, forgets a retired one | `bin/harvest.sh`, `bin/diff-hosts.sh`, `bin/forget-host.sh` | yes, with ssh and an `inventory/<host>/` layout |

## How the parts fit

The hosts have no git remote.
`bin/release.sh` gates on `bin/check.sh` and on the flake's evaluation, tags the release, and hands each host to `bin/push-host.sh`, whose bundle carries the branch and the tags merged into it ([Pushes](pushes.md#only-the-branchs-history-travels)).
On a host, `dram update` resolves the channel's target among those tags, runs `pacman -Syu`, and checks the target out only once the upgrade has gone through ([dram CLI](../dram/README.md#dram-update)).

```text
Mac:  edit, commit -> bin/check.sh -> bin/release.sh -> bin/push-host.sh (bundle: master + tags)
host: dram update  -> pacman -Syu -> checkout of the channel target -> dram switch -> dram doctor --brief
```

## Builds and releases

A build is a commit of this repo.
Its id is `<commit date>.<short sha>` (`20261006.74acdbe`), the shape of a SteamOS `BUILD_ID`, computed from git and not stored in the repo.

A release is an annotated tag `vYYYY.MM.N` on a build.
The number is the year and the month, and `N` counts up within the month, like SteamOS build numbers (`20240508.1`).
`bin/release.sh` on the Mac cuts one:

```sh
bin/release.sh --dry-run                      # the next tag, the CHANGELOG section, the push targets
bin/release.sh -m "one line: what this is"    # commit CHANGELOG.md, tag, push to every host
bin/release.sh -m "<summary>" --checkpoint    # a build every host must pass through (below)
bin/release.sh -m "<summary>" --no-push       # tag only; bin/push-host.sh later
bin/release.sh -m "<summary>" --no-eval       # no Nix and Colima down: the annotation says so
```

It runs these steps in order:

1. It checks that the tree is clean, on `master`, and that `bash bin/check.sh` passes.
   Then the flake must evaluate: `nix flake check --all-systems --no-build`, with Nix where it is installed, else in a throwaway `nixos/nix` container under Colima, fed the commit's files on stdin and caching its downloads in the docker volume `dram-nix-cache`.
   With neither Nix nor an answering docker it refuses; `--no-eval` releases anyway and adds `released without flake evaluation` to the tag's annotation.
   A dry run evaluates nothing, so it needs neither, and says what a release would evaluate with.
2. It computes the next tag for this month from the existing `v*` tags.
3. It writes a section at the top of `CHANGELOG.md`: the tag, the date, the summary, and the commits since the previous tag.
   The commits are grouped Removed, Added, Changed, Fixed and Security by each commit's `Changelog:` trailer; a commit without one is Changed, and the run, a dry run too, lists each such commit as a warning; `Changelog: skip` leaves a commit out.
4. It commits that file as `release vX: <summary>` and tags the commit, with the summary as the annotation.
5. It runs `bin/push-host.sh <user>@<address>` for every `modules/hosts/*.nix` that sets `dram.address`.

A security fix need not wait on the documentation.
When only the documentation guards fail (`bin/check.sh` §6, §22 and §24), `CHECK_DOCS=warn bin/release.sh -m "<summary>"` turns their findings into warnings for that run, and `bin/release.sh` lists them; every other check and the flake's evaluation still gate.
A §24 finding is a private word in tracked text, which comes out before the commit leaves for GitHub.

`CHANGELOG.md` holds the release notes, newest first, and `dram changelog` prints them on a host.
A host runs the scripts of the build it checked out, so a page that moved on `master` reaches `dram`'s messages there only with the release that carries the move.

## The identity file

`dram switch` writes `~/.config/dram/release` after each successful activation, and `dram rollback` after it activates a generation.
It has the shape of `os-release`, one `KEY=value` per line:

| Key | Value |
|---|---|
| `ID` | `dram` |
| `VERSION_ID` | the nearest `v*` tag at or below the commit, or `0.0.0-dev` before the first release |
| `BUILD_ID` | `<commit date YYYYMMDD>.<short sha>` |
| `COMMIT` | the full sha |
| `BRANCH` | the channel at the time, `stable` or `main` |
| `HOST` | `/etc/hostname` |
| `HM_GENERATION` | the newest Home Manager generation id when the file was written; builds are compared by store path, because a rollback mints a new id for an old path |
| `FLAKE_LOCK` | the first 12 hex digits of `sha256(flake.lock)` |
| `SWITCHED` | ISO 8601 |

`dram version` prints it as a card, and `dram version --json` as one JSON object with the keys in lower case.
The JSON adds `ahead_of`, which is `{tag, commits}` past the nearest tag or `null` on a release, and `checkout`, what the working tree is at.

```text
dram v2026.10.1 · build 20261006.3b1f2c0 · channel stable
  commit       3b1f2c0 (release v2026.10.1: first tagged release)
  host         lantern
  generation   59 (2026-10-06 22:40)
  switched     2026-10-06T22:40:12-06:00
  flake.lock   02075f20f275
```

When the checkout has moved past the switched build, the card says so: the build exists but is not active, and `dram switch` activates it.
`~/.local/state/dram/last-switch`, in epoch seconds, is still written for the scripts that read it.

## Channels

`~/.config/dram/channel` holds one word:

| Channel | `dram update` follows | For |
|---|---|---|
| `stable` | the highest `v*` tag on the host's local refs | a host that runs only cut releases |
| `main` | `master` as last pushed from the Mac | a host that takes each push first, or one being worked on |

`dram channel` prints the channel and its target, and `dram channel stable` or `dram channel main` writes the file.
Without the file the channel is `stable` once a tag exists on the host, and `main` before.
`dram channel --target` prints `<channel> <target> <commits>` for scripts, with `commits` 0 when the checkout is the target; the welcome toast and the bar badge use it.

The slot switch is a checkout.
The hosts' `~/.local/bin` and `~/.config` are symlinks into `~/git/dotfiles`, so the checkout is the live configuration.
`dram update` resolves the channel's target on the local refs, runs the system steps, and only after `pacman -Syu` has gone through runs `git checkout --detach <tag>` on `stable` or `git checkout master` on `main`, then the switch.
A refused upgrade leaves the checkout, the build record and the switched build as they were, so a host keeps the dotfiles and the `dram` that were made for the packages it still has.
It refuses, before pacman runs, when tracked files have uncommitted edits, and says how to commit, stash or discard them; untracked and ignored files stay out of the way.

`dram update --check` adds one line, `dram: <current> -> <target> (N commits)` or `dram: up to date`.
It also resolves the pending upgrade, `pacman -Sup` against a private copy of the sync databases, and prints `blocked: <pacman's reason>` when `pacman -Syu` would refuse it.
It exits 7 when nothing at all is pending (no package, no Flatpak, no build), the convention of SteamOS's `steamos-update check`.
Exit 0 means there is something to apply, and any other exit is the builder's own status: read its output.

`bin/push-host.sh` follows the channel too.
A host on a branch (`main`) is reset to the pushed tip.
A host detached at a release (`stable`) gets its refs updated and keeps its checkout until `dram update` moves it to the newest tag.
So a push makes a release available on a stable host, and the host's `dram update` applies it.
`dram update` also fixes the attachment when the commit is already right: a stable host ends detached at its tag, and a main host attached to `master`.

## Checkpoints

A release whose annotation contains the word `checkpoint` (`bin/release.sh --checkpoint`) is a build every host passes through on its way to a later one.
It mirrors the checkpoint builds of SteamOS's `steamos-atomupd`, for a change the next build depends on: a migration in `dram switch`, a renamed state file, a package that must be installed before the one after it.
When the way from the switched build to the channel's target crosses a checkpoint, `dram update` applies the checkpoint instead and ends with `checkpoint vX reached, run dram update again`, exit 0.
The way is counted from the build that `dram switch` last applied, not from the checkout: a run that checked out a checkpoint or a later tag and then failed before its switch (the switch itself failing, or an older `dram` that moved the checkout before pacman) passes through the checkpoint on the next run, even if the checkout has to step back to it.
A host with no switched build on that way counts from the checkout.
The second run continues to the target, and `dram update --check` says `via checkpoint vX first` when one lies on the way.

## The previous build

Before `dram update` or `dram rollback` changes anything, it takes a record of the running build, and files it under `~/.local/state/dram/builds/<BUILD_ID>.<epoch>/`: `dram rollback` at once, `dram update` once `pacman -Syu` has gone through, so a refused upgrade adds no record:

| File | Holds |
|---|---|
| `release` | the identity file as it was |
| `pkgs.txt` | `pacman -Q` |
| `hm-generation` | `<id> <store path>` of the active Home Manager generation |
| `commit` | the sha |

The last five records are kept, and `dram rollback --list` (or `dram builds`) shows them, newest first, with the running one marked.

`dram rollback` with no argument goes to the newest record whose commit or generation differs from what runs.
It records the current build first, checks out that commit, activates that generation, and rewrites the identity file.
It prints the package side and runs none of it.
That is one `sudo pacman -U /var/cache/pacman/pkg/<file>` line per package whose previous version is still cached (`paccache -rk2` keeps two), and a note for each that is not.
A package that did not exist then gets a `pacman -Rns` line.
`dram rollback N` goes N Home Manager generations back and leaves the checkout alone.

## What a host shows without asking

| Where | What it shows |
|---|---|
| the welcome toast (`welcome.sh`) | `dram vX available (stable)` when the channel's target is not the checkout, `update applied — reboot to finish` while `~/.local/state/dram/reboot-required` is newer than this boot, and `dram update failed — dram doctor` after a run that stopped |
| the bar badge (`waybar-updates.sh`, `custom/updates`) | a pending build counts as one more pending item; the tooltip names the target tag and the channel; after a run that stopped it reads "сбой обновления" in red, with the step and pacman's reason in the tooltip; a click runs `dram update` |
| `dram doctor`, dram section | the running version, build, channel and generation, and a warning with its fix when the last `dram update` stopped, when none has gone through for 10 days, when the checkout is not the switched build, or when the host is behind its channel |

A run of `dram update` that stops, at any step, leaves `~/.local/state/dram/last-update-failed`: when, the step, pacman's first error line or `dram`'s own message, and the dependency pacman could not satisfy when that was the reason.
The next run that goes through deletes it and writes `~/.local/state/dram/last-update`.
A failed switch counts too: the run carries on to its reboot check and doctor, then exits 1.

The badge caches package counts for 30 minutes, so it can disagree with the toast's live count for that long.
The build part of the badge is read from local git each time.

## What does not map from SteamOS

| SteamOS | Here | Why |
|---|---|---|
| A/B root partitions, the update written to the idle slot and booted into | a git checkout plus Home Manager generations | the user layer sits on a mutable Arch root, so there is no second root to flash; git makes the files atomic enough, and a failed `dram switch` leaves the previous generation active |
| a read-only root, `steamos-readonly disable` to touch it | none | pacman owns the packages, and `system/maintenance.sh` converges `/etc` |
| the image as the unit of update | the commit, with pacman as a separate stream | Arch updates packages continuously; the repo pins its own content and `flake.lock`, and `dram update` runs both streams in one command |
| "previous build" boots the other slot | `dram rollback`: the previous commit and generation, and printed `pacman -U` lines | the package side cannot be atomic without a second root, so it is made explicit, and the cache keeps two versions of each package |
| `steamos-select-branch` with rel, rc, beta and main | `dram channel stable` or `main` | two channels cover two kinds of host: one on `main` that takes each push first, and hosts that run only releases |
| an update server (`steamos-atomupd`) | `bin/push-host.sh` from the Mac, tags in the bundle | the hosts have no remote, and the Mac is the source of truth |

System snapshots fill part of the gap since 2026-10-11: `dram rollback --system` makes a snapper snapshot the new root.

## A host that missed releases

Use it when a host was off or out of reach while one or more releases were cut, so `bin/release.sh` could not push to it.
The `[dram]` repo reaches a host by its own route, `bin/sync-dram-repo.sh`, so a host that missed a release may also hold `[dram]` packages older than the build it is moving to.
You need the Mac, the builder (cabin) and the host up, and a terminal on the host's own screen.

Do not run `dram update` on the host before step 1.
lantern, offline for v2026.11.3, still had the Hyprland plugins pinned to `hyprland=0.56.2` in its `[dram]` copy, and its `pacman -Syu` would refuse.

1. On the Mac, carry the `[dram]` repo first.
   ```sh
   bash bin/sync-dram-repo.sh
   ```
2. On the Mac, push the commits and the tags.
   ```sh
   bin/push-host.sh <user>@<address>
   ```
3. On the host, see what is pending: no `blocked:` line, and `via checkpoint vX first` when a [checkpoint](../../glossary.md) lies on the way.
   ```sh
   dram update --check
   ```
4. On the host, update; once more when it ends with `checkpoint vX reached, run dram update again`.
   ```sh
   dram update
   ```
5. On the host, install what the missed releases added to its roles, since `dram update` never reads the package lists.
   ```sh
   dram apply --dry-run
   dram apply
   ```

It worked when `dram doctor` shows no `behind channel` and no `stopped at` line, and `dram version` names the newest release.
To undo it, `dram rollback` returns to the build before the update, and `dram rollback --system` to the packages before it ([handbook chapter 4](../../records/handbook/04-update-version-rollback.md)).
`tests/upgrade-rehearsal.sh --host <host>` on cabin rehearses the upgrade first, from the host's last [harvest](../../glossary.md).

## A host that fell behind

Use it for a host months behind, where the transaction is too big to risk on an ssh session.
A host days or weeks behind needs only `dram update`, with `dram update --check` as the preview.
You need another network for the Arch news, such as a phone's hotspot: archlinux.org is unreachable from this LAN, and the VPN leaves through the same home address ([handbook chapter 11](../../records/handbook/11-troubleshooting.md)).

Do not empty `/var/cache/pacman/pkg` until the host works again: it holds the old versions for a downgrade.

1. Check that no transaction runs, or was cut off: `pgrep -a pacman` prints nothing, and there is no lock file.
   ```sh
   pgrep -a pacman; ls /var/lib/pacman/db.lck
   ```
2. Update the keyring first, since a stale one fails the signatures.
   ```sh
   sudo pacman -Sy archlinux-keyring
   ```
3. Record what the host has, to rebuild or roll back from.
   ```sh
   pacman -Qqe > ~/explicit.txt
   pacman -Q > ~/all-versions.txt
   ```
4. Find the blockers with a dry run.
   ```sh
   sudo pacman -Su --print --print-format '%n'
   ```
   A package that pins `=exact-version` of another vetoes the whole transaction.
   `sudo pacman -Rdd <pkg>` removes only the pinning package, without its dependants; rebuild or replace it afterwards.
5. Read the Arch news from the other network, and check each manual intervention against what is installed: months of Arch carry several.
6. Run the upgrade detached, so it survives a dropped ssh session.
   ```sh
   sudo systemd-run --unit=arch-upgrade \
     --property=StandardOutput=file:/tmp/upgrade.log \
     --property=StandardError=append:/tmp/upgrade.log \
     --property=TimeoutStartSec=infinity \
     pacman -Su --noconfirm --noprogressbar --disable-download-timeout
   ```
7. Follow it until it ends.
   ```sh
   systemctl is-active arch-upgrade
   tail -f /tmp/upgrade.log
   systemctl show arch-upgrade -p Result -p ExecMainStatus
   ```
8. Check and finish: the boot chain, the merges, the user layer, the record.
   ```sh
   dram doctor --boot   # dkms per kernel, pacnew, orphans, failed units, the ESP, a reboot needed
   dram pacnew          # merge each file; do not take the new one blindly
   dram switch          # the Home Manager layer
   dram harvest         # then commit inventory/<host>/
   ```
9. Reboot: the running kernel's modules were replaced on disk.

It worked when `systemctl show arch-upgrade -p Result` prints `Result=success`, and after the reboot `dram doctor --boot` shows no warning.
To undo it, the cache holds the old versions (`sudo pacman -U /var/cache/pacman/pkg/<file>`), `~/all-versions.txt` lists them, and the pre snapshot of the transaction boots from the menu (`dram rollback --system`).

I first used it on cabin on 2026-10-05, about four months and 638 packages behind.
`lib32-audit` and `qemu-block-gluster` stopped that upgrade:

```text
:: installing audit (4.2.1-1) breaks dependency 'audit=4.1.4' required by lib32-audit
:: installing qemu-common (11.1.1-4) breaks dependency 'qemu-common=11.0.1-1' required by qemu-block-gluster
```

Since 2026-10-06 the packages that came from the AUR are vendored, reviewed and built once into the signed `[dram]` repo, so a host no longer builds them itself ([Packaging](../../toolchain/packaging/README.md)).

## Operating it

Cutting a release and moving a host between channels are handbook [chapter 4](../../records/handbook/04-update-version-rollback.md), sections 8 and 9.
Retiring or renaming a host, with `bin/forget-host.sh`, is [chapter 10](../../records/handbook/10-teardown.md) and [chapter 9](../../records/handbook/09-move-or-rename.md).

Decided in [0011](../../../decisions/0011-disk-boot-secure-boot-snapshots.md) (the system snapshots behind `dram rollback --system`) and [D26](../../../decisions/log.md#d26) (Nix on the Mac in a throwaway container under Colima).
