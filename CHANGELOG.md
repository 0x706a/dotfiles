# Changelog

Release notes, newest first: one section per release tag, written by `bin/release.sh`
from the commits since the previous tag. On a host `dram changelog` prints the latest
section, `dram changelog vX` one release, `dram changelog --since vX` everything newer.
A commit's `Changelog:` trailer picks its group, and `bin/release.sh --help` says how.

## v2026.11.7 (2026-11-29)

Six warm paper themes join the set: kraft, parchment, ember, sepia, walnut and terracotta; gruvbox, Catppuccin, kanagawa and mountains take warm accents, five drinks fit their colors, selected text reads everywhere, and Halloy and qutebrowser follow the theme.

### Added
- bin: check-themes.py measures each theme's contrast, and new-theme.py adds a theme in one command
- themes: Halloy, the chat role's IRC client, follows the theme
- themes: terracotta, a light clay theme with a rust-orange accent, named Aperol Spritz
- themes: walnut, a dark theme of reddish walnut wood with a honey accent, named Irish Coffee
- themes: sepia, low-glare e-ink sepia paper for long reading
- themes: ember, a near-black hearth with an amber accent
- themes: parchment, light aged parchment with a burnt-orange accent
- themes: kraft, dark brown kraft paper with an orange stamp

### Changed
- themes: dram theme finds a drink without its accents; the editor extension is 2026.11.29
- themes: five drinks renamed to match their theme's color and mood
- themes: mountains takes its clay as its accent
- themes: kanagawa moves to Kanagawa Dragon, with dragonRed as its accent
- themes: the two Catppuccin themes take Catppuccin's Peach as their accent
- themes: gruvbox-dark takes gruvbox's orange as its one accent

### Fixed
- themes: selected text reads in every theme
- dram: washi or washi-day picked by hand holds until the sun next rises or sets
- themes: qutebrowser and Hyprland's workspace overview take the theme's colors

## v2026.11.6 (2026-11-29)

The docs are written to be understood: a glossary, a how-it-works page, runbooks that say when, what, how to tell it worked and how to undo, and a symptom index; dram's help text is truthful and rollback --list marks old records.

### Fixed
- dram: rollback --list marks the running build in a record from before the epoch suffix
- dram: backup on a host without borgmatic points to its btrbk backups
- bin, system: help that counted two hosts says every host; dram-snapshot names system/pacman-hooks/
- dram: --help says what backup, doctor --boot, update --full and pacnew do

## v2026.11.5 (2026-11-29)

A game kept windowed floats at 1920x1080, centred, instead of being tiled.

### Changed
- hyprland: a game kept windowed floats at 1920x1080, centred

## v2026.11.4 (2026-11-29)

A host can keep a Steam game windowed: games-fullscreen leaves out the app ids in ~/.config/dram/windowed-games.lua.

### Added
- hyprland: a host can keep a Steam game windowed; games-fullscreen leaves it out

### Fixed
- tests: the container test adds a [multilib] stanza when the image's pacman.conf has none

## v2026.11.3 (2026-11-29)

Windows leaves cabin, whose SATA SSDs now hold nightly btrbk backups and bulk storage; dram update upgrades before it moves the checkout and says when an upgrade is blocked; a daily canary watches Arch; the Hyprland plugins no longer hold back upgrades; the Mac's terminal and Homebrew are declared; the docs drop their org chart.

### Removed
- packages: the register's Windows rows leave; manual: rows are what no list declares
- wsl: the clones and the WSL host form leave with Windows
- windows: the engine leaves master; the tag windows-final keeps it
- system, dram: Windows leaves cabin's boot chain; dram boot-to goes
- dram: the rice state move and the pkgs/ fallbacks go

