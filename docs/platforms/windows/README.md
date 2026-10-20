# Windows

[Platforms](../README.md) › Windows

Windows 11 runs on two PCs: cabin-win, alone on cabin's 1 TB SATA SSD beside Arch, and thermos, the travel laptop.
Each PC is declared in the flake like an Arch host: a host file names its roles, the roles carry the settings, and the `packages/winget/` lists carry the apps.
The flake renders that into a committed build, and `dram.ps1` on the PC applies it.
Arch owns the boot order: Windows boots from its own firmware entry and puts rEFInd back in front when its updates move it.

| Branch | What it does | Code | Copy alone |
|---|---|---|---|
| [Renderer](renderer.md) | turns a Windows host file, its roles and lists into winget configuration documents and a manifest of every file the PC needs | `windows/`, `bin/render-windows.sh`, `packages/winget/` | yes, with Nix and your own host file ([windows/README.md](../../../windows/README.md)) |
| [dram.ps1](dram-ps1.md) | `dram` on the PC: receives a release, applies it phase by phase, reports drift, rolls back | `install/windows/dram-windows/dram.ps1`, `converge.ps1`, `apply-live.ps1`, `install/windows/apply-windows.sh` | yes, with a build in the manifest's format ([install/windows/dram-windows/README.md](../../../install/windows/dram-windows/README.md)) |
| [Operate from the Mac](operate.md) | every command that renders, pushes, converges and reads a PC from the Mac, and where its logs are | `bin/render-windows.sh`, `bin/push-windows.sh`, `bin/win.sh` | no: a page of this repo's own commands |
| [Debloat and autostart](debloat.md) | removes the declared bloat and switches off whatever starts by itself unless it is declared | `install/windows/dram-windows/debloat.ps1`, `autostart.ps1`, the base role's privacy policies | yes, after editing its lists |
| [Boot guard](boot-guard.md) | keeps rEFInd first in the firmware's boot order, gives Windows its own ESP, keeps Windows away from Secure Boot and the firmware | `install/windows/dram-windows/boot-guard.ps1`, `own-esp.ps1`, `system/windows-esp-retire.sh` | only on a PC that dual-boots with rEFInd |
| Case display | drives cabin's case temperature panel from Arch and from Windows | `pkgbuilds/dram-case-display/`, `install/windows/dram-windows/case-display.ps1` | its page: [pkgbuilds/dram-case-display/README.md](../../../pkgbuilds/dram-case-display/README.md) |

## How the branches fit

I edit a host file, a role or a list on the Mac, run `bin/render-windows.sh`, and commit the build in `windows/build/<host>/`.
`bin/push-windows.sh <host> --apply` stages the release in `C:\ProgramData\dram` over Windows' OpenSSH, and `dram.ps1` there checks every file's sha256, switches to the release and converges.
The converge runs in phases: debloat, the machine's settings, the user's settings, the apps, what starts by itself.
The boot guard and the case display are Script units of cabin-win's host file: SYSTEM tasks the converge installs, which run at every start.
Why Windows comes from the flake at all: [decision 0020](../../../decisions/0020-windows-from-the-flake.md).

## The PCs

| PC | Hardware | Roles | State (2026-10-19) |
|---|---|---|---|
| cabin-win | cabin's Crucial MX500 1 TB; Windows 11 Pro, activated, version 26H2 | desktop, chat, gaming, creator, office, college, dev, sysadmin, wsl | converged from the flake after a restart; `dram doctor` all clear |
| thermos | Lenovo ThinkPad L14 Gen 1 AMD: Ryzen 5 PRO 4650U, 32 GB, a 512 GB NVMe; Windows 11 Pro 25H2 | desktop, chat, office, college, dev, sysadmin, re-lab, wsl | rendered (`windows/build/thermos/`), pushed nowhere: its reset is planned |

The Arch clone in WSL 2 on each PC is the [WSL](../wsl/README.md) division.
How `dram` on Windows differs from Arch's: [dram.ps1](dram-ps1.md#on-windows).
cabin-win types in US and Russian, toggled with Left Alt+Shift, as on Arch.

## Install a Windows PC

The answer file `install/windows/autounattend.xml` and the first-logon script `install/windows/dram-windows/firstlogon.ps1` install Windows 11 with the settings Arch needs beside it, and open Windows' OpenSSH to the Mac, keys only, so the first converge needs nobody at the PC.
`tests/windows-vm.sh` installs the same ISO with them in a VM on cabin first, in about half an hour, and again after every new ISO; with `--converge` it goes on to push cabin-win's release into the VM and read its doctor ([tests](../../../tests/README.md)):

