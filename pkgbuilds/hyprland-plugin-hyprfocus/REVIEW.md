# hyprland-plugin-hyprfocus review

[Toolchain](../../docs/toolchain/README.md) › [Packaging](../../docs/toolchain/packaging/README.md) › [The `[dram]` repo](../README.md) › hyprland-plugin-hyprfocus

hyprwm's official `hyprfocus` plugin, which flashes the window that takes focus.

| | |
|---|---|
| Needs | Arch with makepkg and git; the exact Hyprland version it was built against (0.57.2); tested 2026-11 |
| Copy alone | yes: `makepkg -si` here, against the Hyprland you run |
| License | BSD-3-Clause; the recipe: its AUR repository's terms, unstated |

## What it is

It comes from the hyprland-plugins repository at commit `d2427d4` (2026-10-20), the commit the AUR split package `hyprland-plugins` 0.57.2-1.1 pins.
Since the previous pin, `7644cec`, hyprfocus changed in `main.cpp` only (+58 −41: a "chase hyprland" commit, deferred focus animations and the `group_focus_animation` option); nothing new runs a process, opens a socket or loads a library.
One `main.cpp`, compiled with `g++` against the installed `hyprland` headers through pkg-config.
It replaces the hyprpm build of the same plugin: a signed package instead of a root-owned clone built as my user.

## Runs at build and install time

`make -C hyprfocus all`, one `g++` line, read in `hyprfocus/Makefile` at that commit.
`package()` also writes the build stamp, `/usr/share/dram/hyprland-plugins/hyprland-plugin-hyprfocus.built-for`: one line, the Hyprland version from `pkg-config --modversion hyprland`, which must equal the pkgver `pacman -Q hyprland` shows, or the build stops.
There is no `.install` and no hook.
At run time `hyprland.lua` loads it into the compositor with `hl.plugin.load("/usr/lib/hyprland/libhyprfocus.so")`, which is the trust decision, and only when the stamp equals `hl.version()`; the source is 200 lines.

## Why `depends` names no version

A plugin runs only on the Hyprland build it was compiled against.
An exact `depends=('hyprland=0.57.2')` made pacman refuse every `pacman -Syu` from the day Arch moved Hyprland on until the plugins were rebuilt.
Without the pin Hyprland upgrades alone, and the mismatch is caught twice before anything runs:

- `hyprland.lua` reads the build stamp and skips the plugin, with one note on screen, unless it names the running Hyprland.
- hyprfocus's own `PLUGIN_INIT` compares `__hyprland_api_get_hash()` with `__hyprland_api_get_client_hash()`, Hyprland's commit plus the minor versions of aquamarine, hyprutils, hyprgraphics, hyprcursor and hyprlang, and throws on a difference; Hyprland catches the exception and unloads it.

## Changed from the AUR

At AUR commit `728c705`:

- one package instead of the four-way split: borders-plus-plus, csgo-vulkan-fix and hyprbars are not built
- `depends=('hyprland')`, unversioned, instead of `>=0.57.0 <0.58.0`, and the build stamp
- installed to `/usr/lib/hyprland/` instead of `/usr/lib/`, so both plugins live in one directory
- `cmake` dropped from `makedepends`, because the Makefile does not use it

`pkgver` is the AUR's; `pkgrel` 1.2 is the AUR's 1.1 and one rebuild of mine, for the unpinned `depends` and the stamp.
