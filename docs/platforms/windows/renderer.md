# Renderer

[Platforms](../../README.md) › [Windows](../README.md) › Renderer

The flake renders each Windows PC into a build: winget configuration documents, one per phase and scope, plus a manifest of every file the PC needs, each with its sha256.
The build is committed in `windows/build/<host>/`, so the Mac and the PC never need Nix to read it.
`winget configure` applies the documents on the PC, through [dram.ps1](dram-ps1.md).

| | |
|---|---|
| Code | `windows/default.nix`, `windows/options.nix`, `windows/lower.nix`, `windows/render.nix`, `windows/render-dsc3.nix`, `windows/lib.nix`, `windows/packages.nix`, `windows/roles/`, `windows/hosts/`, `windows/units/`, `windows/build/`, `packages/winget/`, `bin/render-windows.sh`, `bin/winget-diff.rb`, `tests/windows-dsc3.sh`, `tests/schemas/dsc/` |
| Runs on | the Mac, in the `nixos/nix` container under Colima, or any machine with Nix; the build goes to cabin-win |
| Needs | Nix with flakes (or Docker and Colima on the Mac), python3, bsdtar, curl; on the PC, winget 1.28 or later with Microsoft.WinGet.DSC and PSDscResources; tested 2026-10 |
| Decided in | [decision 0020](../../../decisions/0020-windows-from-the-flake.md); roles on Windows: [decision log](../../../decisions/log.md#d52) |

## How it works

| What | Where |
|---|---|
| the host: its roles on one line, its address, apps held back, its own settings beside Arch | `windows/hosts/cabin-win.nix` |
| a role's settings: registry values, Script units, staged files, the converge's scripts, Start's pins | `windows/roles/<role>.nix`; base is implicit |
| a role's apps, one `winget:`, `msstore:` or `manual:` name per line, each with a register row | `packages/winget/<role>.txt`, `packages/winget/host-cabin-win.txt` |
| what a list line can't say: unit id, description, pinned version, the winget id a unit's app is seen as (`claims`), how a manual app arrives | `windows/packages.nix` |
| each Script unit's PowerShell: Get, Test and Set | `windows/units/<id>.ps1` |
| a text file the render fills from the repo's data and stages like a document (the WSL clone's `.wslconfig`, `wsl.conf`, ssh stanza and facts) | `windows.role.<role>.generated.<path>`, written to `windows/build/<host>/<path>` |
| the build, committed: six documents, their undo documents, `manifest.json`, `inputs.json` | `windows/build/cabin-win/`, the undo documents in `undo/` |
| the font files the pins stage, each with its sha256 | `install/windows/fonts.lock` |

`flake.nix` evaluates each host file with `lib.evalModules` over the option set, every role file and `windows/packages.nix`, as `windowsConfigurations.<host>`.
`windows/lower.nix` turns the host's roles, their lists and its own settings into units, and `windows/render.nix` writes them out: a document holds the units of one phase and one scope, quoted YAML in which every string is a JSON string.
Nothing on the Arch side reads `windows/`.

The render refuses what it can't trust: two units with one id or one registry value, a held or claimed name no list has, a manual name nobody installs, a Start pin listed twice.
It also refuses a dependency on a document that runs later, and a file staged where the scripts or `dram` keep state.
`bin/check.sh` §19 says when the build is stale: it hashes every file `inputs.json` lists and lists the directories it read again, without Nix.
`nix flake check` compares the build with a fresh render.

### Roles

