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
There is no `.install` and no hook.
At run time: `hl.plugin.load("/usr/lib/hyprland/libhyprtasking.so")`.

## Changed from upstream

Against the hyprpm build it replaced: Arch's CFLAGS and `buildtype=plain` instead of hyprpm's `--buildtype=debug`, LTO off, installed under `/usr/lib/hyprland/`, versioned by the Hyprland ABI.