### Added
- tests: expect comes with the sysadmin role; D243 and D244 record the rehearsal
- tests: an upgrade is rehearsed on cabin, on a replica of a host's record, before the host meets it
- tests: the VM tests run under KVM with the host's CPU where /dev/kvm opens, and under TCG as before elsewhere
- mac: pj@lodge builds the hosts' terminal for aarch64-darwin, and bin/mac-switch.sh applies it once Nix is on the Mac
- mac: lodge's Homebrew formulae and casks are declared in packages/brew/Brewfile, each with a register row
- system: cabin's SATA SSDs mount by label; btrbk backs up to the 870 EVO every night, and the bench goes
- dram: update --check resolves the upgrade and says what blocks it
- dram: an update that stops leaves a record the doctor, the bar and the welcome toast show
- ci: the canary asks for a plugin rebuild once Arch's Hyprland moves on
- ci: a daily canary tries today's Arch against the recipes and every host's packages
- bin: check-pkgdeps.py fails a [dram] pin that Arch's repos have moved past
- gaming: Helldivers 2 on cabin's Arch through Steam, its anti-cheat Easy Anti-Cheat
- gaming: Hytale on cabin's Arch from Hypixel's Flatpak bundle, pinned by sha256
- chat: Mumble and Halloy on cabin's Arch
- bin: check-register.py warns 30 days before a waiver falls due
- bin: release.sh tags nothing the flake does not evaluate

### Changed
- bin, docs: the org chart goes; the docs folders are plain topics
- bin: release.sh lists the commits without a Changelog: trailer
- bin: docs/catalogue.md and gen-catalogue.py go; each README's fact box is the record
- bin: docs/commands.md and gen-commands-doc.py go; each script's --help is its reference
- bin: check-docs.py resolves a path kept at a tag on the history pages only
- dram: dram-theme switches the terminal's half on the Mac with bash 3.2 and BSD sed
- gaming: the waived launchers stay on cabin; lantern gets the chat role
- dram: the doctor checks the Hyprland plugins against the hyprland they were built for and the one Arch offers
- bin: release.sh's help gives the way to release a security fix past a documentation guard
- pkgbuilds: BUILDLOG for the second 0.57.2 builds of both Hyprland plugins
- docs: Vesktop that closes at start needs vesktop --repair

### Fixed
- dram: the bash completion leaves out update --aur-only, which no longer exists
- dram: apply stops when the [dram] set or a table cannot be read; --prune refuses an empty [dram] set
- dram: update runs pacman before it moves the checkout
- hyprland: hyprfocus takes its settings once it loads
- pkgbuilds, hyprland: the plugins leave hyprland unpinned and load only when built for the running one

### Security
- flake: nixpkgs and Home Manager of 2026-11-27
- bin: a push and the installer's clone carry the branch and only the tags merged into it

## v2026.11.2 (2026-11-28)

Battle.net on cabin's Arch runs through umu-launcher instead of Lutris, which needs 7zip; dram apply --help and the leftover-package check say what they do.

### Changed
- gaming: Battle.net through umu-launcher, not Lutris
- pkgbuilds: BUILDLOG for wowup-bin 2.25.5
- dram apply --help says what --yes does with ask hooks; maintenance names held leftovers

## v2026.11.1 (2026-11-28)

World of Warcraft and Hearthstone run on cabin's Arch through Lutris, with WowUp for their add-ons; the Hyprland plugins follow hyprland 0.57.2, and dram update no longer skips a checkpoint after a failed run.

### Changed
- gaming: World of Warcraft and Hearthstone on cabin's Arch
- pkgbuilds: BUILDLOG for the two Hyprland plugins built against 0.57.2
- dram: a checkpoint counts from the switched build, not the checkout
- pkgbuilds: both Hyprland plugins for hyprland 0.57.2

## v2026.10.32 (2026-10-20)

The [dram] recipes move to pkgbuilds/ and the host records to inventory/, the boot screens become one folder, and each PC shows its own name in the corner of the boot menu, the boot splash, the Windows wallpaper, lock screen and sign-in screen, and the Windows bar.

### Added
- boot-screens: the PC's name in the corner