A Windows role carries Arch's role name: its apps are `packages/winget/<role>.txt`, and its settings, if any, `windows/roles/<role>.nix`.
The settings that exist because a PC dual-boots with Arch (the UTC clock, Fast Startup off, no automatic device encryption, no firmware-pushed installers) are cabin-win's own, in its host file.
A laptop's (hibernation on battery, a closed lid, sshd started by hand) are thermos' own, in `windows/hosts/thermos.nix` ([Windows](README.md#thermos)).

| Profile | Role on Windows | Native on Windows | In the WSL clone |
|---|---|---|---|
| every PC | base | privacy policies, the firewall, sshd, PowerShell 7, Windows Terminal, WireGuard, Proton Pass, the YubiKey tools, restic for backups | Arch's base userland |
| desktop | desktop | the Letterpress look, LibreWolf, Thunderbird with Proton Mail Bridge, Spotify, LocalSend, PowerToys, Notepad++, VLC, nomacs, SumatraPDF, Qalculate, WinDirStat, Monitorian for the monitors' brightness | none |
| gaming | gaming, creator | Steam, Battle.net, the Epic and Ubisoft launchers, the EA app, PrismLauncher, the Jagex Launcher, WowUp, Playnite as one library over them; OBS with its virtual camera and background removal, MediaInfo | none |
| work | office, college | LibreOffice, Zettlr, PDF Arranger, QPDF, calibre; KiCad, Octave, Typst, draw.io, Xournal++, Anki, Arduino CLI, Zotero, PuTTY, Rufus | Taskwarrior, zk, hledger, TeX Live, the HDL toolchains |
| coding | dev | VSCodium with Open Remote - SSH; Windows Sandbox, a throwaway desktop to try an installer in before it gets a register row; Bruno, Postman's swap, held on cabin-win for thermos | Arch's dev list: Podman, rustup, Go, Node LTS, npm, pnpm, uv, clang |
| homelab | sysadmin | Wireshark without Npcap, WireGuard, PuTTY, Rufus, WinSCP for SFTP and SCP, CrystalDiskInfo for the disks' SMART data | nmap, tcpdump, mtr, iperf3, kubectl, helm, k9s, kind, talosctl |
| re-lab (thermos) | re-lab | x64dbg, System Informer, ImHex, Zadig, PulseView; usbipd-win, held until its waiver ([D118](../../../decisions/log.md#d118)) | Ghidra, radare2, pwntools, flashrom, openocd |
| chat | chat | Mumble, Halloy, TeamSpeak 3, Vesktop | none |
| WSL clone | wsl | WSL itself, pinned; Microsoft's WSL policies; `.wslconfig`, the ssh stanza, the registered clone with its default user, the `dram-wsl-receive` task | the clone itself ([WSL](../wsl/README.md)) |

Never on Windows: the docker, builder, dump-kit, telephony and ml-cuda roles, and emulation ([decision log](../../../decisions/log.md#d62)).
Machine learning stays on cabin's Arch, where the GPU is.
git lives only in the clone: Git for Windows carries mingw-w64, whose committer of record is in China ([decision log](../../../decisions/log.md#d108)).
What each profile is for, on every OS: [Toolchain](../../toolchain/profiles/README.md).

## Change something, render, push

```sh
$EDITOR windows/hosts/cabin-win.nix             # or a role, a list, a unit
bin/render-windows.sh                           # Nix in the nixos/nix container on the Mac (about 5 s), or local Nix
git add -A windows packages install && git commit
bin/push-windows.sh cabin-win --apply           # the release to dram on the PC, then dram apply
```

- Add an app: its line in the role's list, its row in `packages/register.tsv`, then render.
  Every Windows host with that role installs it, unless the host's `hold` list names it; removing the line from `hold` installs it.
- Give a host a new role: its `packages/winget/<role>.txt`, then the role's name on the host's roles line, and `windows/roles/<role>.nix` if it has settings.
- Turn one role setting off on one host: `windows.role.<role>.registry.<id> = lib.mkForce null;` in the host file, and the same for `script`, `files` and `steps`; null leaves it unmanaged.
  A role's Start pins go with `windows.role.<role>.startPins = lib.mkForce [ ];`.
- A registry value is `{ description; key; name; type; data; }`, and its hive decides where it runs: `HKEY_LOCAL_MACHINE` in the machine documents, elevated; `HKEY_CURRENT_USER` in pj's.
  Its `undo` says what `dram forget` puts back: `delete`, the default under `\Policies\` (the value goes: not configured); `keep`, the default elsewhere (a protection that stays, or a value whose Windows default is not known); or `undo.data = "..."`, the value Windows ships.
- A Script unit is `{ description; elevated; }` plus `windows/units/<id>.ps1`: three functions run as the unit's script blocks, Test printing one bool, Windows PowerShell 5.1 and ASCII only.
  A unit with an inverse adds `Clear-DramUnit` and `'Clear'` to its ValidateSet; `dram forget` runs it ([dram.ps1](dram-ps1.md#the-way-back-out)).
  A unit that installs an app says `phase = "30"` and `package = "manual:<name>"`, so holding the name drops it.
  `dependsOn` may name a unit of a document that runs earlier.
- Pin an app to Start: an entry in the role's `startPins` list, `{ link = ''%ALLUSERSPROFILE%\Microsoft\Windows\Start Menu\Programs\<app>.lnk''; }` for a desktop app (`%APPDATA%` for a link in pj's own Start menu folder) or `{ aumid = "<PackageFamilyName>!App"; }` for a Store app.
  `Get-StartApps` on the PC lists the AUMIDs, and the links are the `.lnk` files under the two Start menu folders.
  The render joins every role's pins in the host's role order, base first, into the desktop role's `start-pins-json` value, one line of JSON ([Windows look](../../design/themes/windows-look.md#start)); the option's type refuses a link outside those folders or an AUMID not in `PackageFamilyName!App` form, and a pin must be one or the other.
- A font or the pointer: move `install/windows/fonts.pin` or `cursors.pin`; the render locks the fonts again before it renders, downloading them once into `~/.cache/dram/fonts`.
- A PowerShell module: a line in `install/windows/modules.pin` (the Gallery package's URL and sha256); the base role stages the `.nupkg` under `modules\`, and `look.ps1` expands it into `psmodules\` on the PC.
- A generated file is `windows.role.<role>.generated."<path>".text`: the render writes it into `windows/build/<host>/<path>` and the manifest stages it as a `render:` source, like a document; the repo files it is filled from go on `windows.inputs`, so `bin/check.sh` §19 sees them change.

## The build

Phases run in order, each phase's documents first, machine then user, then its scripts, then the look on the signed-in desktop (`apply-live.ps1`):

| Phase | Documents | Scripts |
|---|---|---|
| 00 debloat | none | `debloat.ps1`: `converge.ps1` runs it only with `-Debloat`; `dram apply` unless `-Phase` leaves 00 out |
| 10 system | `10-machine.winget`: policies, privacy, fonts and cursors for every account, the lock screen, the dual-boot and Windows Update settings, DNS, the Secure Boot opt-outs, no WCH driver, the boot guard, Windows Sandbox, the WSL features and policies | none |
| 20 user | `20-user.winget`: pj's look, pointer, sounds, Explorer, privacy, winget's settings, Game Bar's recording, prompt, keyboard, the clone's `.wslconfig` and ssh stanza | `account-picture.ps1` |
| 30 apps | `30-machine.winget` (winget, machine-wide, WSL among them), `30-user.winget` (the Store, VSCodium's Open Remote - SSH, the registered clone) | `icons.ps1`, `look.ps1` |
| 40 autostart | `40-machine.winget` (the case display's task, the sign-in task `\dram\apply-user`), `40-user.winget` (Zebar's Run entry, the clone's receive task) | `autostart.ps1` |

A machine document's units all run elevated and none writes HKCU; a user document runs in pj's own context, never as SYSTEM.
Beside a document whose registry values have an undo other than `keep`, `undo/<phase>-<scope>.winget` holds each of them flipped under its own id: `Ensure: Absent` for `delete`, the shipped data for `undo.data`.
No apply runs them; `dram forget` does, last phase first, and `dram rollback -Apply` runs the lines of the units the release before does not have.
There was a phase 50, for steps that need pj at the desktop; nothing used it, and it went on 2026-10-19 ([D205](../../../decisions/log.md#d205); BitLocker stays a hand step, [D75](../../../decisions/log.md#d75)).

## The manifest

`windows/build/<host>/manifest.json`, format 1, is the contract `converge.ps1` and `dram.ps1` apply and the pushers stage from:

```json
{ "format": 1, "host": "cabin-win", "release": "unstaged", "commit": "unstaged",
  "roles": ["desktop", "chat", "gaming", ...],
  "documents": [ { "file": "10-machine.winget", "phase": "10", "scope": "machine", "units": ["..."] } ],
  "scripts":   [ { "file": "look.ps1", "phase": "30", "args": [], "dryRun": "-DryRun", "when": "always" } ],
  "files":     [ { "path": "fonts/MonaspaceXenon-Regular.otf", "sha256": "...", "source": "pin:install/windows/fonts.pin#monaspace" },
                 { "path": "build/10-machine.winget", "sha256": "...", "source": "render:windows/build/cabin-win/10-machine.winget" } ],
  "byHand":    [ { "name": "manual:nvidia-app", "role": "host-cabin-win", "how": "..." } ],
  "unmanaged": [],
  "claims":    [ { "id": "Ubisoft.Connect", "unit": "ubisoft-connect" } ],
  "undo":      [ { "file": "undo/10-machine.winget", "phase": "10", "scope": "machine", "units": ["..."] } ] }
```

`files[].path` is relative to `C:\ProgramData\dram`, and `source` is `repo:<path>`, `render:<path>` or `pin:<pin file>#<line>`.
`undo[]` lists the undo documents as `documents[]` lists the documents, and `files[]` stages them under `build/undo/`; the key came on 2026-10-19 and is additive, so the format is still 1 (`converge.ps1` never reads it, and `dram.ps1` reads a manifest without it as a release with nothing to undo by document).
`claims[]` names the winget ids a Script unit's app is seen as (`windows.packages."manual:<name>".claims`), so the push lists them in `packages.tsv` and `dram harvest` counts them as declared.
The documents and the manifest live in `build\`, the scripts at the top; a document's or script's `file` is looked up in `build\` first.
One render is the whole setup: the documents, the unit scripts, the generated look and Zebar pack, the fonts, the cursors, the art, the seal and the files Arch shares, each by sha256.
`release` and `commit` are filled in when a build is staged (`git describe` and the commit), and say `unstaged` in the repo.
The push refuses what the PC would: an unknown phase or scope, a path outside `C:\ProgramData\dram`, into `dram`'s own records (`incoming`, `bin`, `build.previous`, `state.json`) or into a directory the scripts keep state in (`cache`, `case-display`, `icons`, `repo`, `start-tidy`, `state`), a file in neither the render nor `files[]`.
`tests/fixtures/cabin-win/manifest.json` is a small manifest in this shape for the push test.

`inputs.json` lists every repo file the render read with its sha256, and the directories it read whole.
Markdown files are never inputs and never staged, so a README under `windows/` or in a directory read whole (`packages/winget/`, `install/windows/letterpress/`) doesn't make the build stale: `windows/lib.nix` stages no Markdown, and `bin/render-windows.sh --check` skips it.

## Merging an older branch

The hand-written `common.winget` and `cabin.winget` that lived in `install/windows/` are gone; the first render held their 121 units exactly.
Port a branch that still edits them.
Its apps go in the lists, and out of `hold` if the host should install them at once.
Its settings go in a role or the host file, and a Script unit's PowerShell in `windows/units/`.
Render, then compare the branch's version of the old files with the build:

```sh
git show <branch>:install/windows/cabin.winget >/tmp/cabin.winget
git show <branch>:install/windows/common.winget >/tmp/common.winget
bin/winget-diff.rb /tmp/common.winget /tmp/cabin.winget --build cabin-win   # 0 differences, or what is missing
```

## DSC v3

The same documents can be written in DSC 3's form: `windows.schema = "0.3"` in a host file, rendered by `windows/render-dsc3.nix`.
winget runs such a document with its dscv3 processor, DSC 3.2.3 from the Store, which winget installed on cabin-win by itself the first time it needed it (2026-10-19); the resources come with DSC and winget, so nothing is fetched from PSGallery.
cabin-win stays on `"0.2"` until its v3 documents pass on the PC.

| 0.2 resource | DSC v3 resource | Properties |
|---|---|---|
| `PSDscResources/Registry` | `Microsoft.Windows/Registry` 1.0.0 | `keyPath`, `valueName`, `valueData` typed by the value's type (`DWord: 1`, `String: "..."`), `_exist: true` |
| `PSDscResources/Script` | `Microsoft.DSC.Transitional/WindowsPowerShellScript` 0.1.0 | `getScript`, `testScript`, `setScript`: the same calls of `units\<id>.ps1`, run by Windows PowerShell 5.1 |
| `Microsoft.WinGet.DSC/WinGetPackage` | `Microsoft.WinGet/Package` | `id`, `source`, and `version` when pinned; never `useLatest`, so a package is in state at any version, as before |

A unit keeps its id as its name and its description and elevation as `metadata`, so winget's output and `dram doctor` name it as before.
A `dependsOn` names a unit of the same document by its id, as winget's own export does.
The render stops on a Dword or Qword value whose data is not an unsigned integer.

Render a host the other way without touching its build, then compare and validate:

```sh
bin/render-windows.sh --schema 0.3 --out /tmp/v3 cabin-win   # /tmp/v3/cabin-win/; windows/build stays as it is
bin/winget-diff.rb --build cabin-win --v3 /tmp/v3/cabin-win    # 0 differences: the same units, keys, values, scripts and package ids
tests/windows-dsc3.sh                                          # both, then DSC's schemas
```

On 2026-10-19 the comparison held all 244 units of cabin-win's build, each in the document of the same name.
`tests/windows-dsc3.sh` validates each document against DSC's configuration document schema, kept in `tests/schemas/dsc/` with each file's sha256 in `schemas.pin`, and each unit's properties against its resource's schema at the versions cabin-win runs.
One rule of that schema is not kept: an instance name holds only letters, digits and spaces, and most unit ids have dashes.
winget's processor takes them (its own `winget configure export` writes `winget_glzr-io.zebar`), so the test counts them in a note instead of failing them.

On the PC the proof is read-only: `winget configure test -f <document> --accept-configuration-agreements --disable-interactivity` for each v3 document, once the 0.2 release of the same commit is applied, since both call the same `units\<id>.ps1`.
Every unit should be "in the described configuration state" except those `dram doctor` already reports drifted.
`dram doctor`'s patterns match the lines winget printed for a three-unit v3 probe on 2026-10-19 (the resource type and `[<id>]`, then the unit's state), so it would name a drifted unit as it does now.
`winget configure validate` exits 1 on a v3 document, with two lines per unit: no module was given, and the unit is not available publicly.

| Before the switch | Why |
|---|---|
| each v3 document passes `winget configure test` on cabin-win | the resources on the PC, the full hive names (`HKEY_LOCAL_MACHINE\`), and the units' Test under the v3 script resource: Windows PowerShell 5.1 (`powershell.exe`, where 0.2 runs the units in winget's PowerShell 7 host), each script with `$ErrorActionPreference = 'Stop'`, and exactly one bool from Test |
| the processor pinned | the Store's DSC package updates itself; the other way is `dsc.exe` from DSC's GitHub release, pinned by sha256 and passed with `--processor-path` |
| `bin/push-windows.sh` and `bin/check-register.py` read the v3 shape | `packages.tsv` takes a Script unit's `--id` only from a resource ending in `/Script`, and `bin/check.sh` §15 finds the package units by `- resource:` and `settings:`, where a v3 document says `- type:` and `properties:` |
| one apply of a phase with Script units in state | DSC 3.2.3's script resource sets without testing first (`implementsPretest`): whether winget tests each unit before it sets it is to be seen; Set is idempotent by rule, so the cost would be time, and a task restarted |

## When it breaks

| Symptom | Check | Fix |
|---|---|---|
| `install/windows/fonts.lock does not match install/windows/fonts.pin (...)` | `fonts.pin` moved and the lock still lists the old sums | `bin/render-windows.sh --lock` (the pinned downloads, once into `~/.cache/dram/fonts`), then render |
| `neither nix nor docker: render on Arch, or start Colima on the Mac` or `the nixos/nix container could not render (above; is Colima running?)` | `docker --context colima info` | `colima start`, then render; or render on Arch, where Nix is installed |
| `windows/hosts/<host>.nix:` followed by `- <message>` lines | an assertion of `windows/lower.nix` or `windows/default.nix`: two units with one id, a held or claimed name no list has, a manual name nobody installs, a file staged into a state directory, a dependency on a later document | fix the host or role file it names; each message lists the offending ids |
| `<host>: stale since <file> (changed|gone|new); bin/render-windows.sh <host>` from `--check` (`bin/check.sh` §19, the push) | an input of the build changed, left or arrived since the render | `bin/render-windows.sh <host>`, commit `windows/build/` |
| `windows/build/<host> has no windows/hosts/<host>.nix (remove it)` | the host file went, its build stayed | `git rm -r windows/build/<host>` |
| `windows/render-dsc3.nix: <id>: a Dword's data must be an unsigned integer up to 4294967295, not "..."` | the v3 render types a value's data, where 0.2 passes the string on | write the value's `data` in decimal in its role or host file |
| `attribute '<host>' missing` from the container's Nix | a new host file git does not track yet: the container is fed the tracked files only | `git add windows/hosts/<host>.nix` (and any new unit), then render |

## Not yet

- DSC 3's own resources instead of `PSDscResources`, which is archived upstream: the [DSC v3](#dsc-v3) emitter is built behind `windows.schema` and proven against the build and DSC's schema; the switch waits for the test on the PC and the processor's pin, then goes phase by phase, apps last.
  Until then each converge loads `PSDscResources` and `Microsoft.WinGet.DSC` from PSGallery.
- The autostart phase as data instead of `autostart.ps1`'s lists.
- The WSL clone's export task (`wsl-export-task`), once BitLocker covers the exports ([WSL](../wsl/README.md#rebuild)).
