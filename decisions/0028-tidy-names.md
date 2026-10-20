# 0028: A file is named for its subject, and every rename is listed here

[Office of Records](../docs/records/README.md) · accepted 2026-10-20

Tests, tools and folders take the name of what they cover or do, and this record lists each rename with its old name, so an old name in a dated page, an installed copy or a host's state can still be traced.

## Context

The tests mixed two schemes: some were named for their subject (`gaming-switch.sh`, `windows-units.sh`), others for their tier (`t2-vm.sh`, `t3-vm.sh`, `yubikey-t0.sh`).
`tests/push-windows.sh` shared its basename with `bin/push-windows.sh`, so a bare name in `tests/README.md` could mean either.
The one fixture sat loose beside the folder of documents it describes.
`mac-launchd.sh`, which runs only on the Mac, sat in `install/` beside the Arch installer, while every other Mac tool is in `bin/`.
In `system/`, sixteen setup scripts were named `<topic>-setup.sh`, but the boot look's three were `system-dram.sh`, `apply-refind.sh` and `apply-ly.sh`: the first said neither "boot" nor what it does, and `apply-` read like `dram apply`, `apply-hooks.tsv` and `apply-windows.sh`.
The pacman hooks sat in `system/hooks/`, except `99-refind.hook` beside it, and "hook" also means the `dram apply` hooks of `system/apply-hooks.tsv`.
The Windows render of a host's documents in DSC 3's form was `render-v3.nix` and its test `windows-v3.sh`, while the schema it writes is 0.3 and the schemas it is checked against sit in `tests/schemas/dsc/`, so "v3" read as a third version of the render.

## Decision

- A test is named for its subject first and its kind second: `windows-push.sh`, `install-vm.sh`, `rollback-vm.sh`, `yubikey-offline.sh`.
  Its tier (T0 to T4) stays in its header and in `tests/README.md`.