### Changed
- zebar: the masthead shows the PC's name without -win
- system: the boot screens as one folder, system/boot-screens/
- inventory: the host records leave hosts/
- pkgbuilds: the [dram] recipes leave pkgs/; the repo key joins keys/

### Fixed
- boot-screens: --name refuses a flag; four other latent faults go

## v2026.10.31 (2026-10-20)

Clearer names and a README in each folder: check.sh guards the paths a rename can miss, the theme generators check their outputs, dead files go, and the tests and setup scripts are named for what they do. Checkpoint: every host passes through this build (`dram update` twice).

### Changed
- windows: the DSC 3 render is render-dsc3.nix, its test windows-dsc3.sh
- system: setup scripts named <topic>-setup.sh; pacman hooks in pacman-hooks/

### Fixed
- repo: dead files and stale text go; dram doctor reads pkgbuilds/ or pkgs/

## v2026.10.30 (2026-10-20)

windows: keys-only sshd and the security, privacy and debloat baselines; the shell's CLI tools, Start's pins and FancyZones; new apps; the WSL role; dram tidy, upgrade, forget and rollback

### Removed
- windows: phase 50 goes; nothing used it
- install: debloat drops Edge Game Assist, the widgets runtime, leftovers
- windows: windows-features-trim removes the optional parts no role uses

### Added
- bin: forget-host.sh --windows forgets a Windows PC
- windows: dram forget, rollback -Apply and the sign-in apply
- windows: registry values carry an undo; units gain a Clear
- docs: Operate from the Mac; the install leaves no hand step at the PC
- tests: windows-vm.sh --converge pushes into the VM, reads its doctor
- windows, packages: thermos rendered, a laptop's power, sshd by hand
- install: the first sign-in opens OpenSSH to the Mac, keys only
- tests: every Windows script parsed on the Mac by PowerShell 7 under Colima
- windows: Start's pins from the roles; a FancyZones layout for tiling
- tests: windows-v3.sh proves the DSC v3 render; DSC's schemas pinned
- bin: winget-diff.rb compares a build with its DSC v3 render
- windows: a DSC v3 emitter behind windows.schema; cabin-win stays 0.2
- tests: windows-units.sh reads the PowerShell's rules off its text
- bin: push-windows gains --phase, --doctor and the clones' bundle; win.sh runs one command
- windows: dram upgrade moves the declared packages, pins held
- windows: dram tidy removes stray files and trims the logs
- windows: dram records a -Phase apply as partial and Windows' build
- windows: a wsl role declares the clone's Windows side
- windows: the desktop quiet and no desktop icons; cabin-win rendered
- packages: the CLI staples on Windows; yazi, btop4win, gsudo refused
- windows: the shell's profile staged, PSFzf pinned, the inbox sudo on
- packages: nine Windows never-add rows
- base: restic, Windows' backup tool
- re-lab: ImHex, Zadig and PulseView listed for thermos
- sysadmin: WinSCP and CrystalDiskInfo on Windows
- creator: MediaInfo on Windows
- dev: Windows Sandbox on; Bruno listed, held on cabin-win
- gaming: Playnite as a trial; WowUp's winget id explained
- college: Zotero on Windows
- desktop: Monitorian takes brightnessctl's place on Windows

