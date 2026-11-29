# wowup-bin review

[Toolchain](../../docs/toolchain/README.md) › [Packaging](../../docs/toolchain/packaging/README.md) › [The `[dram]` repo](../README.md) › wowup-bin

WowUp 2.25.5, the World of Warcraft add-on manager's official Linux AppImage: the same app cabin-win runs ([D150](../../decisions/log.md#d150)), on Arch since [D217](../../decisions/log.md#d217).

| | |
|---|---|
| Needs | Arch with makepkg; `fuse2` at run time; a World of Warcraft folder to manage (cabin: the Battle.net prefix Lutris made, D216); tested 2026-11 |
| Copy alone | yes: `makepkg -si` in this directory |
| License | GPL-3.0 (the repository's `LICENSE`, with no "or later" notice); the recipe is mine, MIT |

## What it is

Release `v2.25.5` (tag commit `ad9002d`, 2026-11-10) from `WowUp/WowUp`.
It is pinned by the sha256 GitHub publishes for the release asset (`69ad2264…f9d7`), which my own download on cabin matched.
The AppImage is installed as it is, to `/opt/wowup/wowup.AppImage`, and `/usr/bin/wowup` runs it.
Its runtime is the classic type-2 one, dynamically linked, with a squashfs image at offset 188392, so it mounts itself through FUSE 2 (`fuse2`) at start.
The icon and the license come from the WowUp repository at the tag's commit, and the desktop entry is mine.

It is the plain WowUp build, not WowUp-CF.
The release workflow `electron-all-build.yml` builds it with `electron-builder -c electron-build/electron-builder.json` after `prepare-package.js wago` (product `WowUp`, app id `io.wowup.jliddev`) and publishes it to `WowUp/WowUp`.
The CF build, which carries Overwolf's ad kit for CurseForge's catalogue, comes from `electron-ow-all-build.yml` through `@overwolf/ow-electron-builder` and is published to the separate `WowUp/WowUp.CF` repository; D150 keeps it out.

## Runs at build and install time

Nothing from upstream: `package()` copies files only, with no `prepare()` and no `.install`.

## Runs later, from upstream

Since 2.25 WowUp is a shell that loads an app bundle, the add-on manager's interface and logic.
The AppImage carries one, and the shell's updater (`wowup-shell/src/bundle-updater.ts`) checks every four hours for a newer one on the GitHub Pages of `WowUp/wowup-bundles`, which WowUp's CI publishes from this repository.
A bundle's manifest must carry an ed25519 signature from a key built into the shell (`bundle-keys.ts`), and its files must match the manifest's hashes, or it is refused.
A staged bundle loads at the next launch, and a newer one is required after six hours, or at once when the running one is revoked.
There is no setting to turn it off.
So this package pins the shell and the first bundle; the interface that runs is the newest signed bundle on WowUp's stable channel, as on cabin-win.
The shell's own updates come through `[dram]`: its AppImage updater cannot replace a root-owned file in `/opt`.

## Changed from the AUR

The recipe follows `WowUp/WowUp` itself (`UPSTREAM`); the AUR's `wowup-bin`, at 2.23.1 on 2026-11-28 and three releases behind, installs the AppImage the same way.
This copy pins the icon and the license to the tag's commit instead of `master`, installs the icon into the hicolor theme instead of `/usr/share/pixmaps`, and declares `fuse2`, which the AppImage's runtime loads.

## Origin and community

WowUp LLC (Missouri, US), lead jliddev; GPL-3.0; ruled a pass for cabin-win on 2026-10-19 ([D150](../../decisions/log.md#d150)).
Releases come every few weeks (2.24.1 on 2026-10-21, 2.25.4 on 2026-11-03, 2.25.5 on 2026-11-10), and the tracker answers.
It is not in Arch's repositories or verified on Flathub, hence `[dram]`.
