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
`packages/` and `pkgs/` were the same word twice, one for the lists of what a host installs and one for the recipes `[dram]` builds, and in a Nix flake `pkgs` also reads as the package set every module takes.
The `[dram]` repo's public key sat among the recipes as `pkgs/dram.asc`, away from the other public keys in `keys/`, and `packages/aur.txt`, empty by policy since 2026-10-06, was a list that four readers had to step around.
`hosts/` held what `dram harvest` records about each machine, while `modules/hosts/` and `windows/hosts/` hold the host files that declare one, so the same word named both the declaration and the record.
`docs/operations/dram/windows.md` repeated the command table, the folder layout and the rules of `docs/platforms/windows/dram-ps1.md`, so a change to `dram.ps1` had two pages to keep in step.
The boot screens' palette, their four themes and the script that renders their images sat loose among the setup scripts and `/etc` files of `system/`.
The Plymouth theme's page sat in `docs/design/shell-and-bars/plymouth.md`, away from the theme, because `system/plymouth-setup.sh` installed every file of the folder and a README there would have ridden in every UKI.
Two pages had names their branch did not: the Windows look's page was `docs/design/themes/windows.md`, which beside the other themes' pages read as a theme called Windows, and the System hooks' page was `docs/platforms/arch/hooks.md`, which read as the pacman hooks of `system/pacman-hooks/`.
`bin/serve-repo.sh` hands a clone of this repo to the Arch ISO, while every other "repo" in `bin/` is the `[dram]` package repo (`pkgs.sh`, `sync-dram-repo.sh`).

## Decision

- A test is named for its subject first and its kind second: `windows-push.sh`, `install-vm.sh`, `rollback-vm.sh`, `yubikey-offline.sh`.
  Its tier (T0 to T4) stays in its header and in `tests/README.md`.
- A fixture for a host lives in `tests/fixtures/<host>/`, the way a build lives in `windows/build/<host>/`.
- A tool that runs on the Mac lives in `bin/`.
- A script in `system/` that installs and configures one topic is `<topic>-setup.sh`; one that hardens, maintains or enrols a host keeps a name for what it does (`harden.sh`, `maintenance.sh`, `tpm2-enroll.sh`).
  The pacman hooks share one folder, `system/pacman-hooks/`, named like the harvest's `inventory/<host>/etc/pacman-hooks.txt`.
  A unit, a udev rule or a pacman hook keeps its installed name, so the name `systemctl`, `udevadm` or pacman prints greps back to its source.
  A drop-in or a fragment is named for what it configures (`system/wsl/fstrim.conf`).
- A file for DSC 3 says `dsc3`, as `tests/schemas/dsc/` says `dsc`; the schema keeps its own number (`windows.schema = "0.3"`) and `bin/winget-diff.rb` keeps its `--v3` switch.
- The recipes for `[dram]` live in `pkgbuilds/`, Arch's word for them; each recipe folder keeps its package's name, and `bin/pkgs.sh` keeps the name of `dram pkgs`.
  The public keys share `keys/`, the repo's as `keys/dram-repo.asc`.
  A list that is empty by policy is removed rather than kept for its readers.
- "hosts" names the host files that declare a machine, `modules/hosts/` and `windows/hosts/`; what a machine is and has, the harvest and its hand-written page, is its inventory, `inventory/<host>/`.
- A command has one page, in the division that holds its code: `dram.ps1`'s is `docs/platforms/windows/dram-ps1.md`, and the dram CLI's pages link to it.
- The parts of one look share a folder: the boot screens' palette, themes and generator are `system/boot-screens/`, while the setup scripts that install them stay flat in `system/` with the other setup scripts.
  A theme's page is the README in its folder; `system/plymouth-setup.sh` installs a Plymouth theme without its Markdown.
