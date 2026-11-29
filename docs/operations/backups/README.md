# Backups

[Operations](../README.md) › Backups

What backs up each machine, how to run and check it, and how to get a file or a subvolume back.
Use it on cabin for the nightly btrbk backups and their restore, and on any host to see what protects it until the NAS.
The steps for a lost file are also [handbook chapter 5](../../records/handbook/05-backup-restore.md).

cabin backs up on its own again since 2026-11-28: every night btrbk sends btrfs snapshots of its home directories, its Secure Boot keys, its emulation tree and its recordings to a SATA disk of its own.
Host-to-host backups have been paused since 2026-10-10, until the NAS arrives.
`dram.backup.enable` is off by default, so a host has no borgmatic configuration and no timer, and the Mac pulls nothing.
Those pieces stay in the repo for the day the NAS arrives, and the eva drive keeps an offline copy by hand.

| Part | What it does | Code | Copy alone |
|---|---|---|---|
| btrbk to the backup disk | snapshots cabin's subvolumes every night and sends them to its backup disk, incrementally | `system/btrbk/`, `system/disks-setup.sh`, `packages/roles/local-backup.txt` | yes, after naming your own pools and target in `btrbk.conf` ([system/btrbk/README.md](../../../system/btrbk/README.md)) |
| borgmatic | backs up each host daily to a peer over ssh, encrypted | `modules/backup.nix` | yes, a Home Manager module: replace the peer, the paths and the passphrase source |
| The Mac's pull | copies each host's Borg repository to the Mac under the Borg lock | `bin/pull-backups.sh`, scheduled by `bin/mac-launchd.sh` | yes, with ssh and rsync on the Mac, borg and rsync on the hosts |
| The offline copy | an encrypted Borg archive of the irreplaceable set on the eva drive, and a plain mirror of this repo | `system/backup-eva.sh` | yes, after changing the drive's label and the source list |

## How the parts fit

