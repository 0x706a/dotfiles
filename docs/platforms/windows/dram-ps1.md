# dram.ps1

[Platforms](../../README.md) › [Windows](../README.md) › dram.ps1

`install/windows/dram-windows/dram.ps1` is `dram` on a Windows PC: it receives a release pushed from the Mac, applies it phase by phase, reports drift and shows the way back.
Its commands, options and exit codes mirror Arch's `dram`, so `ssh cabin-win dram doctor` works as it does on Arch.
`install/windows/apply-windows.sh` with `converge.ps1` is the other way in: it stages the same build and converges it directly, without `dram`'s records.

| | |
|---|---|
| Code | `install/windows/dram-windows/dram.ps1`, `converge.ps1`, `apply-live.ps1`, `install/windows/apply-windows.sh`, `bin/win.sh` |
| Runs on | cabin-win; thermos after its reset |
| Needs | Windows PowerShell 5.1, winget 1.28 or later with `winget configure`, Task Scheduler, Windows' OpenSSH server with the Mac's key; tested on cabin-win 2026-10-12 |
| Decided in | [decision 0020](../../../decisions/0020-windows-from-the-flake.md); channels: [decision log](../../../decisions/log.md#d64) |

## How it works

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
| `dram apply [-DryRun] [-Phase <list>]` | the converge, phase by phase: 00 debloat, 10 system, 20 user, 30 apps, 40 autostart; 50 ask only when named; `-DryRun` runs `winget configure test` and the scripts' own dry runs |
| `dram doctor [-Json] [-Brief]` | drift: the last apply (every default phase ran; Windows' build has not moved since), `winget configure test` per document, the scripts' dry-run lines that would change something, every file's sha256, the boot guard's task and the firmware order, sshd's config (keys only), the case panel's task, Zebar on the signed-in desktop; a pending restart as `[i]`; exit 1 on a warning |
| `dram harvest` | installed winget and Store packages that no document of the release declares, minus the host's `unmanaged` list and the ids a unit claims; the runtimes and inbox packages (VC++, VCLibs, UI.Xaml, the App Runtime, .NET, App Installer, Edge, GameInput, WSL, Terminal, PhysX) are one count; the rest print as `winget:<id>` lines to paste; read-only |
| `dram rollback` | the release before: its apply plan, what going back would undo (the `winget uninstall` lines printed, never run), and the way back from the Mac |
| `dram upgrade [-DryRun]` | `winget upgrade --all` for what the release declares, the declared pins set first (`winget pin add`: a version in `windows/packages.nix` as a gating pin, Battle.net blocking); logs to `upgrade.log`, then `dram doctor -Brief`; exit 1 when a pin or the upgrade failed; `-DryRun` lists what would move |
| `dram tidy [-DryRun]` | removes the files at the top of `C:\ProgramData\dram` that are neither the release's nor `dram`'s state (the doctor lists them as `[i]`), trims any log over 1 MB to its last 500 lines, deletes winget's own logs older than 30 days; `-DryRun` lists them |

Output is Arch's: `[ok]`, `[!]` with a `fix:` line, `[x]`, `==>`.
Exit 0 is ok, 1 is failed (for `doctor`, a warning), 2 is bad usage.
Runtimes on cabin-win: `status` about 1 s; `doctor` about 2 min (six `winget configure test` runs of some 15 s each, then the scripts' dry runs); a full `apply` of phases 00 to 40 about 2 min, `-Phase 10` alone about 75 s; `harvest` 6 s.
Options are spelled `-Name` or `--name`.
`receive`, `update`, `apply` and `channel` need an elevated PowerShell, which an administrator's ssh login is; `doctor` skips its elevated checks without one.
`apply` never runs as SYSTEM: the user documents write HKCU, and winget is the signed-in user's App Installer.
What differs from Arch: a release arrives as the flake's render plus the files its manifest lists, not a git bundle, since Windows has no git ([decision log](../../../decisions/log.md#d108)).
`rollback` only prints, and there is no `switch`, `theme`, `pkgs` or `backup`.

Declared packages carry no version: a `WinGetPackage` unit is in state at whatever version is installed, `dram upgrade` moves them, and the pins hold the exceptions.
A `version` in `windows/packages.nix` (Zebar 3.3.1, whose IPC the masthead speaks) travels in `build\packages.tsv` and becomes a gating pin before the upgrade; Battle.net gets a blocking pin, since winget reads its version as Unknown.
`--include-unknown` is never passed, for the same reason, and `--include-pinned` never.
Store apps upgrade through the Store.

## C:\ProgramData\dram

| Path | What |
|---|---|
| `dram.ps1`, `bin\dram.cmd` | the engine and its shim; `bin` is on the machine PATH, so cmd.exe, which Windows' OpenSSH runs, finds `dram` |
| `build\` | the live render: `manifest.json` and the documents, plus what the push adds: `packages.tsv` (the winget and Store ids the documents declare, each with its pinned version when it has one) and `push.json` (the commit pushed); `files.sha256`, every file the release put here |
| `build.previous\` | the render before, which `rollback` reads; a push of the same commit again keeps it |
| `state.json` | version, build, commit, tagged, received; the last apply (version, commit, time, exit code, user, phases, Windows' build); the previous release; the channel; the last doctor's warnings and drift; the render's own release and commit |
| `incoming\` | what the push staged, until a receive takes it |
| the release's files | scripts at the top, where their scheduled tasks find them; `units\`, `fonts\`, `cursors\`, `letterpress\`, `avatar\`, the files Arch shares |
| everything else | the scripts' own state: logs, `icons\`, `start-tidy\`, `cache\`, `fonts.installed`, the WSL bundle; a receive never touches it |

A receive copies what arrived, deletes what the release before listed and this one doesn't, and nothing else.
A font dropped from `install/windows/fonts.pin` leaves the folder, so the fonts unit removes it from Windows too.
`apply-windows.sh` writes the same layout, copying the render over `build\` without `dram`'s records.

## Rules it keeps

- Windows' OpenSSH runs cmd.exe, so the push sends plain cmd lines and one `powershell -File …` with nothing after it.
  `;` is no separator there: on 2026-10-12 the rest of such a line became `wsl.ps1`'s arguments, and a dry run ran for real.
- Windows PowerShell 5.1 and ASCII only: no `??`, ternary or `&&`; a font named `EBGaramond[wght].ttf` goes through .NET or `-LiteralPath`, never `-Path`, which reads the brackets as wildcards.
- Every `.ps1` of a release parses before the receive switches to it, and every script an apply starts parses before the first one runs: a merge once left `look.ps1` a brace short.
- The PC stays awake while `apply` runs (`SetThreadExecutionState`): a sleep cut an SSH session mid-install on 2026-10-12.
- `apply` exits 0 or 1, never winget's own code, since ssh hands the Mac only the exit code's low byte.
- A dry run writes nothing to a script's log (`debloat.log`, `autostart.log`, `look.log`, the autostart CSV), so a doctor leaves no trace but its own `doctor-*.log`.
  `dram.log` keeps its last 500 lines once it passes 1 MB.
- The phase scripts exit 1 when the work is not done: `debloat.ps1` with something still installed, `autostart.ps1` with a task or service it could not change, `icons.ps1` with a tint that failed, `look.ps1` with a `[!]`; an expected skip (a link without an icon, Norton's remains waiting for a restart) is not a failure.
  `apply` and `converge.ps1` fold a failing step's code to 1.
- A `-Phase` apply is recorded as partial: `status` and `doctor` warn `the last apply ran phases 10 only; 00 20 30 40 never ran for this release` until a full `dram apply` runs.
  The apply also records Windows' build (`CurrentBuild.UBR`), and the doctor warns when it moved: a Windows update brings defaults back.
- winget changed its wording in 1.29: a unit is "in the described configuration state", where 1.28 said "in the desired state".
  `apply` and `doctor` read both, so the doctor names the drifted unit and `apply` prints each unit's result line.

## Use it

Bring a PC under `dram`, with someone signed in at it, its OpenSSH up and the build committed:

1. `install/windows/apply-windows.sh --dry-run`, then without `--dry-run`: the converge from the render, every document in its desired state.
2. `bin/push-windows.sh cabin-win --dry-run`: the counts, then `dram receive -DryRun` on the PC, every sha256 checked, every script parsed, "dry run: nothing switched".
3. `bin/push-windows.sh cabin-win --apply --dry-run`: received for real, which installs `dram`, then what converging would change.
4. `ssh cabin-win dram version -Json`: one JSON object.
   If cmd.exe says `dram` is not recognized, that ssh session predates the PATH entry: `ssh cabin-win C:\ProgramData\dram\bin\dram.cmd version -Json`.
5. `bin/push-windows.sh cabin-win --apply`: the converge; then `ssh cabin-win dram doctor -Json` shows `"drift":0`, and `ssh cabin-win dram status` the release.
6. A role line changed in `windows/hosts/cabin-win.nix`, rendered, committed and pushed with `--apply`: the app comes or goes, `ssh cabin-win dram rollback` prints its uninstall line, and `ssh cabin-win dram harvest` lists what no document declares.

By hand from the Mac, `bin/win.sh cabin-win dram doctor -Brief` runs one command on the PC as the push connects: the address from the host file, `HostKeyAlias cabin-win`, a connection of its own.
`ssh cabin-win dram …` as written above needs the `Host cabin-win` block in the Mac's private `~/.ssh/config.d/windows.conf`, shown on [Pushes](../../operations/releases/pushes.md#windows-pcs); one multiplexed master to cabin's Arch must never carry a Windows command.

## When it breaks

| Symptom | Check | Fix |
|---|---|---|
| `dram` is not recognized over ssh | the session started before the PATH entry | `C:\ProgramData\dram\bin\dram.cmd`, or a new ssh session |
| the receive refuses a push | its message names the file, the sha256 or the channel | render and commit again, `dram channel main`, or `-Force` for a push from another branch |
| `dram doctor` reports drift after a Windows feature update | the documents named out of state; `Windows moved from X to Y since the last apply` | `dram apply`; the update brought defaults back |
| `the last apply ran phases 10 only; ...` | the last apply was a `-Phase` one | `dram apply` without `-Phase` |
| a `[!]` from a phase script, exit 1 from `apply` | the script's own log beside it (`debloat.log`, `autostart.log`, `look.log`); `icons.ps1` prints its failed count | fix what it names, `dram apply -Phase <that phase>` |
| `[i] N file(s) at the top of C:\ProgramData\dram are neither the release's nor dram's state` | `dram tidy -DryRun` lists them | `dram tidy` |
| the push stops on the Mac with a stale build | `bin/render-windows.sh --check` | render, commit, push again |

## Limits

- `dram rollback` prints the way back and the uninstall lines; it never uninstalls.
- The converge still loads `PSDscResources` and `Microsoft.WinGet.DSC` from PSGallery ([renderer](renderer.md#not-yet)).