```sh
sudo install -d -o pj -g pj /data/vm/dram-tests          # once
bash ~/git/dotfiles/tests/windows-vm.sh --iso /run/media/pj/iodd-st400/_pc/_win11.iso
bash ~/git/dotfiles/tests/windows-vm.sh --iso /run/media/pj/iodd-st400/_pc/_win11.iso --converge
```

Windows Setup must see only its own disk.
Given another disk's ESP, it puts its boot files there instead of making its own; on cabin that was Arch's, so a later Arch reinstall would leave Windows unbootable, and Windows' servicing wrote into Arch's boot partition.
Power off, then:

1. Disconnect every other disk: on cabin, the 2 TB 870 EVO's SATA cable, and both NVMe disks, by disabling their M.2 slots in the firmware or by taking them out.
   Note which slot each was in: the 990 PRO in the CPU's slot, the 990 EVO Plus in the chipset's.
2. Put the ISO on the iODD: `_pc/_win11.iso`, the Media Creation Tool build of 2026-10-10, SHA-256 `9dac63708975d0a063d4444fe20583ce493f2a43c6c69ec1873fbe817e7d0435`.
   Its boot loaders are signed by Microsoft Windows Production PCA 2011, which is in cabin's db, so Secure Boot stays on.
3. Make the stick, a removable FAT32 USB stick: `autounattend.xml` at its root, the `dram-windows` folder beside it, and in that folder the Mac's public key as `authorized_keys` and the unit that makes sshd take keys only:

   ```sh
   S=/run/media/pj/<stick>                       # the stick's mount point (/Volumes/<stick> on the Mac)
   cp ~/git/dotfiles/install/windows/autounattend.xml "$S/"
   cp -R ~/git/dotfiles/install/windows/dram-windows "$S/"
   mkdir -p "$S/dram-windows/units"
   cp ~/git/dotfiles/windows/units/sshd-keys-only.ps1 "$S/dram-windows/units/"
   cp <the Mac's ~/.ssh/id_ed25519.pub> "$S/dram-windows/authorized_keys"
   ```

   Setup reads an answer file only from a removable drive, and the iODD reports itself as a fixed disk: on 2026-10-11 Setup ignored the copy there and ran the plain, interactive install.
   Without the stick nothing is lost, because the first converge applies the same settings; OpenSSH is then opened by hand (step 12).
4. F11 at power-on, the iODD's UEFI CD entry, then a key at "Press any key to boot from CD or DVD".
5. On the product key page choose "I don't have a product key", then the edition this PC was activated with; its digital license activates it again.
6. On the disk page pick the drive that is only "Unallocated Space": on cabin, 931.5 GB, the MX500.
   The iODD's own SSD is the same size and lists its partitions: never that one.
7. The rest runs by itself: the name CABIN-WIN, US Eastern time, the local administrator pj with no password yet, the privacy page answered "off".
   One automatic sign-in runs `firstlogon.ps1`: Fast Startup and hibernation off, the hardware clock read as UTC (Arch keeps it so), no automatic device encryption, privacy defaults, and Steam and Proton Pass through winget.
   Then the Mac's way in: Windows' OpenSSH Server, sshd and ssh-agent started at every boot, the stick's key in `C:\ProgramData\ssh\administrators_authorized_keys` for SYSTEM and Administrators only, the network Private, and sshd taking keys only through the base role's own unit `sshd-keys-only`, so the first converge finds it in its state.
   Its window closes by itself, and its log is `C:\Windows\Setup\Scripts\dram-windows\firstlogon.log`; without a network it says which steps to run again later, as administrator from the same folder.
8. Sign out and in: Windows makes pj set a password; the first push comes after it.
   The NVIDIA driver comes through Windows Update, and the NVIDIA App, which winget doesn't carry, from nvidia.com if wanted.
9. Take the stick out: any Windows ISO booted beside it would follow the answer file.
10. Power off, put the NVMe disks back in their own slots and reconnect the other disks.
11. Boot Arch and put it first again if Windows took the lead:

    ```sh
    dram boot-to list                       # the firmware's entries; "(this Arch)" marks home
    sudo efibootmgr -o <rEFInd>,<Linux Boot Manager>,…
    sudo -v; dram doctor --boot             # rEFInd first, systemd-boot behind it
    dram boot-to windows                    # Windows once; the next boot is Arch again
    ```

