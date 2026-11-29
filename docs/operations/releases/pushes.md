# Pushes

[Operations](../README.md) › [Releases and pushes](README.md) › Pushes

How commits, tags and the `[dram]` repo reach the hosts, and what a [push](../../glossary.md) does to a host's checkout.
Read it before pushing to a host that has commits or edits of its own, and when a push or a sync fails.
The hosts have no git remote, so everything reaches them from the Mac.
An Arch host gets a git bundle over ssh, and the hosts other than the builder get the `[dram]` package repo through the Mac.

| | |
|---|---|
| Code | `bin/push-host.sh`, `install/lib/bundle.sh`, `bin/sync-dram-repo.sh` |
| Runs on | the Mac (bash 3.2, BSD tools) |
| Needs | git, ssh, rsync |
| Decided in | [D222](../../../decisions/log.md#d222) and [D224](../../../decisions/log.md#d224): Arch hosts only, since 2026-11-28 |

## How it works

| Push | Script | Carries | Lands in |
|---|---|---|---|
| Arch host | `bin/push-host.sh <user>@<address>` | a git bundle of the branch and the tags merged into it, piped over ssh | `~/git/dotfiles` on the host |
| `[dram]` repo | `bin/sync-dram-repo.sh` | the signed packages and the database the builder published | `/var/lib/dram-repo` on every other host with an address |

`bin/release.sh` runs `bin/push-host.sh` for every host with `dram.address` ([Releases](README.md#builds-and-releases)).
`bin/sync-dram-repo.sh` runs by hand.

### Arch hosts

`bin/push-host.sh` bundles the branch and the tags merged into it, pipes the bundle over ssh, and runs `git fetch` on the host.
It pipes through ssh because scp's sftp subsystem dropped the connection on cabin under load on 2026-10-05.
Tracked files update in place, and untracked and ignored files stay as they are, including runtime state such as `themes/current`.

What happens to the checkout depends on the host's channel:

| Host | After the push |
|---|---|
| on a branch (channel `main`) | `git reset --hard` to the pushed tip |
| detached at a release (channel `stable`) | the refs move, the checkout stays; `dram update` there moves it to the newest tag |

On a branch, the host side refuses to reset over uncommitted edits to tracked files, names them, and asks for a commit, a stash or `--force`.
A detached host is not reset, so its edits stay.

Do not push to a host before the Mac has pulled the commits made on it.
The push moves the host's branch to the Mac's: `git reset --hard` on a branch, `git update-ref` when detached, and a commit only the host had then lives in its reflog alone.
Pull it first: `git pull <user>@<address>:git/dotfiles master`, or `HEAD` in place of `master` for a commit made on a detached (stable) host.
`bin/push-host.sh` needs a clean tree on the Mac and `~/git/dotfiles` already cloned on the host.

### Only the branch's history travels

`install/lib/bundle.sh` makes the bundle for `bin/push-host.sh` and for `bin/serve-clone.sh`, the installer's clone.
It carries the branch and the tags whose commit is an ancestor of it, and nothing else.
The Mac's clone also holds the archive tags, which are not ancestors of `master` and reach commits it does not; they stay on the Mac.
After the bundle is written, each ref in it is checked again, and a bundle that carries another branch or a tag the branch does not reach is refused before anything is sent.
`tests/push-bundle.sh` proves it in `bin/check.sh` §25.

A host pushed to before the bundle was narrowed still holds the archive tags.
Once it has a push of the current `master`, this deletes every tag there that `master` does not reach:

```sh
git -C ~/git/dotfiles tag -l --no-merged master | xargs -r git -C ~/git/dotfiles tag -d
```

It names `master`, not `HEAD`: a host on channel `stable` sits detached at its release, and a newer release it has not applied yet is not merged into `HEAD`.
The commits those tags reached stay in the host's object store until `git gc` prunes them, once no reflog entry names them either.

### The `[dram]` repo

cabin builds and signs the `[dram]` packages into `/srv/dram` ([Packaging](../../toolchain/packaging/README.md)).
The hosts' ssh keys for each other are pinned to `borg serve`, so the builder cannot rsync to another host, and the Mac carries the repo.
`bin/sync-dram-repo.sh` reads the host files: the one host with the `builder` role is the source, and every other host with a `dram.address` receives the repo.
It pulls `/srv/dram/` into `~/backups/dram/` on the Mac, then rsyncs that mirror to `/var/lib/dram-repo/` on each receiver.

The signatures travel with the files, so a tampered copy fails pacman's `SigLevel = Required DatabaseRequired`.
`--delay-updates --delete-delay` swap the files in only after the whole transfer, so pacman does not see a new `dram.db.sig` beside an old database.
The script stops when the mirror has no `dram.db.tar.zst` after the pull, so an emptied `/srv/dram` cannot wipe the other hosts' repos.
The Mac's mirror doubles as the backup of the signed repo off the builder.

## Use it

```sh
bin/release.sh -m "<summary>"                   # the usual way: tag, then every push above
bin/push-host.sh <user>@<address>               # commits without a release; a stable host keeps its checkout
bin/sync-dram-repo.sh                           # after each dram pkgs publish on cabin
```

On a host after a push: `dram update --check`, then `dram update`.

## When it breaks

| Symptom | Check | Fix |
|---|---|---|
| `error: uncommitted changes; commit first` | `git status` on the Mac | commit; a push carries commits only |
| `refusing a bundle that carries what master does not reach` | the refs it names; `bash tests/push-bundle.sh` | `install/lib/bundle.sh` let in a tag or a branch beyond `git tag --merged`: put its selection back |
| the host refuses with a list of files | someone edited tracked files on the host | commit or stash them there, or push again with `--force` to discard them |
| `no dram.db.tar.zst after the pull` | `/srv/dram` on the builder is empty or half built | `dram pkgs publish` on cabin, then sync again |
| `want exactly one host with the builder role` | the host files name zero or two builders | give one host the `builder` role |

## Limits

- `bin/sync-dram-repo.sh` goes through the Mac, so the Mac must be up after each publish.
- A host that was off during a publish keeps its old `[dram]` copy until the next sync reaches it; sync before its first `dram update` ([a host that missed releases](README.md#a-host-that-missed-releases)).

The pushes to the Windows PCs and their WSL clones left with Windows on 2026-11-28; the tag `windows-final` keeps them.