- A page takes the name and title of its branch: `windows-look.md` is the Windows look, `system-hooks.md` the System hooks.
  A tool that hands out this repo says so in its name: `bin/serve-clone.sh`, since "repo" alone means `[dram]`.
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
| `pkgs/` | `pkgbuilds/` |
| `pkgs/dram.asc` | `keys/dram-repo.asc` |
| `packages/aur.txt` | removed |
| `hosts/` | `inventory/` |
| `docs/operations/dram/windows.md` | merged into `docs/platforms/windows/dram-ps1.md` |
| `system/refind-letterpress/` | `system/boot-screens/refind-letterpress/` |
| `system/refind-catppuccin/` | `system/boot-screens/refind-catppuccin/` |
| `system/plymouth-letterpress/` | `system/boot-screens/plymouth-letterpress/` |
| `system/plymouth-catppuccin/` | `system/boot-screens/plymouth-catppuccin/` |
| `system/house-palette.sh` | `system/boot-screens/house-palette.sh` |
| `system/gen-boot-assets.py` | `system/boot-screens/gen-boot-assets.py` |
| `docs/design/shell-and-bars/plymouth.md` | `system/boot-screens/plymouth-letterpress/README.md`, its Catppuccin section `system/boot-screens/plymouth-catppuccin/README.md` |
| `docs/design/themes/windows.md` | `docs/design/themes/windows-look.md` |
| `docs/platforms/arch/hooks.md` | `docs/platforms/arch/system-hooks.md` |
| `bin/serve-repo.sh` | `bin/serve-clone.sh` |

`tests/yubikey-offline.sh` is not `tests/yubikey.sh`, which would share a basename with `bin/yubikey.sh`.

**Not renamed:**

- The kernel parameter `script=http://10.0.2.2:8000/vm-auto.sh` and the `== vm-auto:` lines on the serial console keep their names, since the ISO and `tests/install-vm.sh` match them.
- The Mac's work folders `~/vm-bench/{t2,t2b,t2-bench,t3,gaming}` keep their names, so the disks already made there are still found.
- `system/initcpio/dram-volatile` still names `tests/t3-vm.sh` in a comment. It is an `/etc` copy that `system/files.tsv` installs, so the comment changes with the file's next real change rather than make every host drift for it.
- `system/dram-snapshot.sh` still names `system/hooks/00-dram-snap-pre.hook` in a comment. `system/files.tsv` installs it as `/usr/local/lib/dram/dram-snapshot` on every metal host, so the comment also waits for the file's next real change.
- The files the boot scripts write onto a host still name the scripts' old names, each waiting for its next real change: `refind.conf` on the ESP, `/usr/local/lib/dram/refind-update`, `/usr/local/lib/dram/refind-first` and `dram-refind-first.service` (from heredocs in `system/refind-setup.sh`), `system/pacman-hooks/99-refind.hook`, and `/etc/ly/config.ini` or `config.lua` (from `system/ly-setup.sh`).
  Changing them now would rewrite each file on every desktop host for a comment, and the unit without a `daemon-reload`.
- `pkgbuilds/dram-gaming-mode/ly-prepare` names `system/apply-ly.sh` in a comment. It is a package source with a pinned checksum, so the comment changes at the package's next release.
- `pkgbuilds/dram-case-display/dram-case-display.service`, `60-dram-case-display.rules` and `dram-case-display.sysusers` name `pkgs/dram-case-display` in their first line, for the same reason: a new checksum and a rebuild would follow, and `bin/repro.sh` would no longer match the published build.
- The stanza `system/pacman-dram-repo.sh` writes into `/etc/pacman.d/dram.conf` still names `pkgs/OVERRIDES` and `pkgs/dram.asc`, since a new text would rewrite that file on every metal host for a comment.
- `install/windows/dram-windows/case-display.ps1` names `pkgs/dram-case-display/README.md` in a comment. It is staged to cabin-win as it is, so the comment changes with the script's next real change.
- `.gitignore` keeps its `pkgs/*/` lines beside the new `pkgbuilds/*/` ones, so the makepkg leftovers git does not move on the builder stay ignored.
  `dram doctor` reads `pkgbuilds/manifest.txt` and `keys/dram-repo.asc`, or `pkgs/manifest.txt` and `pkgs/dram.asc` in a checkout from before the rename.
  Both go once every host has run the release with the move and the seven days of `dram update --clean`'s generations have passed.
