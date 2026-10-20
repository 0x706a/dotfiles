# Operate from the Mac

[Platforms](../README.md) › [Windows](README.md) › Operate from the Mac

I run each Windows PC from the Mac: a change is rendered and committed there, pushed over the PC's OpenSSH, converged by `dram.ps1` on the PC, and read back one command at a time.
Nothing here needs anyone at the PC, a `~/.ssh/config` block or Nix on the PC.
This page holds every command; what each one does inside is on [Renderer](renderer.md), [dram.ps1](dram-ps1.md) and [Pushes](../../operations/releases/pushes.md).

| | |
|---|---|
| Code | `bin/render-windows.sh`, `bin/push-windows.sh`, `bin/win.sh`, `bin/push-host.sh --wsl`, `install/lib/windows-host.sh` |
| Runs on | the Mac, reaching cabin-win, and thermos after its reset |
| Needs | Colima for the render (Nix where it is installed, as on Arch); git, python3, curl and bsdtar for the push; the PC's OpenSSH with the Mac's key, which the install stick puts there ([Install a Windows PC](README.md#install-a-windows-pc)) |
| Decided in | [decision 0020](../../../decisions/0020-windows-from-the-flake.md); explicit pushes: [D64](../../../decisions/log.md#d64) |

## The loop

```sh
$EDITOR windows/hosts/cabin-win.nix                 # or a role, a list, a unit
bin/render-windows.sh                               # every host; bin/render-windows.sh thermos for one
git add -A windows packages install && git commit   # the release is the commit
bin/push-windows.sh cabin-win --apply --doctor      # received, converged, then the doctor's verdict
```

## Render

| Command | Does |
|---|---|
| `bin/render-windows.sh` | renders every host file of `windows/hosts/` into `windows/build/<host>/`, in a nixos/nix container under Colima, in seconds |
| `bin/render-windows.sh thermos` | one host |
| `bin/render-windows.sh --check` | no Nix: is each committed build current against the files it read (what `bin/check.sh` §19 and every push run first) |
| `bin/render-windows.sh --lock` | writes `install/windows/fonts.lock` again from the pinned font downloads |

The container reads the tracked files only, so a new host file or unit is rendered once git knows it: `git add` it first.

## Push and converge

| Command | Does |
|---|---|
| `bin/push-windows.sh <host> --dry-run` | stages the release in `C:\ProgramData\dram\incoming` and checks it there (`dram receive -DryRun`: every sha256, every script parsed); nothing switches |
| `bin/push-windows.sh <host>` | received: `C:\ProgramData\dram` switches to this commit; nothing is applied yet |
| `bin/push-windows.sh <host> --apply` | received and converged: `dram apply`, phases 00 to 40 |
| `bin/push-windows.sh <host> --apply --doctor` | then `dram doctor -Brief`, exit 1 on drift |
| `bin/push-windows.sh <host> --apply --dry-run` | received, then `winget configure test` and each script's `-DryRun`: what a converge would change |
| `bin/push-windows.sh <host> --phase 10,30` | `dram apply -Phase 10,30`, by number or name: a partial apply, which `dram status` reports until the other phases have run for the release too |
| `bin/push-windows.sh <host> --to pj@<address>` | another address than the host file's `address` |
| `bin/push-windows.sh <host> --force` | a push the PC's channel (`stable`) or its computer name would refuse |

The push needs a clean tree and a current render, and sends only the files whose sha256 changed.
`DRAM_WIN_SSH` puts ssh and scp options in front of the push's own, such as `-i <key>`; a port goes as `-o Port=<n>`, since scp reads `-p` as "keep the times".
`NO_COLOR=1` gives plain output; a pipe gets it anyway.

## One command on the PC

`bin/win.sh <host> <command...>` runs one cmd.exe line on the PC, connected as the push connects: the address from the host file, the host key under `HostKeyAlias <host>`, a connection of its own.

| Command | Does |
|---|---|
| `bin/win.sh cabin-win dram status` | the live release, its last apply, a pending restart, what the last doctor saw |
| `bin/win.sh cabin-win dram doctor` | the drift report, about 2 minutes; `-Brief` prints the warnings only, `-Json` one object |
| `bin/win.sh cabin-win dram version -Json` | version, build, commit, channel, Windows' build |
| `bin/win.sh cabin-win dram harvest` | installed packages no document declares, as `winget:<id>` lines to paste into a list |
| `bin/win.sh cabin-win dram upgrade -DryRun` | what `winget upgrade` would move with the declared pins set; without `-DryRun` it upgrades, then runs the doctor |
| `bin/win.sh cabin-win dram tidy -DryRun` | the stray files at the top of `C:\ProgramData\dram` and the logs over 1 MB; without `-DryRun` it removes and trims them |
| `bin/win.sh cabin-win dram rollback` | the release before: its plan, the uninstall lines (printed, never run), the units only the live release declares, the way back |
| `bin/win.sh cabin-win dram rollback -Apply -DryRun` | going back on the PC: those units undone, then the release before live and applied when its files are all there; without `-DryRun` it does it |
| `bin/win.sh cabin-win dram apply -IfStale` | nothing, at once, on a PC that is current; what the sign-in task `\dram\apply-user` runs |
| `bin/win.sh cabin-win dram forget -DryRun` | every step of taking `dram` off the PC; without `-DryRun` it goes (the apps stay); the Mac's half is `bin/forget-host.sh --windows <host>` |
| `bin/win.sh cabin-win dram channel` | `stable` or `main`; `dram channel stable` takes tagged releases only |

`dram` is on the PC's machine PATH (`C:\ProgramData\dram\bin\dram.cmd`).
A cmd.exe line knows no `;`, so each call is one command; on the Mac, a Windows path goes in single quotes, or bash eats its backslashes.

## Logs on the PC

| File in `C:\ProgramData\dram` | Written by |
|---|---|
| `dram.log` | each receive and apply, one line each with its exit code, and why the sign-in task applied or skipped; its last 500 lines once it passes 1 MB |
| `configure-<document>.log` | the last apply's `winget configure` of that document, such as `configure-10-machine.log`: winget's own words for a unit that failed |
| `doctor-<document>.log` | the last doctor's `winget configure test` of it |
| `undo-<document>.log` | the last `dram rollback -Apply` or `dram forget` run of that undo document |
| `debloat.log`, `autostart.log`, `autostart-report.csv`, `look.log` | the phase scripts |
| `apply-live.log` | the desktop step after an apply |
| `upgrade.log` | `dram upgrade` |
| `sshd-restart.log` | sshd's restart after the unit `sshd-keys-only` changed its config |
| `boot-guard.log`, `case-display.log` | cabin-win's two SYSTEM tasks |

Outside it: `C:\Windows\Setup\Scripts\dram-windows\firstlogon.log`, the first sign-in's record, and `C:\Windows\System32\LogFiles\Firewall\pfirewall.log`, what the firewall blocked.

```sh
bin/win.sh cabin-win type 'C:\ProgramData\dram\dram.log'
bin/win.sh cabin-win powershell -NoProfile -Command Get-Content 'C:\ProgramData\dram\configure-30-machine.log' -Tail 40
bin/win.sh cabin-win dir 'C:\ProgramData\dram\*.log'
```

## The WSL clone's bundle

Each push that switched the release also stages the clone's bundle on its PC: `C:\ProgramData\dram\dotfiles.bundle`, with `wsl.ps1`, `wslconfig` and `wsl.conf` from the same commit, through `bin/push-host.sh --wsl`.
In the clone, `dram update` takes it ([WSL](../wsl/README.md)).
By hand: `bin/push-host.sh --wsl cabin-wsl pj@cabin`, or `bin/push-host.sh --wsl thermos-wsl pj@thermos`.

## thermos

sshd starts by hand on the laptop ([D60](../../../decisions/log.md#d60), [D189](../../../decisions/log.md#d189)): after a restart, `Start-Service sshd` in Terminal (Admin) there, then push as above.
Its address is its name, `thermos`, until it has a reservation on the LAN.

## When it breaks

| Symptom | Fix |
|---|---|
| `ssh to pj@cabin as cabin-win failed` | Windows is off, booted into Arch, or its sshd is stopped (on thermos: `Start-Service sshd`) |
| `Host key verification failed` after a reinstall | the PC has a new host key: `ssh-keygen -R cabin-win` drops the old one, kept under the alias, and the next push records the new one |
| `uncommitted changes: commit first` | commit, then push: the release is the commit |
| `the render is stale` | `bin/render-windows.sh`, commit, push again |
| `attribute '<host>' missing` from the render | git does not track the host file yet: `git add windows/hosts/<host>.nix`, render again |
| `dram apply exited nonzero` | `bin/win.sh <host> dram doctor` names the unit out of its state; that document's `configure-*.log` holds winget's words |