cabin's btrbk runs at midnight and writes to the backup disk in the same box; that copy survives a mistake, a broken system pool and a reinstall, not the box.
When host-to-host backups run, each host's borgmatic writes to the other host at 03:00, and the Mac pulls both repositories at 06:00.
The Mac's copy is the third one.
eva is a fourth, offline and by hand.
Until the NAS, what protects the other hosts is their snapper snapshots and what you copy off by hand ([handbook chapter 5](../../records/handbook/05-backup-restore.md)).
`dram doctor` reports the pause as information, and `dram backup` says so and stops ([dram CLI](../dram/README.md#dram-backup)).

## What is backed up

What cannot be downloaded again is small, under 1 GB per host:

| Path | Why |
|---|---|
| `~/git` | this repo and every other repository |
| `~/.ssh` | the keys and the untracked `config.d/` |
| `~/documents` | the vault and the hledger journal |
| `~/pictures`, `~/projects` | |
| `~/.config`, minus caches | includes the host's age key, `~/.config/sops/age` ([Secrets](../../security/identity/secrets.md)) |
| `~/.librewolf` | the browser profile |
| `~/.local/share/atuin`, `~/.local/share/fonts` | shell history, fonts outside the repo |
| `~/.local/share/Steam/userdata` | game settings and saves Steam keeps locally |

A host adds its own paths with `dram.backup.extraSources` in its host file.
Everything else (the Steam library, `~/.cache`, `/nix`, Proton prefixes) downloads again.
That list is borgmatic's; btrbk takes whole subvolumes, below.

## btrbk to the backup disk

cabin's 870 EVO, labelled `dram-backup`, is mounted at `/backup` and holds the backups in `/backup/cabin`, root's alone ([Disks](../../platforms/arch/disks.md)).
btrbk (GPL-3.0-or-later, Arch's extra) comes with the `local-backup` role, and `system/btrbk/btrbk.conf` says what it backs up:

| Pool | Subvolume | Backup name | What it is |
|---|---|---|---|
| `dram-sys` | `@home` | `home` | the home directories: documents, keys (`~/.ssh`, `~/.gnupg` with the `[dram]` signing key, the age key), configuration, game saves |
| `dram-sys` | `@sbctl` | `sbctl` | `/var/lib/sbctl`: the Secure Boot keys |
| `dram-data` | `@emulation` | `emulation` | `/data/emulation`: BIOS files, my dumps, saves |
| `dram-data` | `@recordings` | `recordings` | `/data/recordings`: OBS's takes |

Left out: `@`, which the repo and snapper rebuild; `@games`, which downloads again; the work pool (VM images, models, containers, scratch); and `/data/bulk`.

### How a night runs

Arch's `btrbk.timer` (daily, `Persistent=true`, so a night the PC was off runs at the next boot) starts `btrbk.service`, which runs `btrbk run` as root.
The drop-in `system/btrbk/btrbk-service.conf` makes the service wait for `/backup` and both pools' top levels, so with the backup disk missing the run fails instead of writing into the empty mount point on `/`, and it runs at the lowest CPU and disk priority.
btrbk reads each pool at its top level, which `system/disks-setup.sh` mounts on first access at `/run/btrbk/dram-sys` and `/run/btrbk/dram-data` (subvolid=5, unmounted after 10 idle minutes).
It takes a read-only snapshot of each subvolume into `btrbk_snapshots/` at the top of its pool, then sends it to `/backup/cabin` with `btrfs send` and `btrfs receive`, incrementally from the last snapshot both sides hold.
It takes no snapshot while the backup disk is missing (`snapshot_create ondemand`), so none pile up on the sources.
Each run appends its steps to `/var/log/btrbk.log`.

| Where | Kept |
|---|---|
| on the sources, `btrbk_snapshots/` | every snapshot for 2 days, the first of each day for 7 days in all |
| on the backup disk, `/backup/cabin` | the newest always; 14 daily, 8 weekly and 12 monthly |

btrbk never deletes the newest snapshot that both sides hold, since the next night's send starts from it.

### btrbk and snapper

snapper and btrbk work side by side and never touch each other's snapshots.
snapper's are on the same disk, for undoing a mistake within the day: `/` before and after each pacman transaction, with a boot entry each, and `/home` daily and weekly ([Boot chain](../../platforms/arch/boot-chain.md#snapshots)).
btrbk's live in `btrbk_snapshots/` at each pool's top level, outside both snapper configurations, and exist to be sent to the other disk.

### What it does not cover

- **The box.** The backup disk sits in the same case as the disks it copies: a fire, a theft or a power fault that kills every disk takes the copy too.
  The NAS adds a copy off the machine.
- **Encryption.** The backup disk is unencrypted, as cabin's NVMe disks are, and it holds the Secure Boot keys and `~/.gnupg`.
  A disk that leaves the box (a return, a sale) is erased first: `sudo blkdiscard /dev/disk/by-id/ata-<870 EVO>`.
- **Within the day.** A file made and lost between two nightly runs is in no backup; snapper's `/home` snapshots and git cover part of that.
- **The bulk disk and the left-out subvolumes,** above.
- **The other hosts.** lantern and campfire have no backup disk; their copies wait for the NAS.

### The first run

Use it once, after `dram apply` has mounted the disk and installed btrbk's files.
The first run sends each subvolume whole, at what the 870 EVO writes: about 450 MB/s for large files such as recordings, so roughly 40 minutes a terabyte, and slower for a home directory's many small files.
`sudo btrfs filesystem du -s /home /data/emulation /data/recordings` beforehand says how much it will send.

1. See what it would snapshot and send, changing nothing.
   ```sh
   sudo btrbk dryrun
   ```
2. Run it: every subvolume whole.
   ```sh
   sudo btrbk -v run
   ```
   `watch -n 10 df -h /backup` in a second terminal shows it going.
   btrbk's `--progress` bar needs mbuffer, which is not installed: its author publishes no location, so it has no verdict in the register yet.
3. See each source beside its newest backup, and everything on the disk.
   ```sh
   sudo btrbk list latest
   sudo btrbk list backups
   ```
4. Prove a backup is good: compare a file with its copy, and check the copy is a received, read-only subvolume.
   ```sh
   sudo cmp ~/documents/<a file> /backup/cabin/home.<YYYYMMDDTHHMM>/pj/documents/<a file> && echo same
   sudo btrfs subvolume show /backup/cabin/home.<YYYYMMDDTHHMM> | grep -E 'Received UUID|Flags'   # a UUID, readonly
   ```

It worked when step 4 prints `same`, a received UUID and `readonly`.
Every later night sends only what changed, in seconds to minutes.
There is nothing to undo: a run adds snapshots and backups, and the retention above prunes them.

`dram doctor`'s backup section then checks it every day: the timer and its last run, the newest backup of each source (a warning after 2 days; listing them needs `sudo -v` first), `/backup` and `/data/bulk` mounted, and their free space (a warning below 15 %).

## borgmatic, host to host

`modules/backup.nix` configures borgmatic from Arch's package through Home Manager, with a user timer.

- The timer runs daily at 03:00, with up to an hour of jitter, and catches up after sleep.
- Each host writes to its peer over ssh: `ssh://<user>@<peer address>/./backups/borg/<host>`.
- A ping before the run skips it with exit 75 when the peer is off, and the next day retries.
- Retention keeps 7 daily, 4 weekly and 6 monthly archives.
- Checks run on the repository and the archives every two weeks, and a test extract monthly.
- The passphrase comes from the sops-nix secret `borg_passphrase` when `dram.secrets.enable` is on, else from `~/.config/borgmatic/passphrase`.

Each host's ssh key is pinned on its peer to `borg serve` in `~/.ssh/authorized_keys`, one line per peer:

```text
command="borg serve --restrict-to-path /home/<user>/backups/borg",restrict <peer public key>
```

The repositories are addressed by LAN address (`dram.backupPeerAddr`), because host names do not resolve between the hosts.
A new repository starts with `borgmatic repo-create --encryption repokey-blake2` on the host that writes it.

## The Mac's pull

`bin/pull-backups.sh` runs at 06:00 and at each login, from the launchd job `bin/mac-launchd.sh` installs.
It pulls each host whose host file sets an address and a `backupPeer`, so while backups are paused it has nothing to pull.
For each host it opens one multiplexed ssh connection and probes it.
On the host, `borg --lock-wait 600 with-lock <repo> rsync -a --delete …` copies each repository to `~/backups/borg-stage/<name>/` while it holds the Borg lock, so no copy is taken mid-transaction.
The Mac then rsyncs the staged copy into `~/backups/borg/on-<host>/`, with one retry after 30 seconds.
The 06:05 pull of 2026-10-06 died in rsync's second handshake right after a good probe, which is why one connection now carries every step.

After a successful pull the script touches `on-<host>/.pulled`, and a host pulled less than 20 hours ago is skipped.
launchd replays a missed calendar run after sleep but not after a power-off, so a Mac that was off at 06:00 pulls at the next login.
Each run ends with a `WARN` line for a copy older than two days.
`bash bin/pull-backups.sh --check` prints each copy's age, reads nothing on the hosts, and exits 1 when one is stale.
To force a pull inside the 20 hours, remove `~/backups/borg/on-<host>/.pulled` first.

`on-<host>/` holds what `<host>` stores, which is its peer's repository.
So a retired host's own archives are under `on-<peer>/<host>/`.

## Custody

The Proton Pass copy of the Borg passphrase is the root of trust, with the output of `borg key export <repo-url>` beside it.
The age key that decrypts the passphrase on a host is inside the backup set, and restoring the set needs the passphrase first.
Without the Proton Pass copy, two dead hosts mean two sealed repositories.
The Mac keeps a copy of the passphrase in `~/backups/borg/passphrase`.

## The eva drive and the old disks

eva is a 4 TB USB SSD, NTFS, labeled `eva`, which Linux, macOS and Windows all read.
It is tidied by hand and never wiped.
It holds what is kept, not what is played: an archive of ROMs, old Windows builds, the keepers of the old Arch install, and the offline Borg copy.

`system/backup-eva.sh` is that copy, run by hand with the drive plugged in, or through the `backup-eva` alias.
It finds the drive by its mount point or its label, and mounts it with `udisksctl` when needed.
It creates an encrypted repository (`repokey-blake2`) at `<eva>/backups/borg-dram` once, then a dated archive of `~/git/dotfiles`, `~/.ssh`, `~/pictures` and the editor settings.
It prunes to 7 daily, 4 weekly and 6 monthly archives, and compacts.
It also mirrors this repo's tracked files and `.git` to `<eva>/backup/` in the clear, so they can be browsed without borg; anything git does not track stays out of the mirror.
The passphrase lives in Proton Pass as "borg eva backup".

The old disks of cabin go once their contents are out.
The SSK, the old Windows disk, was wiped on 2026-10-12 and is a spare.
The Crucial P2 becomes a Borg target once its keepers are copied off.

## Restore

### A file or folder from btrbk

Use it on cabin, as root, since `/backup` is root's alone.
Each backup is a read-only subvolume named for its source and the minute it was taken: `home.20261129T0003`.

1. List every backup, newest last.
   ```sh
   sudo btrbk list backups
   ```
2. Browse one.
   ```sh
   sudo ls /backup/cabin/home.<YYYYMMDDTHHMM>/pj/
   ```
3. Copy the file or folder out beside the current one.
   ```sh
   sudo cp -a /backup/cabin/home.<YYYYMMDDTHHMM>/pj/<path> ~/<path>.restored
   ```
4. Make it yours.
   ```sh
   sudo chown -R "$(id -un):" ~/<path>.restored
   ```

It worked when `~/<path>.restored` holds what was lost.
To undo it, delete the `.restored` copy: the backup is read-only.

### A whole subvolume from btrbk

Use it when a whole subvolume is broken, here `@emulation`.
It comes back with `btrfs send` and `btrfs receive`, then a writable snapshot of what was received, in place of the broken one.

Do not start while a btrbk run is due or something still uses the subvolume: step 1 stops the timer and step 2 needs the subvolume unmounted.

1. Stop the timer, so no run starts in the middle.
   ```sh
   sudo systemctl stop btrbk.timer
   ```
2. Unmount the subvolume, after closing what uses it.
   ```sh
   sudo umount /data/emulation
   ```
3. Go to the pool's top level, an automount.
   ```sh
   cd /run/btrbk/dram-data
   ```
4. Move the broken subvolume aside; it stays until step 9.
   ```sh
   sudo mv @emulation @emulation.broken-$(date +%F)
   ```
5. Receive the backup into the top level.
   ```sh
   sudo btrfs send /backup/cabin/emulation.<YYYYMMDDTHHMM> | sudo btrfs receive .
   ```
6. Make a writable snapshot of it under the subvolume's name, then delete the received copy.
   ```sh
   sudo btrfs subvolume snapshot emulation.<YYYYMMDDTHHMM> @emulation
   sudo btrfs subvolume delete emulation.<YYYYMMDDTHHMM>
   ```
7. Mount it again, and start the timer.
   ```sh
   cd /; sudo mount /data/emulation; sudo systemctl start btrbk.timer
   ```
8. Check it: `findmnt /data/emulation` shows it mounted, and its files are there.
9. Once the restored subvolume is good, delete the broken one.
   ```sh
   sudo btrfs subvolume delete /run/btrbk/dram-data/@emulation.broken-<date>
   ```

To undo it before step 9, the broken subvolume is still there as `@emulation.broken-<date>`.
The next night's run may send that subvolume whole again.

`@home` cannot be unmounted while you are logged in, so it comes back the same way from the Arch ISO.
Mount `dram-sys` with `mount -o subvolid=5 /dev/disk/by-label/dram-sys /mnt` and `dram-backup` with `mount --mkdir /dev/disk/by-label/dram-backup /backup`, then run the `mv`, `send | receive`, `snapshot` and `delete` steps in `/mnt`.
`@sbctl` comes back likewise after a reinstall, before `system/secureboot-setup.sh` would make new keys.

### From borg

Use it once host-to-host backups run again.

```sh
dram backup list                                      # the archives in this host's repository
dram backup restore ~/.kube/config                    # from the newest archive, into /tmp/dram-restore/
borgmatic extract --archive latest --path home/<user>/.kube/config --destination /tmp/rt
diff /tmp/rt/home/<user>/.kube/config ~/.kube/config  # the quarterly drill: extract, then compare
```

A copy on the Mac restores there once borg is installed (`brew install borgbackup`):

```sh
export BORG_PASSCOMMAND="cat $HOME/backups/borg/passphrase"
borg list --last 3 ~/backups/borg/on-<peer>/<host>
borg check --verify-data ~/backups/borg/on-<peer>/<host>
```

## Turning backups on again

In the host file, set `backup.enable = true`, `backupPeer` and `backupPeerAddr`; `nix flake check` refuses the first without the other two.
Then put the passphrase into `secrets/pj.yaml` with `system/secrets-bootstrap.sh --init-borg`, run `dram switch`, `borgmatic repo-create`, and `dram backup run`.
Handbook [chapter 5](../../records/handbook/05-backup-restore.md) has the steps, and `bash bin/mac-launchd.sh` installs the Mac's job again.

## Retiring a host or the Mac

Retiring a host is handbook [chapter 10](../../records/handbook/10-teardown.md).
On the host, `system/decommission.sh` prints by default each artifact the host holds or is named by: its repository on the peer, the Mac's mirror, the pinned `authorized_keys` line, the sops recipient.
On the Mac, `bin/forget-host.sh <host>` removes the host's files from the repo, which also takes it off the Mac's pull, and deletes the Mac's copy of its archives only with `--delete-backups`.
`bash bin/mac-launchd.sh --uninstall` removes the pull job, and `--status` shows it.

## Operating it

Backup and restore are handbook [chapter 5](../../records/handbook/05-backup-restore.md), and the secrets behind them [chapter 8](../../records/handbook/08-secrets.md).

Decided in [0029](../../../decisions/0029-cabin-four-disks.md) (cabin's disks and its btrbk backups), [0014](../../../decisions/0014-backups-paused-until-nas.md) (host-to-host backups paused until the NAS), [D47](../../../decisions/log.md#d47) (eva is never wiped), [D50](../../../decisions/log.md#d50) (the old disks go once emptied) and [D238](../../../decisions/log.md#d238) (the doctor's btrbk checks; no mbuffer).
