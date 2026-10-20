# dram-windows

[Platforms](../../../docs/platforms/README.md) › [Windows](../../../docs/platforms/windows/README.md) › [dram.ps1](../../../docs/platforms/windows/dram-ps1.md)

The PowerShell that runs on a Windows PC: `dram.ps1`, which receives and applies a release, the converge and its phase scripts, and the tasks the build installs.
Each is a Windows PowerShell 5.1 script in ASCII and safe to run again.
Every phase script a build runs in a dry run declares `-DryRun`, which `tests/windows-units.sh` checks; in a dry run `converge.ps1` skips a script without one, and skips `apply-live.ps1`.
`firstlogon.ps1` takes no `-DryRun`: the answer file runs it once from the stick.

| | |
|---|---|
| Needs | Windows 11 with Windows PowerShell 5.1, winget 1.28 or later, Task Scheduler, an administrator; tested on cabin-win 2026-10-12 |
| Copy alone | `debloat.ps1`, `autostart.ps1` and `boot-guard.ps1` yes, after editing their lists; `dram.ps1` and `converge.ps1` need a build in this repo's manifest format |
| License | MIT |

## What it needs

- `C:\ProgramData\dram`, where `bin/push-windows.sh` or `install/windows/apply-windows.sh` stages a release: the render in `build\`, the unit scripts in `units\`, and every file the manifest lists.
- winget's configuration feature with the `Microsoft.WinGet.DSC` and `PSDscResources` modules, which the converge loads from PSGallery.
- Not needed: PowerShell 7, git, or any tweak suite.

## Copy it alone

1. Copy the script and read its header: what it declares and what it changes.
2. Edit its lists: `$Appx` and `$Win32` in `debloat.ps1`, `$AllowStart` and `$AllowServices` in `autostart.ps1`.
3. Run it elevated with `-DryRun`: `powershell -ExecutionPolicy Bypass -File .\debloat.ps1 -DryRun`.
4. Run it without `-DryRun`; its log lands beside it.

## How it is wired here

| Script | Run by | What it does | Branch |
|---|---|---|---|
| `dram.ps1` | the push, then you over ssh; the sign-in task `\dram\apply-user` (`apply -IfStale`) | `dram` on Windows: status, version, channel, receive, update, apply, doctor, harvest, rollback, upgrade, tidy, forget | [dram.ps1](../../../docs/platforms/windows/dram-ps1.md) |
| `converge.ps1` | `install/windows/apply-windows.sh` | applies a staged build phase by phase, without `dram`'s records | [dram.ps1](../../../docs/platforms/windows/dram-ps1.md) |
| `apply-live.ps1` | the converge, on the signed-in desktop | makes the desktop reread the pointer, keyboard toggle, colors, fonts, refresh rates, the taskbar's auto-hide, the hidden desktop icons and the masthead | [dram.ps1](../../../docs/platforms/windows/dram-ps1.md) |
| `shell/profile.ps1` | the base role stages it; the profile stub `look.ps1` writes dot-sources it | the shell on Windows: starship with Windows Terminal's shell integration, PSReadLine's history rules and keys, eza, bat, zoxide and PSFzf | [Terminal](../../../docs/design/shell-and-bars/terminal.md#windows) |
| `firstlogon.ps1` | the answer file, at the first sign-in | Fast Startup and hibernation off, the UTC clock, privacy defaults, Steam and Proton Pass; with the Mac's key on the stick, Windows' OpenSSH started at every boot and keys only, through the unit `sshd-keys-only` the stick carries | [Windows](../../../docs/platforms/windows/README.md#install-a-windows-pc) |
| `debloat.ps1` | phase 00 | removes the declared apps and what their uninstallers leave | [Debloat](../../../docs/platforms/windows/debloat.md) |
| `autostart.ps1` | phase 40 | switches off whatever starts by itself unless it is declared | [Debloat](../../../docs/platforms/windows/debloat.md) |
| `boot-guard.ps1` | the SYSTEM task `\dram\boot-guard`, at every start | rEFInd first, Windows Boot Manager last in the firmware's order | [Boot guard](../../../docs/platforms/windows/boot-guard.md) |
| `sshd-restart.ps1` | the one-shot SYSTEM task `\dram\sshd-restart`, registered by the unit `sshd-keys-only` | waits for the converge to end, restarts sshd with its keys-only config, removes its task | [SSH](../../../docs/security/identity/ssh.md#windows-and-the-wsl-clones) |
| `own-esp.ps1` | you, once | gives Windows its own ESP on its own disk, in place | [Boot guard](../../../docs/platforms/windows/boot-guard.md) |
| `case-display.ps1` | the SYSTEM task `dram-case-display`, from startup | cabin's case panel: the CPU and GPU temperatures | [Case display](../../../pkgbuilds/dram-case-display/README.md) |
| `wsl.ps1` | you, once per clone | the first build of the Arch clone in WSL 2: the pinned image, the root pass with the password you type, the bootstrap from the staged bundle; the `wsl` role's units hold the rest | [WSL](../../../docs/platforms/wsl/README.md) |
| `look.ps1`, `icons.ps1`, `account-picture.ps1` | phases 20 and 30 | the Letterpress look inside the apps, the tinted icons, the "pj" seal at sign-in | [Design](../../../docs/design/README.md) |

The renderer stages each script the build needs, by name, with its sha256; `dram.ps1`, `firstlogon.ps1` and `own-esp.ps1` are not part of a build, and `wsl.ps1` is the `wsl` role's file.
The receive parses every `.ps1` of a release with PowerShell 5.1's own parser before it switches, and `bin/check.sh` §19 fails a non-ASCII byte in any of them.
Windows' OpenSSH runs cmd.exe, so a remote call is `powershell -File <script>` with nothing after it: `;` is no separator there.

## License

MIT, Patrick Jordan.