- `install/windows/dram-windows/look.ps1` names `docs/design/themes/windows.md` in two comments. It is staged to both PCs as it is, so the comments change with the script's next real change.
- `system/limits-hyprland.conf` names `docs/platforms/arch/hooks.md` in a comment. It is an `/etc` copy that `system/files.tsv` installs, so the comment waits for the file's next real change.
- `dram pkgs`, `bin/pkgs.sh`, `~/.cache/dram-pkgs`, `/srv/dram`, `/var/lib/dram-repo` and the harvest's `inventory/<host>/packages/aur.txt` keep their names: the first two are the subcommand, the rest live on hosts.

## Consequences

- No host runs a test, so these renames change nothing on a host.
- The `system/` renames change no installed file except the rEFInd theme on the ESP: `system/refind-setup.sh` copies the rEFInd theme folder (then `system/refind-letterpress/`, now `system/boot-screens/refind-letterpress/`) whenever it differs, and a `theme.conf` comment names the new scripts, so the next accepted boot-look hook copies the theme once more.
  `dram` reads `system/apply-hooks.tsv` and `system/files.tsv` from the same checkout as the scripts, so an update or a rollback to an older tag gets the names and the tables together.
  Each installed hook and `/etc/systemd/system/fstrim.*.d/wsl.conf` keeps its target name and bytes, so `dram doctor` sees no drift.
  `system/harden.sh` now calls `system/ly-setup.sh`. `dram apply` asks before every run of an `ask` hook, changed or not, and `ly-setup.sh` writes the same config as before, so the edit neither makes the hardening run nor changes the greeter.
- The launchd job's plist names `bin/pull-backups.sh`, which did not move, so the job the Mac already has keeps running without a new `bash bin/mac-launchd.sh`. The script finds the repo one level above itself, as it did in `install/`.
- `bin/mac-launchd.sh` is listed with the other `bin/` scripts in [Commands](../docs/commands.md), and `install/` holds only the Arch installer and the Windows install.
- The DSC 3 render's new name changes `windows/build/<host>/inputs.json` and nothing staged, since no host's schema is 0.3.
  The same render carries `system/refind-setup.sh`, the rEFInd script's new name, into `install/windows/dram-windows/boot-guard.ps1`'s comments and the `dram doctor` hint in `install/windows/dram-windows/dram.ps1`, so the next push to cabin-win sends a new `boot-guard.ps1` and a new engine, both with the same behaviour.
- Nothing installed names `pkgbuilds/` or the key's path: `[dram]` is served from `/var/lib/dram-repo` and `/srv/dram`, and `system/pacman-dram-repo.sh` pins the key's fingerprint, not its file.
  The script reads the key from the same checkout it runs from and writes the same `dram.conf`, so the move rewrites nothing on a host.
  `dram update` ends with the `dram doctor` of the release it started from, and the checkpoint release before the move already reads both layouts, so that first run on the new tree finds the manifest and the key.
- Only `dram harvest` writes `inventory/` on a host, and it is a call of its own that runs the new checkout's `dram`; `dram update` never reads the folder, so the move needs no release that reads both names.
  A harvest left uncommitted on a host stops `dram update`, as any edit to a tracked file does, so it is committed and pulled to the Mac first; a file the harvest added and git never tracked stays behind in `hosts/<host>/` after the update, and is deleted by hand.
- The page merge changes nothing on a host: no staged file or render input names either page.
- The pages' and `serve-clone.sh`'s new names change nothing on a host: two render inputs name the Windows look's page in a comment, so the Windows renders change only in `windows/build/<host>/inputs.json`; `system/maintenance.sh` and `waybar-updates.sh` change in a comment; `serve-clone.sh` runs on the Mac, and the tar it serves is still `dotfiles.tar`.
- A foreign package that is not in `pkgbuilds/manifest.txt` is unaccounted, with no list left to silence the warning; the hint is to vendor it or remove it.
- The Windows renders change only in `windows/build/<host>/inputs.json`: three render inputs name the case display's page in a comment, and no document or staged file changes.
- The boot screens' destinations take their names from the theme, so `<ESP>/EFI/refind/themes/letterpress/` and `/usr/share/plymouth/themes/letterpress/` stay where they are.
  `system/plymouth-setup.sh` compares the theme without its README with the installed copy, so the move alone rebuilds no UKI; the same release gives the splash the PC's `mark.png` ([D215](log.md#d215)), so the UKIs rebuild once.
  `system/refind-setup.sh` stages the rEFInd theme with the PC's page as its `background.png` and without its README, so the next accepted boot-look hook copies it to the ESP once more and the README leaves the ESP.
  cabin-win and thermos stage the PC's page as `wallpaper.png`, a new path, and `letterpress.png` leaves the manifest, so both PCs set the wallpaper once, with `bin/push-windows.sh --apply`; an older tag's scripts find the themes in their own tree.