- A fixture for a host lives in `tests/fixtures/<host>/`, the way a build lives in `windows/build/<host>/`.
- A tool that runs on the Mac lives in `bin/`.
- A script in `system/` that installs and configures one topic is `<topic>-setup.sh`; one that hardens, maintains or enrols a host keeps a name for what it does (`harden.sh`, `maintenance.sh`, `tpm2-enroll.sh`).
  The pacman hooks share one folder, `system/pacman-hooks/`, named like the harvest's `hosts/<host>/etc/pacman-hooks.txt`.
  A source file keeps the name of its installed copy only where a tool needs it (a hook's basename); otherwise it drops what its folder already says (`system/wsl/fstrim.conf`).
- A file for DSC 3 says `dsc3`, as `tests/schemas/dsc/` says `dsc`; the schema keeps its own number (`windows.schema = "0.3"`) and `bin/winget-diff.rb` keeps its `--v3` switch.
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
| `system/system-dram.sh` | `system/boot-screens-setup.sh` |
| `system/apply-refind.sh` | `system/refind-setup.sh` |
| `system/apply-ly.sh` | `system/ly-setup.sh` |
| `system/hooks/` | `system/pacman-hooks/` |
| `system/99-refind.hook` | `system/pacman-hooks/99-refind.hook` |
| `system/wsl/fstrim-wsl.conf` | `system/wsl/fstrim.conf` |
| `windows/render-v3.nix` | `windows/render-dsc3.nix` |
| `tests/windows-v3.sh` | `tests/windows-dsc3.sh` |

`tests/yubikey-offline.sh` is not `tests/yubikey.sh`, which would share a basename with `bin/yubikey.sh`.

**Not renamed:**

- The kernel parameter `script=http://10.0.2.2:8000/vm-auto.sh` and the `== vm-auto:` lines on the serial console keep their names, since the ISO and `tests/install-vm.sh` match them.
- The Mac's work folders `~/vm-bench/{t2,t2b,t2-bench,t3,gaming}` keep their names, so the disks already made there are still found.
- `system/initcpio/dram-volatile` still names `tests/t3-vm.sh` in a comment. It is an `/etc` copy that `system/files.tsv` installs, so the comment changes with the file's next real change rather than make every host drift for it.
- `system/dram-snapshot.sh` still names `system/hooks/00-dram-snap-pre.hook` in a comment. `system/files.tsv` installs it as `/usr/local/lib/dram/dram-snapshot` on every metal host, so the comment also waits for the file's next real change.
- The files the boot scripts write onto a host still name the scripts' old names, each waiting for its next real change: `refind.conf` on the ESP, `/usr/local/lib/dram/refind-update`, `/usr/local/lib/dram/refind-first` and `dram-refind-first.service` (from heredocs in `system/refind-setup.sh`), `system/pacman-hooks/99-refind.hook`, and `/etc/ly/config.ini` or `config.lua` (from `system/ly-setup.sh`).
  Changing them now would rewrite each file on every desktop host for a comment, and the unit without a `daemon-reload`.
- `pkgs/dram-gaming-mode/ly-prepare` names `system/apply-ly.sh` in a comment. It is a package source with a pinned checksum, so the comment changes at the package's next release.

## Consequences

- No host runs a test, so these renames change nothing on a host.
- The `system/` renames change no installed file except the rEFInd theme on the ESP: `system/refind-setup.sh` copies `system/refind-letterpress/` whole whenever it differs, and its README and a `theme.conf` comment name the new scripts, so the next accepted boot-look hook copies the theme once more.
  `dram` reads `system/apply-hooks.tsv` and `system/files.tsv` from the same checkout as the scripts, so an update or a rollback to an older tag gets the names and the tables together.
  Each installed hook and `/etc/systemd/system/fstrim.*.d/wsl.conf` keeps its target name and bytes, so `dram doctor` sees no drift.
  `system/harden.sh` now calls `system/ly-setup.sh`. `dram apply` asks before every run of an `ask` hook, changed or not, and `ly-setup.sh` writes the same config as before, so the edit neither makes the hardening run nor changes the greeter.
- The launchd job's plist names `bin/pull-backups.sh`, which did not move, so the job the Mac already has keeps running without a new `bash bin/mac-launchd.sh`. The script finds the repo one level above itself, as it did in `install/`.
- `bin/mac-launchd.sh` is listed with the other `bin/` scripts in [Commands](../docs/commands.md), and `install/` holds only the Arch installer and the Windows install.
- The DSC 3 render's new name changes `windows/build/<host>/inputs.json` and nothing staged, since no host's schema is 0.3.
  The same render carries `system/refind-setup.sh`, the rEFInd script's new name, into `install/windows/dram-windows/boot-guard.ps1`'s comments and the `dram doctor` hint in `install/windows/dram-windows/dram.ps1`, so the next push to cabin-win sends a new `boot-guard.ps1` and a new engine, both with the same behaviour.

## How it is checked

- §6 fails a backticked path or `see:` line in a page that names a file no longer there.
  It does not read comments, echoed strings or `.ps1` text, so each rename also runs `git grep` for the old path and the old basename.
- §13 runs `bin/mac-launchd.sh --help`, and §18 and §19 run `tests/yubikey-offline.sh` and `tests/windows-push.sh`.
- §13 runs `--help` on the three renamed boot scripts, and §16 runs `system/ly-setup.sh` through `tests/gaming-switch.sh`.
- §19 fails when a build's `inputs.json` still names `windows/render-v3.nix`, and `tests/windows-dsc3.sh` renders cabin-win in DSC 3's form through the renamed file.

## History

- 2026-10-20: accepted; the tests and the Mac's launchd job renamed.
- 2026-10-20: the boot look's setup scripts renamed and the pacman hooks gathered in `system/pacman-hooks/` ([D210](log.md#d210)).
- 2026-10-20: the DSC 3 render and its test renamed ([D211](log.md#d211)).
