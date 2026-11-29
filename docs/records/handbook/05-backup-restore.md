# 5. Backup and restore

[Docs](../../README.md) › [Handbook](README.md) › Backup and restore

How to get a file, a subvolume or a system back, and what protects what until the NAS.
Use it when something is lost, before a reinstall, and for cabin's first backup run.
cabin backs itself up every night with btrbk, to a SATA disk of its own.
No host backs up to another, and the Mac pulls nothing, until the NAS arrives.

## Before you start

- Chapter 4 is done.
- A terminal on the host, at its own screen for the sudo steps, and the Mac for §3.
- `dram.backup.enable` is off by default, so a host has no borgmatic configuration and no timer: `dram backup` says so and stops, and `dram doctor` reports it as information.

## What protects what, today

| You lose | What brings it back | Not covered |
|---|---|---|
| a working system after an update | the pre and post snapshot of `/` and its boot entry; `dram rollback --system` (chapter 4 §10) | nothing |
| a file under `~`, deleted or overwritten | the `/home` snapshots, 5 daily and 2 weekly (§1); on cabin also btrbk's nightly backups, 14 daily, 8 weekly and 12 monthly (§5) | a file younger than the newest snapshot |
| this repo, `~/documents/vault`, `~/documents/finance` | git: committed and pulled to the Mac (chapter 2 §4, [Office](../../toolchain/profiles/office.md)) | work not yet committed and pulled |
| the system pool, in a reinstall | the data pool (`/data/games`, `/data/emulation`, `/data/recordings`) and cabin's work pool are separate filesystems, built so a reinstall can keep them, but today's installer wipes every disk it is given; on cabin, btrbk's copies of `@home`, `@sbctl`, `@emulation` and `@recordings` on the SATA backup disk, which the installer is never given (§5) | elsewhere `~`: copy it off first (§3) |
| a dead NVMe disk on cabin | btrbk's copies on the backup disk (§5) | `@games`, the work pool, anything since the last midnight |
| a dead disk elsewhere, a stolen laptop, cabin's whole case | nothing automatic | each thing you did not copy off (§3) |

## 1. Get a file back from a `/home` snapshot

Use it on any host when a file under `~` was deleted or overwritten in the last few days.
The snapshots are root's alone (`system/snapper/home`), so the restore runs with sudo.

1. List the snapshots: number, date, and type `timeline`, or `pre` and `post` around updates.
   ```sh
   sudo snapper -c home list
   ```
2. See what changed under a path since snapshot `<n>`.
   ```sh
   sudo snapper -c home status <n>..0 | grep '/vault/'
   ```
3. Copy the old file out beside the current one.
   ```sh
   sudo cp -a /home/.snapshots/<n>/snapshot/<user>/path/to/file ~/file.restored
   ```
4. Make it yours.
   ```sh
   sudo chown "$(id -un):" ~/file.restored
   ```

It worked when `~/file.restored` opens and holds what you lost.
To undo it, delete `~/file.restored`; the snapshot and the current file are untouched.

`sudo snapper -c home undochange <n>..0 /home/<user>/path/to/file` puts the file back in place instead.
Do not use `undochange` on a file you still need: it overwrites the current one.
The snapshots live on the same disk as `/home`: they undo mistakes, and they are not a backup.

## 2. Get the system back

Chapter 4 §10: boot a snapshot's entry to try it, `dram rollback --system <n>` to make it the system, and `dram rollback` for the build, the user layer, beside it.

## 3. Copy the irreplaceable set to the Mac

Use it before a reinstall or a retirement, and from time to time on every host until the NAS.
What cannot be downloaded again is documents, game saves without cloud sync, console dumps (BIOS files, your own disc images), keys, and photos; Proton Pass already holds the PINs, the recovery keys and the passphrases.

1. On the Mac, make the folder.
   ```sh
   mkdir -p ~/backups/<host>
   ```
2. Copy each path you keep, one `rsync` each.
   ```sh
   rsync -aHv --info=progress2 <user>@<address>:documents/ ~/backups/<host>/documents/
   rsync -aHv --info=progress2 <user>@<address>:/data/emulation/bios/ ~/backups/<host>/emulation-bios/
   rsync -aHv --info=progress2 <user>@<address>:/data/emulation/saves/ ~/backups/<host>/emulation-saves/
   ```
3. Note the date in your notes.

It worked when a second run of the same `rsync` lines transfers nothing.
To undo it, delete `~/backups/<host>/` on the Mac; nothing on the host changed.

The Mac has no Time Machine destination, so a second, encrypted copy on an external disk is what survives the Mac.
On cabin, btrbk's copy is in the same case as the disks it copies, so this still matters there, and nothing backs up `/data/bulk`: copy its `archive/` to eva.

