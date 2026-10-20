# WSL

[Platforms](../README.md) › WSL

Arch runs inside WSL 2 on each Windows PC, converged from this repo like any Arch host: the same package lists and register, `dram apply`, Home Manager, releases, channels and rollback.
It is where Windows does its coding and homelab work, and the terminal half of work and college.
VSCodium runs natively on Windows and edits inside the clone; git, the toolchains, npm, rootless Podman and kind live in the clone, and so do the notes, the journal and the coursework, since git does.

| | |
|---|---|
| Code | `modules/hosts/cabin-wsl.nix`, `modules/hosts/thermos-wsl.nix`, `system/wsl-setup.sh`, `system/wsl/`, `packages/wsl-skip.tsv`, `inventory/cabin-wsl/`, `inventory/thermos-wsl/`; the Windows side: `windows/roles/wsl.nix`, `windows/units/wsl-*.ps1`, `packages/winget/wsl.txt`, `install/windows/wslconfig`, `install/windows/wsl-image.pin`, `bin/pin-wsl-image.sh`, `install/windows/dram-windows/wsl.ps1` |
| Runs on | cabin-win as cabin-wsl; thermos as thermos-wsl, after thermos' reset |
| Needs | WSL 2 (the `wsl` role's pinned winget package) with the official Arch image (pinned in `install/windows/wsl-image.pin`), Windows' OpenSSH Authentication Agent; tested on cabin-win 2026-10-12 |
| Decided in | [decision 0021](../../../decisions/0021-wsl-clone.md) |

| Host | Windows PC | Roles | Disk | Address, for pushes |
|---|---|---|---|---|
| `cabin-wsl` | cabin-win | dev, sysadmin, office, college | `C:\WSL\cabin-wsl`, capped at 128 GB; its sparse flag reported by `wsl-distro-present`, not set | `cabin`, Windows' OpenSSH as `cabin-win` |
| `thermos-wsl` | thermos | dev, sysadmin, re-lab, office, college | `C:\WSL\thermos-wsl`, capped at 96 GB | none yet: no LAN reservation, so stage by hand |

The host files set `form = "wsl"`, `gpu = "none"` and a `wsl` block.
The Windows side is the `wsl` role of the PC's build ([Renderer](../windows/renderer.md)): WSL itself as a pinned winget package, Microsoft's WSL policies, and five units that hold the clone's steady state (the Windows features, `.wslconfig`, the ssh stanza VSCodium uses, the registered distro with its default user, the task that pulls staged bundles), rendered from the clone's host file and `install/windows/wslconfig` into `windows/build/<pc>/wsl/`.
What a unit cannot do, typing the user's password, stays `install/windows/dram-windows/wsl.ps1`, the first build.
Each clone's record is its README: [cabin-wsl](../../../inventory/cabin-wsl/README.md), [thermos-wsl](../../../inventory/thermos-wsl/README.md).

## What the clone is not

It is the user layer (`modules/`) and the command-line roles' packages, on the official Arch image, which is monthly, reproducible and signed.
It is never the system layer:

- no kernel, initramfs, boot chain, Secure Boot or snapshots: Microsoft's kernel boots the VM, `wsl --update` on Windows updates it, and `wsl --export` is the whole-system copy;
- no Hyprland, greeter, audio, power or Bluetooth: the GUI apps are Windows', and WSLg is off ([decision log](../../../decisions/log.md#d80));
- no firewall or network manager: Windows' firewall and the Hyper-V firewall filter the clone, WSL answers DNS, and mirrored networking shares 127.0.0.1 and Windows' VPNs;
- no GPU driver: the GPU is Windows', and CUDA, if ever wanted, would come from Windows' `libcuda`;
- no gaming, emulation, creator, recording or builder role, and no `[dram]` repo;
- not always on: it stops when idle, so its timers run only while it runs;
- not private from Windows: an administrator on Windows is root of the VM, every fixed drive is mounted read-write as pj and the clone can run Windows programs as pj (interop stays on for the agent bridge; `appendWindowsPath=false` keeps them off PATH);
- not encrypted: the VHDX is plaintext until BitLocker is on C: (planned for Windows), so any OS booted on the PC, Arch included, can read the vault, the journal and the ledger inside it.

What its roles would install but the clone leaves out is `packages/wsl-skip.tsv`, one reason per name; `packages/metal.txt` and the hardware lists never reach it.
`bin/check.sh` §21 fails a clone whose plan holds a hardware or `[dram]` package, or a skip row without a reason.

## What it holds

Arch's own role lists, so the same packages as on cabin, and `base.txt` and the shell (`modules/shell.nix`, `modules/cli.nix`) as everywhere.

| Profile (role) | In the clone | Native on Windows (`packages/winget/`) |
|---|---|---|
| coding (dev) | git, neovim, tmux, rootless Podman, distrobox, rustup, Go, Node LTS with npm and pnpm, clang, cmake, uv, just, github-cli, opencode; lazygit, delta, direnv | VSCodium, Windows Sandbox; Bruno on thermos |
| homelab (sysadmin) | nmap with ncat, tcpdump, tshark and dumpcap, mtr, iperf3, dig, arp-scan, freeipmi, sshs; kubectl, helm, k9s, kind, talosctl, opentofu, ansible, sops | Wireshark without Npcap (its sshdump captures in the clone), WireGuard, PuTTY, Rufus, WinSCP, CrystalDiskInfo |
| work and finance (office) | Taskwarrior, vit, Timewarrior, zk, marksman, hledger with its UI and web front ends, qpdf, img2pdf; `office-init` | LibreOffice, Zettlr, PDF Arranger, calibre, hledger; printing and scanning |
| work (college) | TeX Live and biber, Typst, Octave (`octave-cli`), gnuplot, ngspice, Verilator, Icarus Verilog, Yosys, prjtrellis, openFPGALoader, arduino-cli, PlatformIO, avr-gcc, avrdude | KiCad, Octave's GUI, draw.io, Xournal++, Anki, Arduino CLI |
| re-lab (thermos-wsl only) | Ghidra headless, radare2, gdb with pwndbg, pwntools, binwalk, yara, flashrom, openocd, sigrok-cli | x64dbg, System Informer, usbipd-win |

Arch keeps the rest: the session and every GUI while WSLg is off, gaming, emulation, creator, recording, dump-kit (the optical drives), telephony (the Yate lab), ml (cabin's GPU), Docker (rootless Podman here, [decision log](../../../decisions/log.md#d54)), the VM kit and the `[dram]` packages.
A board, programmer or analyzer reaches the clone only through `usbipd attach --wsl`, which waits on a waiver for usbipd-win ([decision log](../../../decisions/log.md#d118)); until then flashing is Windows' (Arduino CLI) or Arch's, and GTKWave's waves open on Arch.

## Create

Before: Windows' OpenSSH answers the Mac with the Mac's key, as `install/windows/apply-windows.sh` connects with `HostKeyAlias cabin-win`, and the PC's host file plays the `wsl` role and names the clone (`windows.wsl.clone = "cabin-wsl"` in `windows/hosts/cabin-win.nix`).
On thermos, its reset comes first ([Windows](../windows/README.md#thermos)).

1. The Mac stages the clone's files on the Windows PC, from a clean tree: the PC's release, whose `wsl` role carries `wsl.ps1`, the filled `.wslconfig`, `wsl.conf`, the ssh stanza and the image pin, and the clone's bundle.

   ```sh
   bin/push-windows.sh cabin-win
   bin/push-host.sh --wsl cabin-wsl pj@cabin master
   ```

   `C:\ProgramData\dram` then holds `dotfiles.bundle` (the repo), `wsl.ps1`, `wslconfig`, `wsl.conf` and `wsl\` (the role's rendered files).
   A release (`bin/release.sh`) stages the bundle for every WSL host with an address, when its PC runs Windows.

2. `dram apply` on Windows, as any release: the `wsl` role turns Virtual Machine Platform on (a restart if it was off), writes the WSL policies, `.wslconfig` and the ssh stanza, and installs the pinned WSL.
   `wsl-distro-present` reports that the clone is not registered and names the next step; `wsl-receive-task` waits for it.

3. Windows builds the clone, once, in Terminal (Admin), signed in as pj:

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\ProgramData\dram\wsl.ps1 -Machine cabin -DryRun
   powershell -ExecutionPolicy Bypass -File C:\ProgramData\dram\wsl.ps1 -Machine cabin
   ```

   It checks `.wslconfig` first (comments aside), since `defaultVhdSize` caps only a new disk, and exits 3 when WSL was missing and Windows needs a restart.
   It sets the OpenSSH Authentication Agent to Automatic, downloads the pinned Arch image into `C:\ProgramData\dram\cache\wsl`, refuses it unless its sha256 is the pin's, and runs `wsl --install --from-file <it> --name cabin-wsl --location C:\WSL\cabin-wsl --no-launch`; without the pin it falls back to `wsl --install archlinux`, with a warning.
   The root pass fills the keyring, runs `pacman -Syu git sudo`, puts pj in wheel with the password you type, turns on linger, writes `/etc/wsl.conf` with the distro's name and locks root's password; the distro restarts, and `wsl --manage` sets pj as the registry's default user.
   The disk is not made sparse: WSL 2.5.6 put `wsl --manage --set-sparse` behind `--allow-unsafe`, which neither `wsl.ps1` nor a converge passes, so `wsl-distro-present` reports the flag only ([D179](../../../decisions/log.md#d179)).
   Then, as pj, it clones the repo from the bundle and runs `install/bootstrap.sh --yes`, of which WSL runs phases 1 (`dram apply`) and 3 (Nix and Home Manager) only.
   The clone checks out the newest release that knows the host, else `master` on channel main.

4. Open it (`wsl -d cabin-wsl`, or its Windows Terminal profile, which takes the Letterpress defaults) and run `dram doctor`.
   Its wsl section checks the clone; the boot, network and firewall checks say they don't apply.
   `dram apply` on Windows again: `wsl-distro-present` now holds the default user and reports whether the disk is sparse, and `wsl-receive-task` installs the task.

5. The YubiKey through Windows' agent, the default ([decision log](../../../decisions/log.md#d79)):
   - on Windows, with the key plugged in, `ssh-add -K` loads its resident SSH key into Windows' agent, asking for its FIDO2 PIN;
   - in the clone, put the public half of the key you carry where ssh and git find it in the agent: `grep ' yubikey:primary$' ~/git/dotfiles/keys/ssh.pub | cut -d' ' -f1,2 > ~/.ssh/id_ed25519_sk.pub`;
   - `ssh-add -L` lists it, and an ssh login or a signed commit asks for one touch in the Windows Hello dialog.

   On demand instead, once usbipd-win is waived: `usbipd bind --busid <id>` once as administrator, then `usbipd attach --wsl --busid <id>`.
   The key is then the clone's alone until detached, and `dram yubikey ssh` copies its handles as on Arch.

6. VSCodium on Windows reaches the clone's sshd on `127.0.0.1:2222`: loopback only, keys only, a touch per login (`system/wsl/sshd.conf`).
   WSL stops a distro about 15 s after its last `wsl.exe` session ends, and an ssh session doesn't count, so the connection goes through `wsl.exe`, which starts the clone and keeps it up while VSCodium is connected; `ncat` comes with nmap, in the sysadmin role.
   The `wsl-ssh-config` unit keeps this stanza in Windows' `%UserProfile%\.ssh\config`, between marker lines it replaces whole; the rest of the file is yours:

   ```
   # >>> dram wsl cabin-wsl
   Host cabin-wsl
       HostName 127.0.0.1
       Port 2222
       User pj
       HostKeyAlias cabin-wsl
       ProxyCommand C:\Windows\System32\wsl.exe -d cabin-wsl -- ncat 127.0.0.1 2222
   # <<< dram wsl cabin-wsl
   ```

   Then Remote Explorer, SSH, `cabin-wsl`: Open Remote - SSH, not Open Remote - WSL, which is stale and has an open shell-injection report ([decision log](../../../decisions/log.md#d55)).
   Without the ProxyCommand line it connects straight to `127.0.0.1:2222`, since mirrored networking shares loopback, but only while a terminal keeps the clone running.
   `[general] instanceIdleTimeout=-1` in `.wslconfig` would keep the clone running forever instead; it isn't set.

## Update

- The Mac: a release stages the bundle for `cabin-wsl` when cabin runs Windows.
  When cabin runs Arch, Arch's host key answers instead of `cabin-win`'s, so the push is a warning and the clone catches up at the next one.
  By hand: `bin/push-host.sh --wsl cabin-wsl pj@cabin`.
- Windows: the task `dram-wsl-receive` (the `wsl-receive-task` unit) runs `dram receive` in the clone two minutes after sign-in, through a hidden console so no window opens over a game, and never at a fixed time of day, when the clone's VM would boot in the middle of one, so the checkout holds every staged release and `dram doctor` there shows the newest tag; the clone starts for it and stops again when idle.
  `dram update` stays yours: it asks for the password.
- The clone: `dram update` receives a newer staged bundle first (`dram receive`), then runs as on Arch: the channel's target, the keyring, the cache, `pacman -Syu`, `dram switch`, `dram doctor --brief`.
  Instead of asking to reboot, it asks to restart the distro after `/etc/wsl.conf` changed: from Windows, `wsl.exe --terminate cabin-wsl`, then open it again.
- Windows' side is the `wsl` role's, so `dram apply` on Windows: `.wslconfig` when its settings differ (no unit shuts WSL down for it: WSL's VM stops by itself a minute after its last distribution and reads it at its next start), WSL's version when `windows/packages.nix` moves the pin (never `wsl --update` by hand: it would leave the pin), the default user, the ssh stanza, the task.
  The image pin moves with `bin/pin-wsl-image.sh <version>` on the Mac, which verifies the image's Sigstore signature; it matters only for the next build.
  `wsl.ps1` is for a rebuild.

## Test

In a new clone, after the steps above:

| What | Check |
|---|---|
| the clone | `dram doctor`: the wsl section clean, the agent lines once the key is loaded |
| containers | `podman run --rm docker.io/library/hello-world`: rootless, no daemon |
| Kubernetes | `KIND_EXPERIMENTAL_PROVIDER=podman systemd-run --scope --user -p Delegate=yes kind create cluster`, then `kubectl get nodes` and `kind delete cluster`: kind, not k3s, in the clone ([decision log](../../../decisions/log.md#d56)) |
| Node | `npm` and `pnpm` in a project |
| work | `office-init` makes the vault and the journal as git repos; `task add test`, then `task 1 edit` opens vim; `zk init` once in `~/documents/vault`, then `zk new` |
| finance | `hledger -f ~/documents/finance/main.journal balance`; `hledger-web --serve -f` with the same journal, then `http://127.0.0.1:5000` in Windows' browser |
| college | `latexmk -pdf` and `typst compile` on a report, `octave-cli --eval 'disp(pi)'`, `iverilog` and `verilator --lint-only` on a module, `arduino-cli version`, `pio --version` |
| capture | `sudo tshark -D` lists the interfaces, and `tshark -r` reads a capture; capturing wants root or the `wireshark` group, as on Arch |
| signing | `git commit -S` in a scratch repo takes one touch, and `git log --show-signature` verifies it on Arch |
| the editor | VSCodium, Open Remote - SSH, `cabin-wsl` |
| updates | `dram update` from a pushed bundle; `Get-ScheduledTask dram-wsl-receive` on Windows shows the task that receives it |
| the Windows side | `dram doctor` on Windows (the `wsl` role's units); `wsl --manage cabin-wsl` is only ever run by the units or `wsl.ps1` |
| a rebuild | `wsl --unregister cabin-wsl`, then the steps above, in under an hour |

cabin-wsl was converged on 2026-10-12, its roles' tools answered, and it took a release through a staged bundle.
The YubiKey lines wait for `ssh-add -K` on Windows.

## Rebuild

The VHDX is disposable: what isn't in this repo or pushed somewhere else is lost.
Before a risky change, `wsl --terminate cabin-wsl`, then `wsl --export cabin-wsl C:\WSL\exports\cabin-wsl-<date>.tar.xz --format tar.xz` makes a whole-system copy, on C:'s space; the export is consistent only with the distro stopped.
Then `wsl --unregister cabin-wsl` deletes the VHDX, and steps 1 to 6 build it again; `wsl --import cabin-wsl C:\WSL\cabin-wsl <export>` restores a copy instead.

Planned, not built ([D181](../../../decisions/log.md#d181)): a `wsl-export-task` unit of the `wsl` role, the task `dram-wsl-export` monthly at 03:00, which skips while the clone runs, terminates it, exports it as above and keeps the two newest files.
The export carries `/etc/shadow` and, once backups run in the clone, the borg passphrase, so `C:\WSL\exports` needs BitLocker as much as the VHDX does; the task waits for it.
The data-level copy is the clone's own borgmatic, as on metal, once the NAS exists ([decision 0014](../../../decisions/0014-backups-paused-until-nas.md)): a weekly Windows task would wake the clone for it.

## When something is wrong

| Symptom | Check | Fix |
|---|---|---|
| `dram`: "this is WSL, but modules/hosts/cabin.nix is a metal host" | `uname -n`, `cat /etc/wsl.conf` | the distro runs under Windows' name: `sudo bash ~/git/dotfiles/system/wsl-setup.sh` (or `wsl.ps1`), then `wsl.exe --terminate cabin-wsl` |
| ssh or git: no key, "agent refused" | `systemctl --user status wsl2-ssh-agent`, `ssh-add -L`, `echo $SSH_AUTH_SOCK` | on Windows, `Get-Service ssh-agent` running and `ssh-add -K`; in the clone, a new login shell |
| VSCodium can't connect | `ss -tlnp` shows `127.0.0.1:2222`; `.wslconfig` says `networkingMode=mirrored`; `%UserProfile%\.ssh\config` has the stanza | `sudo bash ~/git/dotfiles/system/wsl-setup.sh`; `dram apply` on Windows (`wsl-config`, `wsl-ssh-config`) |
| `dram apply` on Windows: `wsl-distro-present` says "pending" | `wsl --list --running` names a distribution | close its terminals and VSCodium, `wsl --terminate cabin-wsl`, `dram apply` again |
| `dram apply` on Windows: `wsl-distro-present` says the clone is not registered | `wsl --list` | the first build: `wsl.ps1 -Machine cabin` (step 3) |
| WSL offers an update, or `wsl --version` is not the pin's | `winget list --id Microsoft.WSL` | move the pin in `windows/packages.nix`, render, push, `dram apply`; never `wsl --update` by hand |
| `dram doctor` in the clone: root has a usable password | `passwd -S root` says `P` | `sudo passwd -l root` (`wsl-setup.sh` does it at the next `dram apply`) |
| rootless Podman: "newuidmap: could not set caps", or "/ is not a shared mount" | `getcap /usr/bin/newuidmap`, `findmnt -no PROPAGATION /` | `sudo bash ~/git/dotfiles/system/wsl-setup.sh` |
| the disk fills | `df -h /`: the size is the cap | `podman system prune`, `dram update --clean`; a bigger cap: `wsl --manage cabin-wsl --resize <size>` (WSL 2.5 and later) |
| a push from the Mac fails | is the PC in Windows, with its OpenSSH up? | nothing to undo: push again later |

## Status

As of 2026-10-19: cabin-wsl is converged and follows releases through staged bundles; cabin-win's build carries the `wsl` role, and its first `dram apply` with it (the policies, `.wslconfig`, the ssh stanza, the default user, the receive task) is the next live step.
thermos-wsl waits for thermos' reset.
The `system/` files the clone installs are described in [system/wsl/README.md](../../../system/wsl/README.md).
