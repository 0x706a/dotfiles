# Windows look

[Design](../README.md) › [Themes](README.md) › Windows look

Windows takes the Letterpress look from the palette files Arch uses, wherever an app lets it.
`bin/gen-windows-look.py` writes `install/windows/letterpress/` from washi's files on the Mac.
On the PC, the desktop role's units set what lives in the registry, and `look.ps1` writes what lives in each app's own files.

| | |
|---|---|
| Code | `bin/gen-windows-look.py`, `install/windows/letterpress/` (generated), `install/windows/dram-windows/look.ps1`, `install/windows/dram-windows/shell/profile.ps1`, `install/windows/modules.pin`, `windows/roles/desktop.nix`, `windows/units/letterpress-look.ps1`, `windows/units/explorer-quiet.ps1`, `windows/units/letterpress-wallpaper.ps1`, `windows/units/letterpress-lock-screen.ps1`, `windows/units/conhost-letterpress.ps1`, `install/windows/fancyzones-layout.json` |
| Runs on | cabin-win, with the desktop role |
| Needs | Windows 11 26H2 and Windows PowerShell 5.1, tested 2026-10; the apps in the lists of `packages/winget/`; Python 3 on the Mac for the generator |
| Decided in | the look from Arch's palettes ([decided 2026-10-12](../../../decisions/log.md#d84)); each app that can take it, with no taskbar or Start patcher ([2026-10-12](../../../decisions/log.md#d87)); Windhawk kept out ([2026-10-12](../../../decisions/log.md#d133)); Windows from the flake ([decision 0020](../../../decisions/0020-windows-from-the-flake.md)) |

## How it works