## How it is checked

- §6 fails a backticked path or `see:` line in a page that names a file no longer there.
  It does not read comments, echoed strings or `.ps1` text, so each rename also runs `git grep` for the old path and the old basename.
- §13 runs `bin/mac-launchd.sh --help`, and §18 and §19 run `tests/yubikey-offline.sh` and `tests/windows-push.sh`.
- §13 runs `--help` on the three renamed boot scripts, and §16 runs `system/ly-setup.sh` through `tests/gaming-switch.sh`.
- §19 fails when a build's `inputs.json` still names `windows/render-v3.nix`, and `tests/windows-dsc3.sh` renders cabin-win in DSC 3's form through the renamed file.
- §6 reads backticked paths under `pkgbuilds/`, which replaced `pkgs/` in its list of top-level folders, so a page left naming `pkgs/` is no longer matched as a path; `git grep` covers it.
  §12 runs `bin/pkgs.sh check` against `pkgbuilds/`, §4 leaves `pkgbuilds/` out of shellcheck as it left out `pkgs/`, and §3 reads the harvested `inventory/<host>/packages/aur.txt` for AUR names.
- §13 runs `--help` on `system/boot-screens/gen-boot-assets.py`, and `bin/gen-commands-doc.py` lists it with the `system/` scripts; §22 places the folder under Shell & bars, its icons under Iconography and its palette under Themes, as before; the pre-commit and treefmt excludes and `REUSE.toml` name the vendored themes at their new paths.
- §2 pairs each `modules/hosts/<host>.nix` with an `inventory/<host>/`, §6 reads backticked paths under `inventory/`, which replaced `hosts/` in its list of top-level folders, and the pre-commit, treefmt and `.editorconfig` excludes and `REUSE.toml` name `inventory/`.
- §6 reads the `see:` lines of `system/maintenance.sh` and `waybar-updates.sh`, §13 runs `bin/serve-clone.sh --help`, and §22 places `bin/serve-clone.sh` under Install.

## History

- 2026-10-20: accepted; the tests and the Mac's launchd job renamed.
- 2026-10-20: the boot look's setup scripts renamed and the pacman hooks gathered in `system/pacman-hooks/` ([D210](log.md#d210)).
- 2026-10-20: the DSC 3 render and its test renamed ([D211](log.md#d211)).
- 2026-10-20: the package recipes moved to `pkgbuilds/`, the repo key to `keys/dram-repo.asc`, and the empty AUR list was removed ([D212](log.md#d212)).
- 2026-10-20: the host records moved to `inventory/` ([D213](log.md#d213)).
- 2026-10-20: the page for `dram` on Windows merged into `docs/platforms/windows/dram-ps1.md`.
- 2026-10-20: the boot screens' palette, themes and generator gathered in `system/boot-screens/`, and the Plymouth theme's page moved into its folder ([D214](log.md#d214)).
- 2026-10-20: the Windows look's and the System hooks' pages named for their branches, and `bin/serve-repo.sh` renamed `bin/serve-clone.sh`.
- 2026-11-28: `dram doctor`'s fallbacks to `pkgs/manifest.txt` and `pkgs/dram.asc` and the `pkgs/*/` lines of `.gitignore` removed: every host passes through the checkpoint v2026.10.31, whose `dram` reads both layouts, before it reaches a build without them. Makepkg leftovers in a `pkgs/` folder on the builder now show as untracked files; delete the folder.
