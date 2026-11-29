# hyprland-plugin-hyprtasking review

[Toolchain](../../docs/toolchain/README.md) › [Packaging](../../docs/toolchain/packaging/README.md) › [The `[dram]` repo](../README.md) › hyprland-plugin-hyprtasking

raybbian's workspace overview for Hyprland, on `SUPER+grave` in `hyprland.lua`.

| | |
|---|---|
| Needs | Arch with makepkg, meson and git; the exact Hyprland version it was built against (0.57.2); tested 2026-11 |
| Copy alone | yes: `makepkg -si` here, against the Hyprland you run |
| License | BSD-3-Clause; the recipe is mine, MIT |

## What it is

There is no AUR package, so the PKGBUILD is mine.
It is pinned to commit `04d2365` (2026-11-10, the merge of PR #140, "Hyprland 0.57").
Upstream's `hyprpm.toml` has a `commit_pins` row for Hyprland v0.57.0 (`1e812c9`, the PR's "Support Hyprland 0.57" commit) and none yet for v0.57.2, so the build on cabin is the ABI proof; if it fails to load, set `_commit` back to `1e812c9`.
About 4,000 lines of C++ in `src/`, loaded into the compositor: read once, and the diff from `4d3c395` read again for 0.57 (12 commits; nothing new runs a process, opens a socket or loads a library).

## Runs at build and install time

`arch-meson` and `meson compile`; `meson.build` runs `find` to glob the sources, which I read.
Since 0.57 it also reads the versions of aquamarine, hyprutils, hyprcursor, hyprgraphics and hyprlang through pkg-config into a generated `hyprland-version-compat.hpp` (`configure_file`, no command), so the plugin's ABI hash matches the libraries it builds against.
`package()` also writes the build stamp, `/usr/share/dram/hyprland-plugins/hyprland-plugin-hyprtasking.built-for`: one line, the Hyprland version from `pkg-config --modversion hyprland`, which must equal the pkgver `pacman -Q hyprland` shows, or the build stops.
There is no `.install` and no hook.
At run time: `hl.plugin.load("/usr/lib/hyprland/libhyprtasking.so")`, only when the stamp equals `hl.version()`.

## Why `depends` names no version

A plugin runs only on the Hyprland build it was compiled against.
An exact `depends=('hyprland=0.57.2')` made pacman refuse every `pacman -Syu` from the day Arch moved Hyprland on until the plugins were rebuilt.
Without the pin Hyprland upgrades alone, and the mismatch is caught twice before anything runs:

- `hyprland.lua` reads the build stamp and skips the plugin, with one note on screen, unless it names the running Hyprland.
- hyprtasking's own `PLUGIN_INIT` compares `__hyprland_api_get_hash()` with `__hyprland_api_get_client_hash()` and, on a difference, posts "Mismatched headers! Can't proceed." and throws; Hyprland catches the exception and unloads it.

## Changed from upstream

Against the hyprpm build it replaced: Arch's CFLAGS and `buildtype=plain` instead of hyprpm's `--buildtype=debug`, LTO off, installed under `/usr/lib/hyprland/`, versioned by the Hyprland release its commit was chosen for, with the build stamp.