12. Converge it from the Mac, with nothing to do at the PC: `bin/push-windows.sh cabin-win --apply --doctor`, which installs `dram` on the first push and ends with its doctor ([Operate from the Mac](operate.md)).
    sshd takes keys only from the first sign-in on: `ssh -o PreferredAuthentications=password -o PubkeyAuthentication=no pj@cabin` must answer `Permission denied (publickey)`.
    Without the key on the stick, open OpenSSH by hand first, once, in Terminal (Admin): `Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0`, then `Set-Service sshd -StartupType Automatic; Start-Service sshd; Get-NetConnectionProfile | Set-NetConnectionProfile -NetworkCategory Private`, and put the Mac's public key in `C:\ProgramData\ssh\administrators_authorized_keys`; sshd then takes passwords with Windows' stock file until the first converge's `sshd-keys-only`, which refuses to run while the keys file is empty.
    `install/windows/apply-windows.sh --debloat` stages and converges without `dram`.
    Norton's uninstaller wants clicks: Settings, Apps.
    In the BIOS, turn off "MSI Driver Utility Installer" too.
13. Sign out once after the first converge: an app that was already running sees the house fonts only after a sign-out.
    Converge again after every Windows feature update: one can add sound events, reset the lock-screen picture or bring an app's defaults back, and the next run puts them back and says what it changed.

