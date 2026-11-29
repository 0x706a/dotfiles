# Toolchain

[Docs](../README.md) › Toolchain

Toolchain is the software a machine runs on top of its base system: the developer's kit, the packages I build and sign myself, and the profiles a host takes for a job.
An Arch host gets it through the roles in its host file (`modules/hosts/<host>.nix`), and `install/lib/roles.sh` turns each role into the package lists below.

| Topic | Covers |
|---|---|
| [Development](development/README.md) | the dev role: languages, VSCodium, rootless Podman, the homelab kit, local models |
| [Packaging](packaging/README.md) | the signed `[dram]` repo, `pkgbuilds/`, the AUR policy, Flatpak |
| [Profiles](#profiles) | office, college, re-lab, creator, gaming, emulation, chat |

## The standard app set

One app per job, each configured in one place.
The desktop role (`packages/roles/desktop.txt`) installs most of them on every Arch host with a screen.
The first run of each is a step in [handbook chapter 2](../records/handbook/02-first-login.md).

| Job | App | From | Configured in |
|---|---|---|---|
| Browser | LibreWolf | `extra` | `dotfiles/.librewolf/librewolf.overrides.cfg`, applied at each start; the chrome comes from [Design](../design/README.md) |
| Passwords | Proton Pass, desktop and CLI | `[dram]` | `dotfiles/.local/share/applications/proton-pass.desktop` |
| Mail | Thunderbird with Proton Mail Bridge | `extra` | the Bridge user service in `modules/desktop.nix`; the profile itself is machine state |
| Files | Thunar, file-roller, gvfs, tumbler | `extra` | `xdg.mimeApps` in `modules/desktop.nix` |
| Music | Spotify through `spotify-launcher` | `extra` | `dotfiles/.config/spotify-launcher.conf` |
| Chat | Vesktop (Discord) | Flathub | `dotfiles/.local/share/flatpak/overrides/dev.vencord.Vesktop` |
| File transfer | LocalSend | Flathub | `dotfiles/.local/share/flatpak/overrides/org.localsend.localsend_app` |
| Editor | VSCodium | `[dram]` | `dotfiles/.config/VSCodium/User/settings.json.default`, `dotfiles/.config/codium-flags.conf` |
| Keyboard browser | qutebrowser | `extra` | `dotfiles/.config/qutebrowser/config.py` |
| Headless renders | Chromium | `extra` | `dotfiles/.config/chromium-flags.conf` |
| Settings | pavucontrol, blueman, `dram theme` | `extra`, and this repo | GTK belongs to `dram-theme`; Qt follows GTK through `QT_QPA_PLATFORMTHEME=gtk3` |
| Network | NetworkManager, `nmtui`, `nm-connection-editor` | `extra` | `system/networkmanager/dram.conf` ([Security](../security/README.md#network)) |
| Security keys | two YubiKeys | `extra` | `keys/`, `system/yubikey-setup.sh` ([Security](../security/README.md#identity)) |
| Fonts | Fraunces, Literata, Monaspace, EB Garamond | `extra` and nixpkgs | `modules/desktop.nix` ([Typography](../design/typography/README.md)) |

Each role adds its own tools on top: the [Development](development/README.md) page and each [profile](#profiles) list them.

A few facts the table has no room for:

- Electron apps keep their secrets in gnome-keyring: VSCodium and Proton Pass start with `--password-store=gnome-libsecret`, set in their flags file and desktop entry.
- ly unlocks the login keyring through PAM. Phase 3 of `install/bootstrap.sh` masks the `gnome-keyring-daemon` user units, so PAM owns the daemon, and `dram doctor` checks both.
- Bridge serves Thunderbird on `127.0.0.1:1143` for IMAP and `127.0.0.1:1025` for SMTP. Gmail and Outlook sign in through OAuth2.
- Chromium stays for the headless quote-wallpaper render and as a fallback browser.
- `spotify-launcher` downloads Spotify's own `.deb` and checks the apt Release signature itself.
- I removed `qt6ct` on 2026-10-10 (an Origin fail), `nwg-look` because it rewrote the GTK settings `dram-theme` owns, and `nwg-displays` because `hyprland.lua` never loads the `monitors.conf` it writes.

## Default applications

`xdg.mimeApps` in `modules/desktop.nix` declares the defaults, and Home Manager writes `~/.config/mimeapps.list` from it.

| Type | Opens with |
|---|---|
| `x-scheme-handler/http`, `https`, `text/html` | `librewolf.desktop` |
| `inode/directory` | `thunar.desktop` |
| `x-scheme-handler/mailto` | `thunderbird.desktop` |
| `x-scheme-handler/discord` | `dev.vencord.Vesktop.desktop` |
| `text/plain` | `codium.desktop` |
| `image/png`, `jpeg`, `webp`, `gif` | `imv.desktop` |
| `application/pdf` | `org.pwmt.zathura.desktop` |

A default set by hand with `xdg-mime default` lands in a file Home Manager owns.
The next `dram switch` moves it aside as `mimeapps.list.bak-<stamp>`, and `dram doctor` counts those leftovers.
Change the default in `modules/desktop.nix` and switch.
`BROWSER=librewolf` in `home.sessionVariables` covers the programs that ignore XDG.

## Profiles

A profile is what a machine is for beyond the desktop: work, study, making videos, play.
Each one is one or more roles, so a host file's `roles` line says which profiles a machine has, and `dram apply` installs them ([decision 0009](../../decisions/0009-roles-and-host-shape.md)).

| Profile | For | Roles | Hosts | Page |
|---|---|---|---|---|
| Office | work | `office` | cabin, lantern | [Office](profiles/office.md) |
| College | study | `college` | cabin, lantern | [College](profiles/college.md) |
| Reverse-engineering lab | work | `re-lab`, with `dump-kit` for discs | cabin, lantern | [Re-lab](profiles/re-lab.md) |
| Creator | making videos | `creator`, `recording` | cabin, campfire | [Creator](profiles/creator.md) |
| Gaming | play | `gaming` | cabin, lantern | [Gaming](profiles/gaming.md) |
| Emulation | play | `emulation`, `dump-kit` | cabin; `dump-kit` on lantern too | [Emulation](profiles/emulation.md) |
| Chat | play | `chat` | cabin, lantern | [below](#chat) |

The [Development](development/README.md) roles (`dev`, `sysadmin`, `docker`, `ml`) and the `desktop` role sit under every profile, and `packages/roles/README.md` lists every role with its lists in each source.
A role is a set of package lists with the same name, one per source: `packages/roles/<role>.txt` for pacman, `packages/flatpak/<role>.txt`, and `packages/uv/` for the re-lab tools.
Some roles also have a setup script under `system/` that `dram apply` runs as a hook (`system/apply-hooks.tsv` names the role of each), and a Home Manager module under `modules/`.
A role exists for Nix when its pacman list exists: `modules/options.nix` builds the list of valid roles from `packages/roles/*.txt`, and `bin/check.sh` §11 fails on a host that names a role without a list.

Giving a host a profile: add its roles to the host file's `roles` line, push, and `dram apply` on the host ([handbook chapter 7](../records/handbook/07-packages.md)).
The first run of each role: [handbook chapter 2](../records/handbook/02-first-login.md).

### Chat

Voice and IRC on each declarative build, the apps only, with no servers yet ([D45](../../decisions/log.md#d45)).

| App | What | Where |
|---|---|---|
| Mumble 1.5 | voice, BSD-3-Clause | Arch from extra (`packages/roles/chat.txt`) |
| Halloy | IRC with a window | Arch from extra |
| WeeChat | IRC in a terminal | none: Arch's chat role left it out on 2026-11-28 |
| TeamSpeak 3 | voice, under a waiver until 2027-10-12 ([D46](../../decisions/log.md#d46)) | none: it was Windows', which left on 2026-11-28 |
| Vesktop | Discord | Arch from Flathub ([Flatpak](packaging/flatpak.md)) |

HexChat, irssi and Quassel fail the Community rule, and Srain fails Origin.
Mumble's settings hold the client certificate, so they stay out of the repo.
Arch's chat role, on cabin and lantern since 2026-11-28, is Mumble and Halloy; TeamSpeak 3 and WeeChat are not in it.
Mumble reads themes from `~/.local/share/Mumble/Mumble/Themes/`, but it keeps its own look until it follows the theme switcher.

## Rules

- A program with a window or a GL context comes from pacman: an Arch repo, or `[dram]` for what the AUR carries. A pure command-line tool may come from nixpkgs, pinned by `flake.lock` ([decision 0003](../../decisions/0003-gui-apps-from-pacman-over-nixpkgs.md)).
- No host runs an AUR helper. An AUR package is vendored into `pkgbuilds/`, built on cabin and signed ([decision 0005](../../decisions/0005-own-package-repo.md)), and `bin/check.sh` §12 checks every recipe.
- Each installed name has a verdict in `packages/register.tsv` ([decision 0013](../../decisions/0013-software-rules-and-waivers.md)). `bin/check.sh` §15 fails on a name without one.
- A name lives in one packages list. `bin/check.sh` §3 fails on a duplicate.
- Flatpak carries only vendor binaries I cannot build and emulators whose Flathub publisher is the upstream project ([decision 0016](../../decisions/0016-emulation-set-and-flatpak.md)).

## Decisions

| Record | Decision |
|---|---|
| [0003](../../decisions/0003-gui-apps-from-pacman-over-nixpkgs.md) | GUI and GL programs from pacman, not nixpkgs |
| [0005](../../decisions/0005-own-package-repo.md) | a signed package repo of my own for everything that came from the AUR |
| [0012](../../decisions/0012-gaming-mode.md) | two gaming modes at the login screen |
| [0015](../../decisions/0015-containers-podman.md) | rootless Podman by default, Docker by opt-in |
| [0016](../../decisions/0016-emulation-set-and-flatpak.md) | an emulator set like EmuDeck's, from Flathub where Arch has none |

The [decision log](../../decisions/log.md) holds the smaller rulings, and each topic page links the rows it relies on.