Five parts of the look have pages of their own.
[Iconography](../iconography/README.md#the-pointer) has the pointer, [Zebar masthead](../shell-and-bars/zebar.md) the bar, [Terminal](../shell-and-bars/terminal.md#windows) Windows Terminal, [Prompt](../shell-and-bars/prompt.md#on-windows) the prompt and PSReadLine, and [Typography](../typography/README.md) the fonts and the keyboards.

### The generator

`bin/gen-windows-look.py` renders one theme: the id in `install/windows/letterpress/theme`, washi, the house theme.
It reads that theme's `kitty.conf`, `waybar.css`, `palette.lua` and `meta.sh`.
It also reads each theme's terminal colors, the syntax inks of `bin/gen-vscode-themes.py` and the extension that script writes, three upstream theme files, and Waybar's `config.jsonc` and `modules.jsonc` for the masthead.

| Output | For |
|---|---|
| `wt-schemes.json` | Windows Terminal: the 17 themes as color schemes, named after their ids in title case, such as Washi Day |
| `wt-settings.json` | the Windows Terminal keys `look.ps1` owns: the scheme, Monaspace Xenon with the symbols font at kitty's cell height, bold as a face, the bar cursor, padding 10, 20 000 lines of scrollback, the bell as a window and taskbar alert, prompt marks, a dark window without Mica with the frame in the accent, tabs as words, kitty's keymap and the dropdown menu ([Terminal](../shell-and-bars/terminal.md#windows)) |
| `psreadline.ps1` | PSReadLine and `$PSStyle` in the theme's inks, for PowerShell 5.1 and 7 |
| `shell.ps1` | the shell's theme-bound environment: `BAT_THEME` from `meta.sh`, and the theme's `fzf.opts` as `FZF_DEFAULT_OPTS` and `_ZO_FZF_OPTS`; `shell\profile.ps1` dot-sources it |
| `conhost.json` | the classic console's 16 colors |
| `accent.json` | dark or light, the accent, and Windows' eight-step `AccentPalette`, from light to dark |
| `pj.letterpress-themes-<version>.vsix`, `vscodium-settings.json` | VSCodium: the editor extension, packed, and the keys that pick its theme and fonts |
| `vesktop/`, `obs/`, `notepad++/`, `mumble/`, `halloy/`, `calibre/`, `teamspeak/`, `nomacs/`, `wireshark/`, `powertoys.json`, `cmdpal.json`, `windirstat.json`, `runelite.json` | a theme, or the keys that set one, for each app in the table below |
| `qbittorrent/`, `vortex/`, `mintty/` | apps that no list installs; no step runs for them |
| `zebar/` | the [Zebar masthead](../shell-and-bars/zebar.md) |
| `theme` | the id the directory was made from |
| `README.md` | the directory's page; `windows/lib.nix` stages no Markdown, so it stays in the repo |

The output is deterministic, with no dates, fixed timestamps inside the VSIX and a version bumped by hand, so `--check` can compare it with the committed files.
`bin/check.sh` §19 runs `--check` and fails while they differ.
`--check` puts only the themes git tracks in the Windows Terminal schemes, so a theme a host keeps untracked does not fail it.
Each text file the PC gets is ASCII, or the run fails: Windows PowerShell 5.1 reads a file without a byte-order mark in the ANSI code page.
The directory's README stays in the repo and is UTF-8.
Each ink that the TeamSpeak, nomacs and Wireshark files set on a paper reads at 4.5:1 or better.
The generator first moves a weak ink toward the body ink, or a paper toward the page, and fails the run if a pair still does not read.

Notepad++'s theme is its own `DarkModeDefault.xml` at v8.9.8.1, Mumble's is its `Dark.qss` at v1.5.939, and Wireshark's coloring rules are its own `colorfilters` at v4.6.9.
The generator recolors each by name and stops on a style, a color or a rule it does not map, so an upstream bump gets read before it ships ([upstream](../../../install/windows/upstream/README.md)).

### On the PC

`install/windows/letterpress/` is a Windows render input, so `bin/render-windows.sh` renders cabin-win's build again after it changes.
`bin/push-windows.sh` stages the release in `C:\ProgramData\dram`, with the directory as `letterpress\`.
The desktop role also reads the recorded id, to stage that theme's `browser.css` for LibreWolf and Thunderbird.
`dram apply` on the PC then converges in this order:

1. The desktop role's units run through `winget configure`, in phase 10 for machine values and phase 20 for the user's.
2. `look.ps1` runs after phase 30.
3. `apply-live.ps1` runs on the signed-in desktop, so dark mode, the accent, the pointer, the fonts, the taskbar's auto-hide, the hidden desktop icons and the masthead change without a sign-out.

### The desktop

The units in `windows/roles/desktop.nix` set the shell:

| Unit | Sets |
|---|---|
| `letterpress-look` | dark apps and system, the accent and its eight-step palette from `accent.json`, no transparency, and the accent on title bars and window borders, with the taskbar and Start left plain |
| `letterpress-look` | the taskbar on the left without the Task View and Copilot buttons, and Start without suggestions, recent files or account notices |
| `letterpress-look` | no desktop icons, as Hyprland has none: `HideIcons`, which `apply-live.ps1` makes the desktop reread by posting Explorer's own "Show desktop icons" toggle to the desktop's view while the icon list is still visible (the Desktop folder itself is unchanged) |
| `letterpress-look` | file extensions shown, Explorer opening on This PC, and no mouse acceleration, for games |
| `letterpress-wallpaper` | the boot page with the PC's name in its corner, `system/boot-screens/host-marks/<pc>/background.png`, staged as `wallpaper.png`, as the wallpaper, set to fill |
| `letterpress-lock-screen` | the same page on the lock screen, through the elevated converge; the sign-in screen shows it without the blur |
| `conhost-letterpress` | the classic console's 16 colors and its default pair, from `conhost.json`, for a console outside Windows Terminal |
| `signin-clear`, `startup-sound-off`, `sounds-off` | a sign-in screen without the acrylic blur, no startup sound, and the No Sounds scheme ([decided 2026-10-12](../../../decisions/log.md#d88)) |
| `cursors-machine`, `pointer-adwaita` | Arch's Adwaita pointer ([Iconography](../iconography/README.md#the-pointer)) |
| `taskbar-taskview-policy` and the four `start-no-` policies | no Task View button, and Start without the Recommended section, website suggestions, the Most used list or the list of new apps |
| `start-pins`, `start-pins-json` | Start's pinned grid, from every role's `startPins` ([Start](#start)) |
| `no-widgets`, `lock-widgets-off` | no widgets board, and no widgets on the lock screen |
| `explorer-quiet` | Explorer compact, its pane open to the current folder, without the Gallery, the Home node, sync-provider ads or Quick access's recent and frequent items, and End task on the taskbar's menu for a hung game |
| `explorer-quiet` | the desktop quiet: no Snap bar dropping from the top edge under the masthead and no Snap flyout on the maximize button (FancyZones arranges), Alt+Tab shows windows and never a browser's tabs, clipboard history on (Win+V, as cliphist's Super+Shift+V on Arch), Print opens the Snipping Tool (as Print opens satty), the drag tray off ([D171](../../../decisions/log.md#d171)) |

### Start

Start's pinned grid is declared by policy: Configure Start Pins, which `StartMenu.admx` carries from Windows 11 24H2 with KB5062660, and which the Start CSP lists for Pro.
Each role names its own pins in `windows/roles/<role>.nix`, as `startPins`: a desktop app by its `.lnk` in a Start menu folder, or a Store app by its AUMID ([Renderer](../../platforms/windows/renderer.md#change-something-render-push)).
The render joins them in the host's role order, base first, then the roles line, then the host's own.
The desktop role's two units write the result: `start-pins` sets `ConfigureStartPins` to 1, and `start-pins-json` puts the list in `ConfigureStartPinsJSON` as one line of JSON, an expandable string, as the ADMX writes it.
A role the host doesn't play pins nothing, and Start shows a pin only once its app is installed.

| Role | Pins on cabin-win |
|---|---|
| base | Windows Terminal, File Explorer |
| desktop | LibreWolf, Thunderbird, Spotify, Notepad++ |
| chat | Vesktop, Mumble |
| gaming | Steam, Battle.net, WowUp, Prism Launcher |
| creator | OBS Studio |
| office | LibreOffice's Start Center, Zettlr |
| college | Zotero |
| dev | VSCodium |

Seventeen pins keep the grid readable.
Settings stays off it, since Win+I, Win+X and Quick Settings reach it.
Zotero became college's pin once it was installed and its link could be read on the PC.
The links and AUMIDs are the ones on cabin-win on 2026-10-19 (`Get-StartApps` and the two Start menu folders).

`applyOnce` is false: Start takes the list again at every sign-in, so a pin made by hand lasts only until the next one ([D183](../../../decisions/log.md#d183)).
With `true`, Start would take the list once and keep what is pinned by hand afterwards.
The policy is read at sign-in, so a sign-out after the converge applies it.
To check it, `Get-ItemProperty HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer` lists both values, and Start shows the seventeen pins in this order.
A sign-in on cabin-win (26H2, build 26300) showed the first sixteen on 2026-10-19, with Start responsive.

Not yet seen working on cabin-win.
Reports from 24H2 and 25H2 PCs say the machine policy did nothing on some, and that the user policy, or a file path in the value, left Start unresponsive ([comments on Peter van der Woude's post](https://petervanderwoude.nl/post/customizing-only-the-initial-start-menu-layout), [administrator.de](https://administrator.de/forum/windows11-startmenue-layoutmodification-gpo-677739.html)).
The build sets only the machine policy, with the JSON itself in the value, as the Start CSP takes it.
The Group Policy editor's box holds 1023 characters, fewer than the list's 1529, so the build writes the registry directly.

### Inside the apps

`look.ps1` keeps to these rules:

- A file that is the look's alone, such as a theme or a stylesheet, is rewritten whenever it differs.
- Keys inside a file the app owns, or under its registry key, are merged only while the app is closed, because the app writes its settings back when it exits.
  PowerToys waits for its Settings window instead.
  Otherwise the line reads `[deferred]`, and the next converge tries again.
- An app whose settings do not exist yet is skipped until it has run once.
- The first time it changes a file of an app's, it keeps the original as `<file>.before-dram`, and replaced registry values go to `<app>.before-dram.json` beside the script.
- It writes UTF-8 without a byte-order mark, because Vesktop's `JSON.parse` rejects one, and an INI or XML file keeps the mark it had.

It prints one line per app:

| Line | Means |
|---|---|
| `[ok] <app>` | as declared, nothing written |
| `[themed] <app>: <what>` | written |
| `[would] <app>: <what>` | what `-DryRun` would write |
| `[deferred] <app>: <why>` | the app is running, and its keys wait |
| `[skip] <app>: <why>` | not installed, or not started once yet |
| `[follows] <app>: <how>` | the app follows Windows' dark mode or accent by itself |
| `[cannot] <app>: <why>` | the app has no hook for a theme |
| `[!] <app>: <error>` | the step failed, and the run exits 1 |

The last line counts them: `== look: <n> themed, <n> would change, <n> ok, <n> deferred, <n> skipped, <n> failed`.

| App | Result | How |
|---|---|---|
| Windows Terminal, and in it PowerShell 7 and 5.1, cmd and the WSL clone | themed | the schemes as a fragment in `%ProgramData%\Microsoft\Windows Terminal\Fragments\dram\`, and the keys of `wt-settings.json` in each Windows Terminal's `settings.json`: the top-level keys set, `disabledProfileSources` as a union, `newTabMenu` replaced, `actions` and `keybindings` merged by id and chord (yours stay unless a chord is kitty's), `profiles.list` merged by GUID; the base role makes Windows Terminal the host of each console app |
| PowerShell | themed | a stub profile for 5.1 and 7 that dot-sources `C:\ProgramData\dram\shell\profile.ps1` (staged from `install/windows/dram-windows/shell/profile.ps1`: starship, the terminal's shell integration, PSReadLine's history rules, eza, bat, zoxide, PSFzf; it reads `psreadline.ps1` and `shell.ps1`), then your own `profile.local.ps1` beside the stub |
| PowerShell modules | installed | each `.nupkg` of `install/windows/modules.pin`, staged as `modules\<Name>.<Version>.nupkg`, expanded into `psmodules\<Name>\<Version>\`, which the profile prepends to `PSModulePath`; a version the pin no longer names is removed |
| the classic console | themed | `HKCU\Console`, from `conhost-letterpress` |
| VSCodium | themed | the VSIX, installed when its version is new, and the keys of `vscodium-settings.json`: the theme, Monaspace Xenon with the symbols font, Literata in the workbench |
| LibreWolf, Thunderbird | themed; web pages stay light under `resistFingerprinting` ([librewolf](../../../dotfiles/.librewolf/README.md#dark-and-light-under-resistfingerprinting)) | Arch's `userChrome.css` sheets and washi's `browser.css` in each profile, `librewolf.overrides.cfg`, and Thunderbird's `user.js` seed |
| Vesktop | themed | a Vencord theme, switched on, and Vesktop's transparency off |
| OBS Studio | themed | a variant of its Yami theme, `Letterpress.ovt`, chosen in `user.ini` |
| Notepad++ | themed | its dark theme recolored, and `config.xml`: dark mode in the theme's colors, the theme's font, and its own updater off, since winget updates it |
| Mumble | themed | its Dark theme recolored, chosen in `mumble_settings.json` |
| Halloy | themed | a theme file and the `theme` key of `config.toml` |
| calibre | themed | a named palette in `gui.json` |
| Vortex | left cabin-win on 2026-10-19; no step runs | the `vortex/` theme folder stays generated, and `Set-Vortex` stays in `look.ps1` for a host that keeps the app |
| PowerToys | themed, its modules declared | each utility's color keys: the accent on zone borders, the 2 px Always On Top frame, the crosshairs, a left click's highlight and Screen Ruler's cross, and paper behind the zones and Find My Mouse; in its `enabled` map Text Extractor and Grab And Move on, Keyboard Manager and PowerToys Run off, and Grab And Move left off under Game Mode (its default, declared) |
| FancyZones | its Letterpress layout declared; picked once per monitor in its editor, `` Win+Shift+` `` | `fancyzones-layout.json`: two columns, 12 px apart and 12 px from the edges, kept by its uuid in `custom-layouts.json` while the editor and PowerToys Settings are closed; the user's own layouts stay ([Zebar masthead](../shell-and-bars/zebar.md#limits)) |
| Command Palette | themed from its next start; `[deferred]` while it runs, so quit it from the tray once | its list on the theme's paper, as a custom color |
| TeamSpeak 3 | themed once "Letterpress" is picked in Tools › Options › Design | four Qt style sheets in `%APPDATA%\TS3Client\styles` |
| nomacs | themed | `Letterpress-Dark.css` beside nomacs's own themes in Program Files, through the elevated converge, and `settings.ini` |
| WinDirStat | themed; its dark mode follows Windows | registry colors: the file tree's depth bars in the inks, the treemap's selection frame in the accent |
| Wireshark | themed | `preferences` keys, with the packet panes in Monaspace Xenon and the selected row a paper shade, and its stock coloring rules recolored |
| RuneLite | the overlays only: the client's look is fixed | `runelite.overlayBackgroundColor` in each profile |
| Zebar | themed | the [Zebar masthead](../shell-and-bars/zebar.md) pack |
| VLC | its dark palette, whose highlight is the Windows accent | `qt-dark-palette` in `vlcrc` |
| LocalSend | follows the Windows accent | its color setting, `system` |
| Proton Pass, Proton Mail Bridge, Transmission, Monitorian, Zotero | follow Windows' dark mode | no file to write |
| the work apps: LibreOffice, Zettlr, KiCad, Octave, draw.io, Xournal++, Anki, PDF Arranger, PuTTY, Rufus | not themed on 2026-10-12; an app among them that follows Windows' dark mode does so by itself | nothing yet |
| WireGuard, OpenVPN GUI | cannot: they stay light | no hook for a theme |
| Steam, Spotify, Battle.net, EA app, Epic Games, Ubisoft Connect, Hytale, Jagex Launcher, NVIDIA App | left alone | each has its own dark interface, and skins and patchers stay out |
| Playnite | skipped: theme later | its themes are yaml and xaml packs, a generator output once the trial stays |
| Bruno (thermos; held on cabin-win) | follows Windows' dark mode once its Theme preference is System | no file to write |
| MediaInfo | follows Windows' dark mode in part | a plain Win32 window, no hook |
| WinSCP | cannot: it stays light; `look.ps1` switches its update check and anonymous usage statistics off instead, in `HKCU\Software\Martin Prikryl\WinSCP 2`, while it is closed | `Interface\Updates\Period` 0, `Interface\Updates\BetaVersions` 1 (off), `Interface\CollectUsage` 0; the replaced values go to `winscp.before-dram.json` |
| CrystalDiskInfo | skipped: theme later | its Dark theme is a pick in its Theme menu, kept in `DiskInfo.ini` beside the exe |
| thermos' re-lab apps: ImHex, Zadig, PulseView | skipped: theme later; thermos installs them from its reset | ImHex has a theme json format, a generator output later; Zadig and PulseView (Qt) have no hook |

Three outputs serve apps that no list installs, and `look.ps1` keeps a step for each without running it.
qBittorrent gave way to Transmission ([Transmission in its place](../../../decisions/log.md#d104)).
Vortex left cabin-win on 2026-10-19 with the other game helpers.
mintty comes only with Git for Windows, which no list installs ([no Git for Windows](../../../decisions/log.md#d108)).

## Use it

```sh
python3 bin/gen-windows-look.py            # rewrites install/windows/letterpress/ from washi
python3 bin/gen-windows-look.py --check    # what bin/check.sh §19 runs: a diff and exit 1 while stale
bin/render-windows.sh                      # the directory is a render input
bin/push-windows.sh cabin-win --apply      # stage the release on the PC, then dram apply
```

On the PC, a dry run lists what `look.ps1` would write, one line per app, and changes no file:

```powershell
powershell -ExecutionPolicy Bypass -File C:\ProgramData\dram\look.ps1 -DryRun
```

`look.log` beside the script keeps each line with its time; a dry run writes nothing to it.

## When it breaks

| Symptom | Check | Fix |
|---|---|---|
| §19 of `bin/check.sh` prints `install/windows/letterpress is stale` | `python3 bin/gen-windows-look.py --check` prints the diff | run the generator and `bin/render-windows.sh`, and commit both |
| the generator stops: `install/windows/upstream/<file>: sha256 <hash>, pinned <hash>` | the file differs from its pinned tag | fetch the pinned file again ([upstream](../../../install/windows/upstream/README.md)) |
| the generator stops on a pair that reads under 4.5:1 | the message names the app, the ink and the paper | change washi's palette, or that app's mapping in the generator |
| `[deferred] <app>` | the app is open | close it and run `dram apply` again |
| `[skip] <app>: start it once` | the app has no settings yet | start it once, then converge |
| `[!] nomacs: cannot write <dir>\themes` | the run was not elevated | run it through `dram apply`, which runs elevated |
| Start keeps its old pins after a sign-out | `Get-ItemProperty HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer` shows `ConfigureStartPins` 1 and the JSON | the policy does not act on this build: take the two units back on the host (`windows.role.desktop.registry.start-pins = lib.mkForce null;`, the same for `start-pins-json`), render, converge, and pin by hand |
| Start does not open after a sign-in | the same two values | in an elevated prompt, `reg delete HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer /v ConfigureStartPinsJSON /f`, the same for `ConfigureStartPins`, then sign out and in; take the units back on the host as above before the next converge |
| `[ok] fancyzones: pick "Letterpress"` at every converge | the editor has not applied the layout to a monitor yet | open the editor with `` Win+Shift+` `` and pick Letterpress on each monitor |
| VSCodium on Windows keeps the old editor colors | `codium --list-extensions --show-versions` | bump `VERSION` in `bin/gen-vscode-themes.py` and run both generators: `look.ps1` installs the VSIX only when its version is new |

## Limits

- One theme: Windows has no `dram theme`.
  Windows Terminal offers the 17 schemes and VSCodium the 17 editor themes, to pick by hand.
- The taskbar and Start keep Windows' own look; Start's pins are declared, its look is not.
  Windhawk would restyle them, and it injects into each process, so `packages/register.tsv` lists it as a fail ([decided 2026-10-12](../../../decisions/log.md#d133)).
- The work apps were not themed on 2026-10-12.
- WireGuard and OpenVPN GUI stay light, and the games and their launchers keep their own interfaces.
- LibreWolf shows web pages light under `resistFingerprinting`.
- TeamSpeak 3 keeps its style choice in a SQLite database, so the choice is made by hand once, as it is for Vortex.
- A RuneLite profile synced to a RuneLite account can bring the server's copy back at login.
- The WSL tab has no template of its own: WSL's fragment makes its profile, which takes the profile defaults in `wt-settings.json` (the `wsl/terminal-profile.json` output of 2026-10-13 went on 2026-10-19, unread by any script).
- `cellHeight` and `HideIcons` reach a Windows Terminal window and the desktop that are already open only at their next start or sign-in; `apply-live.ps1` covers the icons when Explorer's view answers.
- `look.ps1` has not confirmed on cabin-win which folder holds Command Palette's settings, and uses the first of four that holds the app's own keys (2026-10-13).