BitLocker comes last, turned on by hand with its recovery key in Proton Pass, after the boot hardening ([decision log](../../../decisions/log.md#d75)).
If Setup put its boot files on another disk's ESP anyway, `own-esp.ps1` moves them to Windows' own disk without a reinstall ([Boot guard](boot-guard.md)).
The next feature version is a repo change, as an Arch release is: move `TargetReleaseVersionInfo` in the unit `windows-update-feature-pin` (on thermos, the value `windows-update-feature-version` in its host file), render, converge, let Windows Update install it, then start a game before keeping it.

## thermos

thermos runs the Windows 11 Pro it shipped with, set up by hand with Chris Titus Tech's WinUtil before this repo managed any Windows.
A review on 2026-10-12 found its firewall off for the Private and Public profiles, OpenSSH Server running with password login, BitLocker encrypting with no protector, and a BIOS from 2022.
Its reset from this repo is planned, from a removable stick as above, and its build is ready: `windows/hosts/thermos.nix`, rendered in `windows/build/thermos/` and pushed nowhere yet.
It plays the desktop, chat, office, college, dev, sysadmin, re-lab and wsl roles, and the firewall, keys-only sshd and the rest of base come with every PC.
Its own settings are a laptop's:

| Setting | thermos | cabin-win |
|---|---|---|
| power | `power-laptop`: hibernation on; the laptop locks at 30 min idle; on battery it sleeps at 30 min idle and hibernates on a 30-minute timeout, and a closed lid hibernates it; on AC it never sleeps by itself, the screen goes off at 45 min and a closed lid sleeps, as Arch's hypridle and logind keep a laptop | `power-like-arch`: never sleeps, hibernation off |
| sshd | keys only, as on every PC; it starts by hand and its rule answers Private networks and the local subnet only (`sshd-manual`, [D60](../../../decisions/log.md#d60), [D189](../../../decisions/log.md#d189)) | keys only, started at every boot |
| Windows Update | 25H2 held by three policy values in the host file, active hours 08:00 to 02:00, no restart while pj is signed in | 26H2 held by the unit `windows-update-feature-pin`, the same two units |
| BitLocker | the same policy: a TPM and a startup PIN, XTS-AES-256, a 48-digit recovery password; no automatic device encryption | the same |
| boot and firmware | Fast Startup off; no installers from firmware tables; Lenovo's BIOS, EC and drivers through Windows Update while [D112](../../../decisions/log.md#d112) is open | the boot guard, the Secure Boot opt-outs, the Firmware class denied |
| held back | Proton Pass's CLI, ykman, SumatraPDF and Qalculate, as on cabin-win, and usbipd-win until its waiver ([D118](../../../decisions/log.md#d118)) | the same four, and Bruno |

Not on thermos: the UTC clock, since no other OS reads the hardware clock; the WCH driver ban, since its re-lab work hands a CH341A to the clone ([D142](../../../decisions/log.md#d142)); DNS over HTTPS pinned to the Ethernet adapter, on a laptop that roams Wi-Fi and captive portals; cabin-win's `services-off`, until a converged thermos shows which of SSDP and UPnP it wants on other networks; a time zone of its own, so the answer file's US Eastern stays; the case panel.

Still by hand:

1. The reset itself: copy the data off, note the BIOS version, then install from the stick as above, with `<ComputerName>THERMOS</ComputerName>` in the stick's copy of `autounattend.xml` and the laptop's one NVMe on the disk page.
   BitLocker's half-done encryption goes with the wipe.
   The answer file's UTC clock lines can stay: nothing but Windows reads that clock.
2. Before the first converge, move `windows-update-feature-version` to the version the reset installed (`winver`), if the ISO brought a newer one than 25H2.
3. The first push needs nobody at the laptop, since the first sign-in set sshd to start at every boot; the converge sets it back to Manual, so after a restart, `Start-Service sshd` in Terminal (Admin) before the next push.
4. The WSL clone: `wsl.ps1` once, which asks for the clone's password, then `dram apply` again; until then the apply reports `wsl-distro-present` out of its state ([WSL](../wsl/README.md)).
5. BitLocker once the policy has converged, at the laptop, with a TPM and a PIN: [BitLocker on Windows](../../security/boot-trust/bitlocker-windows.md#turn-it-on-once-at-the-console), C: alone, its recovery password into Proton Pass.

Never WinUtil on a PC this repo manages: its reset deletes every policy the build sets, and its services tweak once set Riot Vanguard's driver service to Manual ([decision log](../../../decisions/log.md#d134)).

## The case display on Windows

`install/windows/dram-windows/case-display.ps1` sends cabin's case panel the same frame as Arch's daemon, as a HID output report: report ID 0, then the frame, padded to the panel's report length (65 bytes on cabin).
It runs as the SYSTEM task `dram-case-display`, which cabin-win's host file declares (the unit `case-display-task`), and reads the temperatures from LibreHardwareMonitor's library, which the unit `case-display-lhm` installs pinned by SHA-256.
The CPU's temperature needs the PawnIO driver ([decision log](../../../decisions/log.md#d124)); the GPU's falls back to `nvidia-smi`.
`debloat.ps1` removes Antec's own iUnity.
The bench systems leave the panel dark: they would need the same program.
How the panel and the frame work: [pkgbuilds/dram-case-display/README.md](../../../pkgbuilds/dram-case-display/README.md).

## Operating it

- Adding an app, a role, a setting or a Script unit: [renderer](renderer.md#change-something-render-push), and [windows/units/](../../../windows/units/README.md#adding-a-unit) for the unit's file.
- What a Windows list holds and how the register checks it: [handbook chapter 7](../../records/handbook/07-packages.md).
- Every command from the Mac, and where the logs are: [Operate from the Mac](operate.md).
- The commands on the PC: [dram.ps1](dram-ps1.md#on-windows).

## Status

As of 2026-10-20: cabin-win runs the build of master 1fcfc54, converged with `dram doctor` all clear ([D153](../../../decisions/log.md#d153) to [D208](../../../decisions/log.md#d208)).
The converges of 2026-10-19 brought sshd to keys only, proved from the Mac with a key in and a password out, Smart App Control off, the discovery and casting firewall groups, the remote-access services and the SMB server off the LAN, the credential, logging and network baselines, Microsoft's telemetry tasks and the missing Pro privacy policies, the shell's CLI staples with kitty's keys in Windows Terminal, a quiet desktop, Start's pins by policy, a FancyZones layout, Windows Sandbox, the new apps, and the WSL clone's Windows side as the `wsl` role.
A sign-in then showed Start's pins ([D183](../../../decisions/log.md#d183)), and the next converge uninstalled Elytra, the kernel anti-cheat WARDOGS brought ([D207](../../../decisions/log.md#d207)).
Open:

- WARDOGS' own uninstall, through Steam;
- `dram update` in the clone cabin-wsl to v2026.10.30, which asks for the password, then `dram harvest` there;
- the first run of `tests/windows-vm.sh --converge` on cabin's Arch ([D190](../../../decisions/log.md#d190));
- thermos' reset from this repo;
- the boot hardening on cabin (dbx, the KEK, the keys offline), which [Boot trust](../../security/boot-trust/README.md) tracks, and BitLocker after it;
- the switch to DSC 3's document, rendered and proven but waiting on its test on the PC and the processor's pin ([D182](../../../decisions/log.md#d182)).