## 4. cabin: btrbk's first run

Use it once, after `dram apply` has mounted the backup disk at `/backup`, installed `/etc/btrbk/btrbk.conf` and enabled `btrbk.timer` ([Backups](../../operations/backups/README.md#btrbk-to-the-backup-disk)).
The first run sends every subvolume whole, about 40 minutes a terabyte and more for small files, so it starts by hand.
You need a terminal at cabin's screen, with time to let it finish.

1. Check that the backup disk is mounted, from the 870 EVO (`dram-backup`).
   ```sh
   findmnt /backup
   ```
2. See what it would snapshot and send, changing nothing.
   ```sh
   sudo btrbk dryrun
   ```
3. Run it.
   ```sh
   sudo btrbk -v run
   ```
   `watch -n 10 df -h /backup` in another terminal shows it going.
4. See each source beside its newest backup.
   ```sh
   sudo btrbk list latest
   ```
5. Compare one file with its copy.
   ```sh
   sudo cmp ~/documents/<a file> /backup/cabin/home.<YYYYMMDDTHHMM>/pj/documents/<a file> && echo same
   ```

It worked when step 5 prints `same`, and `sudo -v; dram doctor` lists a backup of `home`, `sbctl`, `emulation` and `recordings` in its backup section.
Every later night sends only what changed.
There is nothing to undo: a run only adds snapshots on the sources and backups in `/backup/cabin`, and btrbk's retention prunes them.

## 5. cabin: get a file or a subvolume back from btrbk

Use it on cabin when a file is gone from `~` and from the `/home` snapshots, or a whole subvolume is broken.
The backups are root's alone, in `/backup/cabin`, each a read-only subvolume named for its source and the minute it was taken, such as `home.20261129T0003`.

1. List the backups, newest last.
   ```sh
   sudo btrbk list backups
   ```
2. Copy the file or folder out beside the current one.
   ```sh
   sudo cp -a /backup/cabin/home.<YYYYMMDDTHHMM>/pj/<path> ~/<path>.restored
   ```
3. Make it yours.
   ```sh
   sudo chown -R "$(id -un):" ~/<path>.restored
   ```

It worked when `~/<path>.restored` holds what you lost.
To undo it, delete the `.restored` copy; the backup is read-only and untouched.

A whole subvolume (`@emulation`, `@recordings`; `@home` and `@sbctl` from the Arch ISO) comes back with `btrfs send | btrfs receive` into its pool's top level, and a writable snapshot of it in place of the broken one: the steps are in [Backups](../../operations/backups/README.md#restore), "Restore".

## 6. When the NAS arrives

Use it to turn the host-to-host Borg backups on again.
The Borg module stays in the repo for this.

1. In the host file, set the backup and its peer; `nix flake check` refuses `backup.enable` without a peer.
   ```nix
   backup.enable = true;
   backupPeer = "<nas>";            # the host that stores this host's Borg repository
   backupPeerAddr = "<its address>";
   ```
2. Put the passphrase into `secrets/pj.yaml` by chapter 8, "After the 2026-10 reinstall", whose last step for Borg is:
   ```sh
   bash ~/git/dotfiles/system/secrets-bootstrap.sh --init-borg
   ```
3. Apply the user layer.
   ```sh
   dram switch
   ```
4. Create the repository, once, on the host that writes it.
   ```sh
   borgmatic repo-create --encryption repokey-blake2
   ```
5. Run the first backup.
   ```sh
   dram backup run
   ```
6. On the Mac, load the pull job again.
   ```sh
   bash bin/mac-launchd.sh
   ```

It worked when `dram doctor`'s backup section names the peer reachable and the last archive at most two days old, and the drills in [Backups](../../operations/backups/README.md) pass.
To undo it, set `backup.enable = false` and `dram switch`; the repository on the peer stays.

## Done when

- [ ] `dram doctor` prints `host-to-host backups are paused until the NAS (decisions/0014): no borgmatic config on this host`
- [ ] on cabin, `dram doctor` (after `sudo -v`) shows a backup of `home`, `sbctl`, `emulation` and `recordings` from the last two days, and one file compared equal (§4)
- [ ] you restored one file from a `/home` snapshot with §1
- [ ] the irreplaceable set of this host is on the Mac (§3), dated in your notes

## Background

The Borg setup that ran until 2026-10-10 is in [Backups](../../operations/backups/README.md) and in git history, and it returns with the NAS.
cabin's local backups started again on 2026-11-28, when its SATA disks joined Arch.

Decided in [0029](../../../decisions/0029-cabin-four-disks.md) (cabin's btrbk backups to its own disk) and [0014](../../../decisions/0014-backups-paused-until-nas.md) (host-to-host backups paused until the NAS).
