# 0028: A file is named for its subject, and every rename is listed here

[Office of Records](../docs/records/README.md) · accepted 2026-10-20

Tests, tools and folders take the name of what they cover or do, and this record lists each rename with its old name, so an old name in a dated page, an installed copy or a host's state can still be traced.

## Context

The tests mixed two schemes: some were named for their subject (`gaming-switch.sh`, `windows-units.sh`), others for their tier (`t2-vm.sh`, `t3-vm.sh`, `yubikey-t0.sh`).
`tests/push-windows.sh` shared its basename with `bin/push-windows.sh`, so a bare name in `tests/README.md` could mean either.
The one fixture sat loose beside the folder of documents it describes.
`mac-launchd.sh`, which runs only on the Mac, sat in `install/` beside the Arch installer, while every other Mac tool is in `bin/`.

## Decision

- A test is named for its subject first and its kind second: `windows-push.sh`, `install-vm.sh`, `rollback-vm.sh`, `yubikey-offline.sh`.
  Its tier (T0 to T4) stays in its header and in `tests/README.md`.
- A fixture for a host lives in `tests/fixtures/<host>/`, the way a build lives in `windows/build/<host>/`.
- A tool that runs on the Mac lives in `bin/`.
- A rename edits every live reference in the same commit, decision records and the log included.
  `docs/history/` and [ADR 0007](0007-rename-rice-to-dram.md) keep their text as written, and this record keeps the old names, so `bin/check-docs.py` leaves both records out of §6's path check.

| was | is |
|---|---|
| `tests/push-windows.sh` | `tests/windows-push.sh` |
| `tests/t2-vm.sh` | `tests/install-vm.sh` |
| `tests/vm-auto.sh` | `tests/install-vm-auto.sh` (still served to the ISO as `vm-auto.sh`) |
| `tests/t2-bootstrap.sh` | `tests/bootstrap-vm.sh` |
| `tests/t3-vm.sh` | `tests/rollback-vm.sh` |
| `tests/yubikey-t0.sh` | `tests/yubikey-offline.sh` |
| `tests/yubikey-t1.sh` | `tests/yubikey-container.sh` |
| `tests/fixtures/cabin-win.manifest.json` | `tests/fixtures/cabin-win/manifest.json` |
| `install/mac-launchd.sh` | `bin/mac-launchd.sh` |

`tests/yubikey-offline.sh` is not `tests/yubikey.sh`, which would share a basename with `bin/yubikey.sh`.

**Not renamed:**

- The kernel parameter `script=http://10.0.2.2:8000/vm-auto.sh` and the `== vm-auto:` lines on the serial console keep their names, since the ISO and `tests/install-vm.sh` match them.
- The Mac's work folders `~/vm-bench/{t2,t2b,t2-bench,t3,gaming}` keep their names, so the disks already made there are still found.
- `system/initcpio/dram-volatile` still names `tests/t3-vm.sh` in a comment. It is an `/etc` copy that `system/files.tsv` installs, so the comment changes with the file's next real change rather than make every host drift for it.

## Consequences

- No host runs a test, so these renames change nothing on a host.
- The launchd job's plist names `bin/pull-backups.sh`, which did not move, so the job the Mac already has keeps running without a new `bash bin/mac-launchd.sh`. The script finds the repo one level above itself, as it did in `install/`.
- `bin/mac-launchd.sh` is listed with the other `bin/` scripts in [Commands](../docs/commands.md), and `install/` holds only the Arch installer and the Windows install.

## How it is checked

- §6 fails a backticked path or `see:` line in a page that names a file no longer there.
  It does not read comments, echoed strings or `.ps1` text, so each rename also runs `git grep` for the old path and the old basename.
- §13 runs `bin/mac-launchd.sh --help`, and §18 and §19 run `tests/yubikey-offline.sh` and `tests/windows-push.sh`.

## History

- 2026-10-20: accepted; the tests and the Mac's launchd job renamed.
