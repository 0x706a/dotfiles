# dram.ps1

[Platforms](../../README.md) › [Windows](../README.md) › dram.ps1

`install/windows/dram-windows/dram.ps1` is `dram` on a Windows PC: it receives a release pushed from the Mac, applies it phase by phase, reports drift and shows the way back.
Its commands, options and exit codes mirror Arch's `dram`, so `ssh cabin-win dram doctor` works as it does on Arch.
`install/windows/apply-windows.sh` with `converge.ps1` is the other way in: it stages the same build and converges it directly, without `dram`'s records.

| | |
|---|---|
| Code | `install/windows/dram-windows/dram.ps1`, `converge.ps1`, `apply-live.ps1`, `install/windows/apply-windows.sh`, `bin/win.sh` |
| Runs on | cabin-win, since 2026-10-12; thermos after its reset (its build is rendered and pushed nowhere yet) |
| Needs | Windows PowerShell 5.1, winget 1.28 or later with `winget configure`, Task Scheduler, Windows' OpenSSH server with the Mac's key; tested on cabin-win 2026-10-12 |
| Decided in | [decision 0020](../../../decisions/0020-windows-from-the-flake.md); channels: [decision log](../../../decisions/log.md#d64) |

## How it works

The flake renders a Windows host into `windows/build/<host>/`: the winget documents, their undo documents and `manifest.json`, which lists every file the release stages ([renderer](renderer.md)).
On the Mac, `bin/push-windows.sh <host>` stages the committed render and every file its manifest lists in `C:\ProgramData\dram\incoming`, sending only what changed, then runs the receive with the incoming copy of `dram.ps1`.
The receive checks every file's sha256 against the manifest, parses every `.ps1` with PowerShell 5.1's own parser, and only then switches `C:\ProgramData\dram` to the release.
So the first push installs `dram`, and a release can change it.
The push itself, its address rules and its checks are on [Pushes](../../operations/releases/pushes.md).

`apply` converges the PC to the live release: each phase's documents through `winget configure --accept-configuration-agreements --disable-interactivity`, machine before user, then the phase's scripts, then `apply-live.ps1`, which makes the signed-in desktop reread what changed.
The phases and what each holds are on the [renderer](renderer.md#the-build) page.

## On Windows

| Command | Does |
|---|---|
| `dram status` | the live release, its last apply (a `-Phase` apply is partial, and says so), whether a restart is pending, what the last doctor saw, the files against their sha256 |
| `dram version [-Json]` | version, build, commit, channel, received, applied, the render's own release and commit, Windows' build |
| `dram channel [stable\|main]` | which pushes `receive` takes: `stable` tagged releases only, `main` any commit pushed from the Mac (the default) |
| `dram receive [-DryRun] [-Force]` | checks what the push staged and switches to it; `-Force` takes a push the channel or the PC's name would refuse |
| `dram update [-Force]` | receives what is staged, after a `--dry-run` push, then applies |
| `dram apply [-DryRun] [-Phase <list>] [-IfStale]` | the converge, phase by phase: 00 debloat, 10 system, 20 user, 30 apps, 40 autostart; `-DryRun` runs `winget configure test` and the scripts' own dry runs; `-IfStale` ends at once on a PC that is current ([At sign-in](#at-sign-in)) |
| `dram doctor [-Json] [-Brief]` | drift: the applies of the release (every default phase ran; Windows' build has not moved since), `winget configure test` per document, the scripts' dry-run lines that would change something, every file's sha256, the boot guard's task and the firmware order, sshd's config (keys only), the case panel's task, Zebar on the signed-in desktop; a pending restart as `[i]`; exit 1 on a warning |
| `dram harvest` | installed winget and Store packages that no document of the release declares, minus the host's `unmanaged` list and the ids a unit claims; the runtimes and inbox packages (VC++, VCLibs, UI.Xaml, the App Runtime, .NET, App Installer, Edge, GameInput, WSL, Terminal, PhysX) are one count; the rest print as `winget:<id>` lines to paste; read-only |
| `dram rollback [-Apply] [-DryRun]` | the release before: its apply plan, what going back would undo (the `winget uninstall` lines printed, never run), the units only the live release declares with their inverses, and the way back from the Mac; `-Apply` goes back here ([The way back out](#the-way-back-out)); `-DryRun` prints each step |
| `dram forget [-DryRun] [-KeepApps]` | takes `dram` off the PC: the icons back, every unit's inverse, `dram`'s tasks, its Terminal fragment, PATH entry and shim, then `C:\ProgramData\dram`; apps stay, their uninstall lines printed (none with `-KeepApps`); `-DryRun` lists every step and changes nothing ([The way back out](#the-way-back-out)) |
| `dram upgrade [-DryRun]` | `winget upgrade --all` for what the release declares, the declared pins set first (`winget pin add`: a version in `windows/packages.nix` as a gating pin, Battle.net blocking); logs to `upgrade.log`, then `dram doctor -Brief`; exit 1 when a pin or the upgrade failed; `-DryRun` lists what would move |
| `dram tidy [-DryRun]` | removes the files at the top of `C:\ProgramData\dram` that are neither the release's nor `dram`'s state (the doctor lists them as `[i]`), trims any log over 1 MB to its last 500 lines, deletes winget's own logs older than 30 days; `-DryRun` lists them |

Output is Arch's: `[ok]`, `[!]` with a `fix:` line, `[x]`, `==>`.
Exit 0 is ok, 1 is failed (for `doctor`, a warning), 2 is bad usage.
Runtimes on cabin-win: `status` about 1 s; `doctor` about 2 min (six `winget configure test` runs of some 15 s each, then the scripts' dry runs); a full `apply` of phases 00 to 40 about 2 min, `-Phase 10` alone about 75 s; `harvest` 6 s.
Options are spelled `-Name` or `--name`.
`receive`, `update`, `apply`, `channel`, `rollback -Apply` and `forget` need an elevated PowerShell, which an administrator's ssh login is; `doctor` skips its elevated checks without one.
`apply`, `rollback -Apply` and `forget` never run as SYSTEM: the user documents and the user units' inverses write HKCU, and winget is the signed-in user's App Installer.
What differs from Arch: a release arrives as the flake's render plus the files its manifest lists, not a git bundle, since Windows has no git ([decision log](../../../decisions/log.md#d108)).
`rollback` goes back one release, the one `build.previous\` holds, and there is no `switch`, `theme`, `pkgs` or `backup`; `forget` is `system/decommission.sh`'s counterpart for a Windows PC.

Declared packages carry no version: a `WinGetPackage` unit is in state at whatever version is installed, `dram upgrade` moves them, and the pins hold the exceptions.
A `version` in `windows/packages.nix` (Zebar 3.3.1, whose IPC the masthead speaks) travels in `build\packages.tsv` and becomes a gating pin before the upgrade; the launchers that update themselves on launch get a blocking pin: Battle.net, whose version winget reads as Unknown, Hytale, whose installer sits with no window under winget's silent switches, and the EA app, whose orphaned first MSI entry makes winget's upgrade fail.
`--include-unknown` is never passed, for the same reason, and `--include-pinned` never.
Store apps upgrade through the Store.

## At sign-in

The base role's unit `dram-apply-user` registers the task `\dram\apply-user`: two minutes after pj signs in, hidden (`conhost.exe --headless`) and elevated as pj (`RunLevel Highest`, so an administrator's task needs no prompt), it runs `dram apply -Phase 10,20,30,40 -IfStale`.
`-IfStale` ends at once, exit 0, on a PC that is current, and applies when one of these holds:

| The PC | Why it applies |
|---|---|
| received a release and never applied it | a push without `--apply` |
| applied another release last | the same, after a receive |
| has a phase of 10 to 40 that never ran for the live release | a `-Phase` apply from the Mac |
| runs another Windows build than the last apply saw (`applied.windows`) | a Windows update that brought defaults back |
| failed its last apply of the live release over an hour ago | a retry; one under an hour ago is skipped, so a bad release never loops at each sign-in |

It also skips when another `dram apply`, `update`, `forget` or `converge.ps1` runs; `dram.log` gets a line for each run and each skip, and none when the PC is current.
Phase 00 (debloat) is not in it: an uninstaller there can want clicks, so debloat stays a hand step or the Mac's `--apply`.
The task stops after two hours and never runs twice at once; `autostart.ps1` keeps every `\dram\` task, and `dram status` names it.
It never runs as SYSTEM: `dram apply` converges pj's settings and runs pj's winget.

## The way back out

Two commands go back, and both run each unit's inverse.
A Script unit's inverse is its `Clear-DramUnit` (`windows/units/<id>.ps1 -Mode Clear`, the ValidateSet then holds `'Clear'`); a registry unit's is its line in the render's undo documents, `build\undo\<phase>-<scope>.winget`; a package is never uninstalled, its `winget uninstall` line is printed.
The last phase goes first, a phase's user document before its machine one, each document's units in reverse.

A registry value's `undo` (`windows/options.nix`) decides its line: `delete` is the default for a key under `\Policies\` (the value goes, which Windows reads as not configured), `keep` the default elsewhere, and `undo.data` names the value Windows ships.

| Registry values | After a forget |
|---|---|
| every policy (privacy, Edge, WSL, Windows Update's drivers, BitLocker's, winget's, the network surfaces, logging) | removed: not configured, Windows' own default |
| the stop screen's details and face, Sticky Keys' prompt, the layout hotkey; Fast Startup on thermos | Windows' own value: 0, 0, 510, 2; 1 |
| the UTC clock and Fast Startup on a PC beside Arch (cabin-win) | kept: Arch still reads the clock as UTC and mounts the disk |
| `STARSHIP_CONFIG`, PowerShell 7's telemetry opt-out, 5.1's execution policy, the console delegation to Windows Terminal, Zebar's Run entry | removed: Windows ships none of them |
| Memory Integrity, the vulnerable-driver blocklist, LSA protection, UAC's two prompts, the credential and network hardening values, the firmware-class and WCH device bans, the Secure Boot and firmware-table opt-outs, no automatic device encryption | kept: security stays on after `dram` leaves |

| Script unit | Its Clear |
|---|---|
| `fonts-machine` | the fonts `fonts.installed` names leave the Fonts folder and HKLM; one an app holds open is deleted at the next restart |
| `pointer-adwaita`, `cursors-machine` | the pointer is Windows Default again (the "Windows Aero" files, Scheme Source 2) and the caret 1 px; the `Cursors\Adwaita` folder goes |
| `boot-guard-task`, `case-display-task`, `wsl-receive-task`, `dram-apply-user` | the task goes; with the boot guard gone, check after a Windows update that rEFInd is still first |
| `dns-quad9-doh` | DNS from DHCP on the Ethernet adapter; Quad9's four addresses stay on Windows' own DoH list as shipped, no automatic upgrade and no fallback |
| `windows-update-feature-pin`, `windows-update-active-hours`, `windows-update-no-restart-signed-in` | their policy values go: a forgotten PC is not held on 26H2 |
| `edge-policies`, `windows-ai-off` | their policy values go |
| `sshd-keys-only` | nothing: the keys-only file stays, so a PC that leaves dram keeps taking keys only; `sshd_config.before-dram`, the file Set first replaced, stays beside it for a restore by hand |
| `services-off` | WinRM, SSDP Discovery, the UPnP Device Host and Remote Desktop Services Manual, as shipped; Remote Registry and Routing and Remote Access stay Disabled, as shipped |
| `smb-server-off` | the SMB server bound to the adapters again and the administrative shares allowed (back after a restart) |
| `audit-policy` | its 23 subcategories as Windows ships them (never `auditpol /clear`, which would turn Windows' own logon auditing off), the PowerShell channel 15 MB |
| `sudo-inbox` | sudo off (`sudo config --enable disable`) |
| `netbios-off` | NetBIOS from DHCP again on each interface |
| `firewall-lan` | logging off (4 MB); the rule groups it turned off stay off, the rules it removed are gone for good |
| `defender-hardening` | nothing: Defender keeps its hardening |
| `smart-app-control-off` | nothing it can do: Windows turns Smart App Control on again only through a reinstall |
| every other Script unit | no inverse: `forget` lists them (the look, Explorer, privacy-user, the sounds, the keyboard, power, the time zone, the apps' own installers, the WSL clone's units) |

`dram forget` runs as pj, elevated, from `C:\ProgramData\dram\dram.ps1`, in nine steps: `icons.ps1 -Revert` (the icons and the Start menu as they were); every unit's Clear; the undo documents through `winget configure`; every task in `\dram\` and every `dram-*` task; the Windows Terminal fragment (`%ProgramData%\Microsoft\Windows Terminal\Fragments\dram`); `bin` off the machine PATH (`bin\dram.cmd` goes with the folder: cmd.exe still reads the shim that started the forget); the apps' uninstall lines (none with `-KeepApps`; nothing is uninstalled either way); what stays; and last `C:\ProgramData\dram`, deleted by the one-shot SYSTEM task `dram-forget` 30 s after `forget` ends, since a script cannot delete the folder it runs from.
What stays: the apps, the settings without an inverse, the kept values above, the apps' own settings `look.ps1` wrote (each changed file has its original beside it as `<file>.before-dram`), the PowerShell profile stub (inert once `C:\ProgramData\dram` is gone), and the WSL clone with its disk (`wsl --unregister <distro>` by hand).
Sign out once afterwards: Windows keeps the pointer, fonts and colours it loaded at sign-in until then.
The Mac's half is `bin/forget-host.sh --windows <host>` ([Teardown](../../records/handbook/10-teardown.md)).

`dram rollback -Apply` goes back to `build.previous\` on the PC: the units only the live release declares are undone first (the older documents never set them back), with the undo documents cut down to those units; then, when every file the release before lists is here with its sha256 (the engine aside: the running `dram.ps1` stays), `build\` and `build.previous\` trade places, `state.json` follows, the files only the live release listed go, and `dram apply` runs.
When a file differs, as it does after a release that changed a unit or a script, the units stay undone and it prints the way back from the Mac, which pushes that commit's files with `--apply`, and exits 1.
A second `dram rollback -Apply` goes forward again the same way.

## C:\ProgramData\dram

| Path | What |
|---|---|
| `dram.ps1`, `bin\dram.cmd` | the engine and its shim; `bin` is on the machine PATH, so cmd.exe, which Windows' OpenSSH runs, finds `dram` |
| `build\` | the live render: `manifest.json`, the documents and their undo documents (`undo\`), plus what the push adds: `packages.tsv` (the winget and Store ids the documents declare, each with its pinned version when it has one) and `push.json` (the commit pushed); `files.sha256`, every file the release put here |
| `build.previous\` | the render before, which `rollback` reads and `rollback -Apply` makes live again; a push of the same commit again keeps it |
| `state.json` | version, build, commit, tagged, received; the last apply (version, commit, time, exit code, user, the phases applied for the release, Windows' build); the previous release; the channel; the last doctor's warnings and drift; the render's own release and commit |
| `incoming\` | what the push staged, until a receive takes it |
| the release's files | scripts at the top, where their scheduled tasks find them; `units\`, `fonts\`, `cursors\`, `letterpress\`, `avatar\`, the files Arch shares |
| everything else | the scripts' own state: logs, `icons\`, `start-tidy\`, `cache\`, `fonts.installed`, the WSL bundle; a receive never touches it |

A receive copies what arrived, deletes what the release before listed and this one doesn't, and nothing else.
A font dropped from `install/windows/fonts.pin` leaves the folder, so the fonts unit removes it from Windows too.
`apply-windows.sh` writes the same layout, copying the render over `build\` without `dram`'s records.

## Rules it keeps

- Windows' OpenSSH runs cmd.exe, so the push sends plain cmd lines and one `powershell -File …` with nothing after it.
  `;` is no separator there: on 2026-10-12 the rest of such a line became `wsl.ps1`'s arguments, and a dry run ran for real.
- Windows PowerShell 5.1 and ASCII only: no `??`, ternary or `&&`, and `bin/check.sh` §19 fails on a non-ASCII byte; a font named `EBGaramond[wght].ttf` goes through .NET or `-LiteralPath`, never `-Path`, which reads the brackets as wildcards.
- Every `.ps1` of a release parses before the receive switches to it, and every script an apply starts parses before the first one runs: a merge once left `look.ps1` a brace short.
- The PC stays awake while `apply` runs (`SetThreadExecutionState`): a sleep cut an SSH session mid-install on 2026-10-12.
- `apply` exits 0 or 1, never winget's own code, since ssh hands the Mac only the exit code's low byte.
- A dry run writes nothing to a script's log (`debloat.log`, `autostart.log`, `look.log`, the autostart CSV), so a doctor leaves no trace but its own `doctor-*.log`.
  `dram.log` keeps its last 500 lines once it passes 1 MB.
- The phase scripts exit 1 when the work is not done: `debloat.ps1` with something still installed, `autostart.ps1` with a task or service it could not change, `icons.ps1` with a tint that failed, `look.ps1` with a `[!]`; an expected skip (a link without an icon, Norton's remains waiting for a restart) is not a failure.
  `apply` and `converge.ps1` fold a failing step's code to 1.
- A `-Phase` apply is recorded as partial: `status` and `doctor` warn `the applies of this release ran phases 10 only; 00 20 30 40 never ran` until the rest have run.
  The record gathers the phases of each apply of the release while they succeed; a failed apply's phases do not count as done.
  The apply also records Windows' build (`CurrentBuild.UBR`), and the doctor warns when it moved: a Windows update brings defaults back.
- winget changed its wording in 1.29: a unit is "in the described configuration state", where 1.28 said "in the desired state".
  `apply` and `doctor` read both, so the doctor names the drifted unit and `apply` prints each unit's result line.

## Use it

Bring a PC under `dram`, with someone signed in at it, its OpenSSH up and the build committed.
The steps name cabin-win; another PC takes its own host name:

1. `install/windows/apply-windows.sh --dry-run`, then without `--dry-run`: the converge from the render, every document in its desired state.
2. `bin/push-windows.sh cabin-win --dry-run`: the counts, then `dram receive -DryRun` on the PC, every sha256 checked, every script parsed, "dry run: nothing switched".
3. `bin/push-windows.sh cabin-win --apply --dry-run`: received for real, which installs `dram`, then what converging would change.
4. `ssh cabin-win dram version -Json`: one JSON object.
   If cmd.exe says `dram` is not recognized, that ssh session predates the PATH entry: `ssh cabin-win C:\ProgramData\dram\bin\dram.cmd version -Json`.
5. `bin/push-windows.sh cabin-win --apply`: the converge; then `ssh cabin-win dram doctor -Json` shows `"drift":0`, and `ssh cabin-win dram status` the release.
6. A role line changed in `windows/hosts/cabin-win.nix`, rendered, committed and pushed with `--apply`: the app comes or goes, `ssh cabin-win dram rollback` prints its uninstall line, and `ssh cabin-win dram harvest` lists what no document declares.
7. `ssh cabin-win dram apply -IfStale`: `nothing to do` at once on a PC just applied; `ssh cabin-win dram forget -DryRun` lists every step of a forget and changes nothing.

cabin-win came under `dram` this way on 2026-10-12: `bin/push-windows.sh cabin-win --apply` delivered v2026.10.27, the receive checked 187 files by sha256 and parsed 40 scripts, `apply` ran phases 00 to 40 with exit 0, and `dram doctor` found the six documents in state and no drift.

By hand from the Mac, `bin/win.sh cabin-win dram doctor -Brief` runs one command on the PC as the push connects: the address from the host file, `HostKeyAlias cabin-win`, a connection of its own.
`ssh cabin-win dram …` as written above needs the `Host cabin-win` block in the Mac's private `~/.ssh/config.d/windows.conf`, shown on [Pushes](../../operations/releases/pushes.md#windows-pcs); one multiplexed master to cabin's Arch must never carry a Windows command.

## When it breaks

| Symptom | Check | Fix |
|---|---|---|
| `dram` is not recognized over ssh | the session started before the PATH entry | `C:\ProgramData\dram\bin\dram.cmd`, or a new ssh session |
| the receive refuses a push | its message names the file, the sha256, the channel, or the host the release is for against this PC's name | render and commit again, `dram channel main`, or `-Force` for a push from another branch or to a PC under another name |
| a script fails to parse | the receive names the file and its first parse error | fix the script on the Mac and push again: nothing switched |
| `dram doctor` reports drift after a Windows feature update | the documents named out of state; `Windows moved from X to Y since the last apply` | `dram apply`; the update brought defaults back |
| `the last apply ran phases 10 only; ...` | the last apply was a `-Phase` one | `dram apply` without `-Phase` |
| a `[!]` from a phase script, exit 1 from `apply` | the script's own log beside it (`debloat.log`, `autostart.log`, `look.log`); `icons.ps1` prints its failed count | fix what it names, `dram apply -Phase <that phase>` |
| `[i] N file(s) at the top of C:\ProgramData\dram are neither the release's nor dram's state` | `dram tidy -DryRun` lists them | `dram tidy` |
| the push stops on the Mac with a stale build | `bin/render-windows.sh --check` | render, commit, push again |
| the PC did not converge after a Windows update | `dram.log`: an `apply -IfStale` line says why it ran or skipped (`under an hour ago`, another apply running) | `dram apply`; `dram status` names the sign-in task |
| `dram rollback -Apply` stops at `N file(s) of <version> are not here as it listed them` | a later receive replaced a unit or a script of that release | the way back it printed: the Mac pushes that commit with `--apply`; the units are undone already |
| `C:\ProgramData\dram` is still there a minute after `dram forget` | a file in it was in use, or the task `dram-forget` could not run | sign out (or restart), then `Remove-Item -Recurse -Force C:\ProgramData\dram` elevated |

## Limits

- `dram.ps1` has no PowerShell to run on the Mac: `tests/windows-push.sh` plays its receive with a stand-in.
- `rollback` and `forget` never uninstall an app: they print its `winget uninstall` line.
- A Script unit without a Clear stays as it was set after a forget; `forget` lists them, and its table above says what each one with a Clear puts back.
- The converge still loads `PSDscResources` and `Microsoft.WinGet.DSC` from PSGallery ([renderer](renderer.md#not-yet)).
