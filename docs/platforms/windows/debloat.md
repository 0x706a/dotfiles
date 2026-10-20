# Debloat and autostart

[Platforms](../../README.md) › [Windows](../README.md) › Debloat and autostart

Two declared lists keep a Windows PC clean: what must not be installed, and what may start by itself.
`debloat.ps1` removes everything on the first list that is still there, and `autostart.ps1` switches off everything that starts by itself unless the second list names it.
Both run again on every converge and change only what drifted.
The privacy settings sit beside them in the base role, as Microsoft's own policies.

| | |
|---|---|
| Code | `install/windows/dram-windows/debloat.ps1`, `install/windows/dram-windows/autostart.ps1`, `windows/roles/base.nix`, the units `windows/units/{edge-policies,explorer-quiet,privacy-user,sounds-off,windows-ai-off,windows-ai-fabric-manual,telemetry-tasks,maps-broker-off,windows-features-trim,winget-settings}.ps1`; the hardening units `windows/units/{sshd-keys-only,smart-app-control-off,firewall-lan,netbios-off,smb-server-off,defender-hardening,audit-policy,account-password-required}.ps1` and `services-off.ps1` in the host file; the gaming role's `windows/units/game-bar-no-dvr.ps1` |
| Runs on | cabin-win; every Windows PC this repo renders |
| Needs | Windows 11 Pro, winget, the Appx cmdlets, an administrator; tested on cabin-win 2026-10-12 |
| Decided in | [decision log](../../../decisions/log.md#d59) (the lists), [decision log](../../../decisions/log.md#d134) (never WinUtil), [decision log](../../../decisions/log.md#d136) (no AutoHotkey), [D193](../../../decisions/log.md#d193) to [D200](../../../decisions/log.md#d200) (telemetry, privacy and the leftovers), [D207](../../../decisions/log.md#d207) (Elytra) |

## How it works

### What must not be there

`debloat.ps1` is phase 00 of the build: `dram apply` runs it unless `-Phase` leaves 00 out, and `converge.ps1` only with `-Debloat`.
It removes what it declares for every user and from the image new users get.
Two sources fill its lists: Windows' own consumer apps, and the bundle MSI's firmware hands a fresh install through WPBT.
The two tables below are its `$Appx` and `$Win32` lists, name for name, and `tests/windows-units.sh` fails when they differ.

| Package | What it is |
|---|---|
| `Clipchamp.Clipchamp` | Clipchamp, the video editor |
| `Microsoft.BingNews` | News |
| `Microsoft.BingSearch` | Bing's web search in Start |
| `Microsoft.BingWeather` | Weather |
| `Microsoft.GamingApp` | the Xbox app; Game Bar and the Xbox sign-in pieces games use stay |
| `Microsoft.MicrosoftOfficeHub` | the Microsoft 365 hub |
| `Microsoft.Copilot` | Copilot |
| `Microsoft.StartExperiencesApp` | the feed behind Start's online content |
| `MicrosoftCorporationII.MicrosoftFamily` | Family Safety |
| `Microsoft.ZuneVideo` | Movies & TV |
| `Microsoft.WindowsMaps` | Maps |
| `Microsoft.MicrosoftSolitaireCollection` | Solitaire |
| `Microsoft.MicrosoftStickyNotes` | Sticky Notes |
| `Microsoft.OutlookForWindows` | the new Outlook |
| `Microsoft.PowerAutomateDesktop` | Power Automate |
| `Microsoft.Todos` | To Do |
| `Microsoft.Windows.DevHome` | Dev Home |
| `Microsoft.WindowsFeedbackHub` | Feedback Hub |
| `Microsoft.YourPhone` | Phone Link |
| `MicrosoftCorporationII.QuickAssist` | Quick Assist |
| `MicrosoftWindows.CrossDevice` | Phone Link's cross-device host |
| `MSTeams` | Teams |
| `MicrosoftWindows.Client.WebExperience` | the widgets board |
| `Microsoft.WindowsAlarms` | Clock: unused here, and a Store app's icon can't take the Letterpress tint |
| `Microsoft.WindowsSoundRecorder` | Sound Recorder, for the same reason |
| `Microsoft.ZuneMusic` | Media Player, for the same reason |
| `Microsoft.WindowsCamera` | Camera, for the same reason |
| `Microsoft.WidgetsPlatformRuntime` | the widgets runtime, left behind when the board went |
| `9426MICRO-STARINTERNATION.MSICenter` | MSI Center, from MSI's firmware bundle |
| `9426MICRO-STARINTERNATION.MSIGameBar` | MSI's game bar, from the same bundle |

A program goes by its name in Settings › Apps (`winget uninstall --name`, exact), and a name with `*` matches each installed program it fits:

| Program | What it is |
|---|---|
| `Norton 360 for Gamers` | MSI's bundle: Norton's antivirus, whose uninstaller wants clicks |
| `AiPPT` | MSI's bundle: a slide maker |
| `Dropbox Redeem Launcher` | MSI's bundle: a Dropbox offer |
| `Google Play Games` | MSI's bundle |
| `Google Chrome` | MSI's bundle |
| `AIDA64 Extreme v8.35` | MSI's bundle: a hardware information suite |
| `CPUID CPU-Z MSI 2.20.2` | MSI's bundle: CPU-Z in MSI's edition |
| `LED Sync` | RGB lighting sync, unused |
| `MSI Center SDK` | MSI Center's service layer |
| `AMD Ryzen Master SDK` | AMD's CPU tuning library, which MSI Center uses |
| `Microsoft OneDrive` | Windows' own sync client; nothing here syncs to OneDrive, and the policy `onedrive-off` keeps it off |
| `Microsoft .NET Core Runtime - 3.1.32 (x64)` | .NET Core 3.1, out of support since December 2022; no app here needs it |
| `VCam` | XSplit VCam (SplitmediaLabs, Hong Kong), replaced by OBS's virtual camera and its background removal |
| `qBittorrent` | replaced by Transmission |
| `File Converter` | dropped |
| `NVIDIA GeForce NOW*` | the 3080 Ti plays locally |
| `EVGA Precision X1` | it loads a kernel driver at every boot |
| `*iUnity*` | Antec's case software; `case-display.ps1` drives the panel instead |
| `AutoHotkey*` | ARC Raiders' anti-cheat counts a running AutoHotkey as a detection, and nothing here used it |
| `Elytra Anti-Cheat Framework` | the kernel anti-cheat WARDOGS brought, signed by Vaiiya Corporate Limited (Hong Kong); the game left on 2026-10-19 |

What no uninstaller removes is declared under `$Leftovers` and removed directly: MSI Center's services and its `MsIo64` driver, which gives any program raw port and physical-memory access, EVGA's kernel driver, XSplit VCam's camera driver, and Norton's remains after its restart.
The folders and Start-menu entries of apps that left go the same way:

| App | What is left |
|---|---|
| EVGA Precision X1 | `C:\Program Files (x86)\EVGA`, `C:\ProgramData\EVGA`, `%LOCALAPPDATA%\EVGA_Co.,_Ltd`, the Start-menu folder `EVGA` |
| the Riot Client ([D149](../../../decisions/log.md#d149)) | `%APPDATA%\Riot Client`, `%APPDATA%\riot-client-ux`, the Start-menu folders `Riot Games`, the machine's and pj's |
| Vortex | `C:\Program Files\Vortex`, `%LOCALAPPDATA%\vortex-updater` |
| OneDrive | `C:\ProgramData\Microsoft OneDrive`, `%LOCALAPPDATA%\Microsoft\OneDrive`, and the Startup-apps switch it left in `HKCU\...\StartupApproved\Run` |
| File Converter, Chrome and Google Play Games | `%LOCALAPPDATA%\FileConverter`, `C:\ProgramData\Google` |

The user's paths are the converge's account's, pj's.
An app that comes back takes its paths off `$Leftovers` first, or the next run deletes them.

Kept: the Store, winget, Terminal, Notepad, Paint, Photos, Snipping Tool, Calculator, Game Bar and the Xbox sign-in pieces games use, the codecs, Edge, the drivers and their consoles.
Edge's Game Assist, its in-game overlay for Game Bar, stays too: Edge installs it, no Edge policy turns it off, and Windows keeps it after `Remove-AppxPackage -AllUsers` reports no error.
A Win32 uninstaller that only works with clicks, Norton's, opens on the signed-in user's desktop and is reported.
An NSIS uninstaller runs in place and silent, for at most two minutes: winget hands it to a copy in `%TEMP%` that returns at once, which left qBittorrent installed on 2026-10-12.
`DisableWpbtExecution`, in cabin-win's host file, stops Windows running anything a firmware table hands it, whatever the BIOS says; turn off "MSI Driver Utility Installer" in the BIOS too.
The log is `debloat.log` beside the script; a dry run (the doctor's) writes nothing to it.
The script exits 1 when something on its list is still there, so `dram apply` records it.

The base role's unit `windows-features-trim` removes the optional parts of Windows no role uses.
It runs `dism.exe` itself, since the DISM cmdlets don't load in the PowerShell 7 host of `winget configure`:

| Kind | Name | Why it goes |
|---|---|---|
| capability | `Hello.Face.20134` | Windows Hello face needs an infrared camera, and cabin's Razer Kiyo has none |
| capability | `App.StepsRecorder` | Steps Recorder, deprecated by Microsoft |
| capability | `MathRecognizer` | the Math Input Panel, made for a pen |
| capability | `Microsoft.Windows.PowerShell.ISE` | the PowerShell ISE, deprecated; VSCodium is the editor |
| capability | `OneCoreUAP.OneSync` | the sync engine of the Mail, Calendar and People apps, which are gone |
| capability | `Print.Management.Console` | the print server console; the one printer is Print to PDF |
| feature | `WorkFolders-Client` | Work Folders, an enterprise file sync |
| feature | `Printing-Foundation-InternetPrinting-Client` | printing over HTTP (IPP) |
| feature | `SmbDirect` | SMB over RDMA, which no adapter here has |

Virtual Machine Platform (WSL 2), Print to PDF, Media Playback, .NET 3.5 and Windows Sandbox stay.
A capability is matched by its name before the version, so a newer version of one is caught too.
Some removals finish at the next restart, which `dram status` shows as pending.
A PC with an infrared camera that wants Windows Hello face takes the unit back in its host file: `windows.role.base.script.windows-features-trim = lib.mkForce null;`.

### What may start by itself

`autostart.ps1` is phase 40, run as the user whose sign-in it governs.
Every entry in the Run keys and the Startup folders, every packaged app's startup task and every third-party task started by sign-in, boot, unlock or connect is switched off unless it is declared:

| Allowed | Why |
|---|---|
| `SecurityHealth` | Windows Security's tray icon |
| `RtkAudUService` | Realtek audio: jack detection and its console |
| PowerToys' logon task | its shortcuts and FancyZones need it running |
| `Zebar` | the masthead across the top of each monitor |
| `Monitorian` | the brightness slider, when its own "Start on sign in" switch has been turned on; off until then |
| services: the NVIDIA driver's, Realtek's, AMD's chipset drivers, `sshd` | the drivers; how the Mac converges the PC |
| tasks: Edge's and the NVIDIA App's updaters, `dram-*` | updaters, and this repo's own jobs |

Run keys and Startup folders use the switch Task Manager's Startup tab uses, so nothing is deleted, and an app that writes its entry back stays off.
PowerToys and Proton Mail Bridge flip that switch back themselves, so they are set off in their own settings.
Third-party services that start automatically and aren't declared go to Manual; one without a readable signature is reported, not changed.
Steam is off on Windows and starts when a game does.
RunOnce entries, an installer finishing its job, are left alone.
Each run writes `autostart-report.csv`: everything that can start by itself, and its state.

### Privacy

The base role sets Microsoft's own switches, each documented to work on Pro:

| Setting | What it does |
|---|---|
| diagnostic data | "required" only |
| activity history | neither kept nor uploaded, and no activity feed |
| suggestions | no advertising ID for any account, no tailored experiences, web results, search highlights or suggestions in Start, no phone suggestions, and no silently installed apps; websites don't get the language list |
| speech and typing | online speech recognition off for every account, no inking and typing data or typing insights |
| feedback and errors | no feedback prompts; Windows Error Reporting collects and sends nothing, and a stop error's memory dump is still written |
| Windows' own tasks | the telemetry, feedback and nag tasks Disabled: the Customer Experience Improvement Program's uploads, the feedback prompts, Windows Error Reporting's queue, the disk and TPM usage reports, the Microsoft-account recovery and performance-feedback toasts, usage and sustainability telemetry, the tasks of removed apps and each account's Spotlight task under `\SoftLanding\` (`telemetry-tasks`) |
| Settings | no Home page with its account and Microsoft 365 cards, no online tips, no suggested content, account notifications or "finish setting up" page, no Suggested or backup-reminder toasts (`privacy-user`) |
| accounts and devices | Find My Device off; OneDrive kept off by policy after its uninstall; no offline map downloads, the Offline maps page makes no calls, and the Downloaded Maps Manager is Disabled (`maps-broker-off`) |
| Windows AI | off by policy: Recall removed at the next restart, no snapshots, no Click to Do, no AI in Notepad or Paint, the AI Fabric service on Manual |
| delivery | updates and Store apps from Microsoft alone, never from or for other PCs |
| device metadata | no companion apps fetched for new hardware, the way MSI's and Lenovo's helpers arrive; drivers still come from Windows Update |
| Edge | stays; only its preload, nags and data sharing go: no rewards, shopping, sidebar or Microsoft content on the new tab page, no tab services, Acrobat or wallet-checkout upsell or Drop, no AI history search or local AI model, no experiments from Microsoft's configuration service, and no browsing data for Windows Search (`edge-policies`) |
| sshd | Windows' OpenSSH takes keys only: `sshd_config` is declared whole, never written while the keys file is empty, checked with `sshd -t`, and sshd restarts after the converge (`sshd-keys-only`, [SSH](../../security/identity/ssh.md#windows-and-the-wsl-clones)) |
| Smart App Control | off, not in evaluation: on, it would block unsigned builds and put PowerShell in Constrained Language Mode (`smart-app-control-off`) |
| network | LLMNR, mDNS and NetBIOS over TCP/IP off, as on Arch; the Ethernet connection is Private, inbound Block and outbound Allow declared, sshd is reached through its own Private-only rule, the discovery, casting, Remote Assistance, Connected Devices and Windows Backup transfer groups are off, the firewall logs what it blocks, and rules left by uninstalled apps and Store packages go (`firewall-lan`); WPAD, Remote Desktop, Remote Assistance, WinRM, anonymous RPC, the spooler's network endpoint, the network map, Windows Connect Now and the IPv6 transition tunnels are off by policy; WinRM, SSDP, UPnP and Remote Desktop Services are Disabled (`services-off`), and the SMB server is unbound from the physical adapters with no administrative shares (`smb-server-off`); `.local` names no longer resolve and Mumble's list of LAN servers stays empty, and Teredo stays, since Xbox network play needs it |
| credentials | NTLMv2 only, no anonymous enumeration or remote SAM reads, no WDigest plaintext; UAC asks at every elevation, Windows' own tools included, and Administrator protection stays off (it would deprivilege the ssh logon `dram apply` runs under); passwords from 14 characters, five wrong tries lock the account for 10 minutes (`account-password-required`) |
| logging | the baseline's audit subcategories through auditpol (`audit-policy`), the command line in event 4688, a 192 MB Security log, PowerShell script block logging; never transcription or Constrained Language Mode |
| Defender | blocks potentially unwanted apps; cloud block level High, Network Protection, no exclusions, scans only when the PC is idle (removable drives included), Controlled Folder Access guarding disk sectors only, and the attack surface reduction rules: twelve in Block, four heuristics in Warn, the prevalence rule in Audit (`defender-hardening`, [D152](../../../decisions/log.md#d152), [D162](../../../decisions/log.md#d162)) |
| the kernel | Memory Integrity, the vulnerable-driver blocklist and protected LSA, declared so they stay; kernel shadow stacks in audit, not enforced while a game with a kernel anti-cheat is installed (Easy Anti-Cheat and GameGuard drivers fail under it) |
| what runs | AutoRun and AutoPlay off for every drive; SmartScreen pinned on (Warn) for Windows and on for Edge, with no way past its warnings; winget's hash override, local manifests, protocol links and experimental features shut |
| PowerShell 7 | no telemetry |
| winget | no telemetry; machine-wide installers preferred where a package offers both, no install notes, logs from warning up: five keys merged into its `settings.json`, the others kept (`winget-settings`) |

The desktop role adds the quiet: no event sounds (`sounds-off`), and Start and Explorer without suggestions or news (`explorer-quiet`).
The gaming role keeps Game Bar and turns its background recording off (`game-bar-no-dvr`).

Nothing is uninstalled for these, and Windows AI goes by policy instead of by removing its packages: Click to Do lives in the CoreAI package, and removing that has left Explorer on its old ribbon.
`dram forget` takes the policies back to not configured and the other settings with an inverse back to Windows' own; the protections stay (Defender's hardening, the kernel guards, UAC's prompts, the credential and network values), and Smart App Control stays off, since only a reinstall turns it on ([dram.ps1](dram-ps1.md#the-way-back-out)).
No service is touched except the AI Fabric's, the Downloaded Maps Manager and the four `services-off` disables.
Of Windows' own scheduled tasks, only the telemetry, feedback and nag tasks `telemetry-tasks` lists are changed, and Disabled rather than deleted: Defender's, Windows Update's, the Store's and WSL's are not on its list, and a feature update that turns one back on is undone at the next converge.
Defender stays the only antivirus: no open-source scanner on Windows has on-access protection, and the labs place Defender with the paid suites, so the free hardening above is the whole of it ([D152](../../../decisions/log.md#d152)). Controlled Folder Access guards disk sectors only, never a folder, so games keep saving under Documents ([D162](../../../decisions/log.md#d162)).

## Use it

```powershell
powershell -ExecutionPolicy Bypass -File C:\ProgramData\dram\debloat.ps1 -DryRun     # what it would remove
powershell -ExecutionPolicy Bypass -File C:\ProgramData\dram\autostart.ps1 -DryRun   # what it would switch off
```

From the Mac, `ssh cabin-win dram apply -Phase debloat,autostart` runs both, and `dram doctor` lists their dry-run lines as drift.
To keep an app, add it to `$AllowStart` or `$AllowServices` in `autostart.ps1`, or take it off `$Appx` or `$Win32` in `debloat.ps1`, then render and push.

## When it breaks

| Symptom | Check | Fix |
|---|---|---|
| an app starts at sign-in again | `autostart-report.csv` | run a converge; if the app flips its own switch, set it off in its settings |
| an uninstaller sits waiting | the signed-in desktop | answer it there; it was opened there because it wants clicks |
| something is still installed after `debloat.ps1` | `debloat.log` | Norton's remains go at the first run after its restart |

## Limits

- Never WinUtil, Chris Titus Tech's tool, on a PC this repo manages: its reset deletes every policy the build sets, the firmware block included, and its services tweak once set Vanguard's `vgc` to Manual. Its useful items are in the build.
- A Windows feature update can bring an app or a default back; the next converge removes it again and says so.