### Changed
- windows: WARDOGS leaves, Helldivers 2 is waived, Start's pins hold
- windows: a forget keeps sshd keys-only and cabin's dual-boot values
- windows: game-bar-no-dvr turns Game Bar's background recording off
- windows: winget-settings turns winget's telemetry off
- windows: edge-policies drops new-tab ads, AI extras and experiments
- windows: Microsoft's telemetry tasks and the Maps broker are off
- windows: privacy-user turns off Settings' nags and suggestion toasts
- windows: the base role declares the missing Pro privacy policies
- windows: Teredo stays for Xbox network play; shadow stacks stay in audit
- windows: dram harvest counts the runtimes once and prints lines to paste
- install: wsl.ps1 installs the pinned Arch image, spares a running WSL, locks root
- docs: the terminal, the prompt and the keybinds on Windows
- windows: look.ps1 merges the terminal's keys and expands the modules
- bin: Windows Terminal takes kitty's keys and the shell its environment
- windows: defender-hardening sums its exclusion lists as arrays
- windows: defender-hardening keeps its lists as arrays under the strict test
- windows: defender-hardening reads an empty exclusion list as empty (PowerShell 5.1 hands back one null)
- windows: defender-hardening tests the cloud block level by its own code (2 is High)
- windows: Defender hardened, the firewall LAN-only for sshd, the kernel guards declared; Vortex leaves
- gaming: Marvel Rivals leaves cabin-win; the waiver D138 lapses
- gaming: WowUp manages the World of Warcraft add-ons; CurseForge and Overwolf leave cabin-win
- gaming: cabin-win drops League and Blitz; the Vanguard waiver lapses
- ci, dram: the runner gets bsdtar; build_id takes no argument

### Fixed
- windows: dram upgrade holds the launchers that update themselves
- windows: debloat and telemetry-tasks leave what Windows will not let go
- windows: the doctor names only drifted units; admin shares go at once
- windows: units read ACLs and the account name the hosted way
- windows: CiTool runs bounded; sshd's start type is the host's
- tests, docs: the debloat page's tables are checked against its lists
- windows: the review's fixes before the first apply of the day's work
- windows: the feature units ask dism.exe, not the DISM cmdlets
- install: wsl.ps1 parses under Windows PowerShell 5.1 again
- windows: case-display-lhm starts the panel's task again after a Set
- windows: dry runs leave the phase scripts' logs alone; a failed step exits 1
- windows: dram reads winget 1.29's wording for a unit's state
- install: the clone compares its configs comments aside, locks root, trims its disk

### Security
- windows, docs: BitLocker's policy declared; the hardening documented
- windows: Controlled Folder Access guards disk sectors; VCam driver out
- windows: the network surfaces off; services-off and smb-server-off
- windows: AutoRun off, SmartScreen pinned, shadow stacks audited, winget shut
- windows: the credential, UAC and logging baseline, audit-policy
- windows: the firewall shuts the discovery groups, declares defaults
- windows: sshd takes keys only, Smart App Control off
- windows: dram refuses a release path into a directory the scripts keep state in

## v2026.10.29 (2026-10-13)

The first public release: the configuration of my Arch Linux hosts, my Windows PCs and their WSL clones, under the MIT license, with its pages arranged by an org chart.

### Added
- install: Arch hosts from a pinned ISO, a repo-driven disk installer and per-role package lists.
- dram: one command updates, applies, themes, checks and rolls back a host; `dram apply` converges the system layer.
- windows: Windows PCs rendered from the same Nix flake and applied by `dram.ps1`.
- wsl: Arch in WSL 2 as a clone of the user layer and the terminal roles.
- themes: Letterpress, 17 themes across Hyprland, Waybar, rofi, kitty, the boot menu and Windows.
- packaging: the `[dram]` pacman repo of reviewed, pinned recipes, built and signed on cabin.
- profiles: office, college, re-lab, creator, gaming with a SteamOS-style Gaming Mode, emulation, chat.
- identity: two YubiKeys for SSH, sudo and lantern's disk; secrets in sops with age.
- boot-trust: Secure Boot with my own keys and signed UKIs; lantern unlocks its disk with TPM2 and a PIN.
- network: a default-deny firewall; sshd takes keys only, and only from the LAN.
- software-supply: every installed name has a FOSS, Origin and Community verdict or a dated waiver.
- releases: releases cut on the Mac and pushed to each host, on the main or the stable channel.
- records: 27 decision records and a log of 148 numbered decisions, the handbook and a style guide.
- records: `docs/map.tsv` places each file in the org chart; `docs/catalogue.md` lists what can be copied alone.
- license: MIT for my own work; `REUSE.toml` names each third-party file with its holder and license.
