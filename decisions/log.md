# Decision log

[Docs](../docs/README.md) › [Decisions](README.md) › Log

Every numbered decision behind this repo, D1 to D245, one section each.
A number is permanent: it is never reused or renumbered.
A superseded decision keeps its section and links the one that replaced it.
Cite a decision as `D65` in code, comments and commit subjects, and in a page as a relative link to its section, `[D65](decisions/log.md#d65)` from the repository root.
D1 to D43 came from rebuilding the Arch hosts on 2026-10-10 and 2026-10-11, D44 to D144 from bringing Windows under this repo on 2026-10-12 and 2026-10-13, D145 to D148 record choices of the same days that had no number, D149 to D151 the games and the add-on client that left cabin-win on 2026-10-19, D152 its Defender and firewall, D153 to D181 the rest of that day's Windows work: `dram.ps1` and the push, the hardening, the shell and the desktop, the apps, and the WSL clone's Windows side, D182 to D192 the same day's later work: the DSC 3 render, Start's pins and a tiling stand-in, the install path and thermos, and the fixes before the first apply, D193 to D206 the privacy and debloat pass, the way back out of dram and a fix from the first apply, D207 and D208 the verdicts on the two kernel anti-cheats found on cabin-win that evening, D209 the rule for names of 2026-10-20 and its record of renames, D210 the same day's names in `system/`, D211 the name of the DSC 3 render, D212 the home of the package recipes and the repo key, D213 the home of the host records, D214 the folder of the boot screens, D215 the PC's name in their corner, D216 to D218 Battle.net and WowUp on cabin's Arch, D219 and D220 Hytale and Helldivers 2 there, D221 the launchers waived for cabin alone, D222 to D225 Windows and its WSL clones leaving cabin, its boot chain, this repo and the register on 2026-11-28, D226 to D230 the open decisions and records that left with them, D231 to D238 cabin's two SATA disks, its nightly btrbk backups and the bench dropped, the same day, D239 to D242 the Mac: macOS's waiver, its Homebrew list, its user layer and its login shell, D243 and D244 the upgrade rehearsal on cabin and expect for the VM tests, on 2026-11-29, and D245 the docs without their org chart, the same day.
The architecture decision records beside this page explain the larger choices, and [the index](README.md) lists them with every open decision.
Per-package verdicts and the dates of their waivers live in `packages/register.tsv`.

## Log

### D1

Every package passes three rules (FOSS, Origin, Community) or carries a signed waiver with a re-check date.

Decided 2026-10-10 · Security › Software supply · [ADR 0013](0013-software-rules-and-waivers.md)

### D2

Before the rebuild began, master took the merged fixes of the 2026-10-07 review, and the review's merged branches were deleted.
The branch holding the vendored lib32 wine libraries stayed unmerged until [D31](#d31) dropped them.

Decided 2026-10-10 · Operations › Releases & pushes · a one-off action

### D3

LUKS2 encrypts the laptop's disk only, unlocked by TPM2 with a PIN and backed by a recovery key.
The desktops are not encrypted.

Decided 2026-10-10 · Security › Boot trust · [ADR 0011](0011-disk-boot-secure-boot-snapshots.md)

### D4

The editor is VSCodium with Open Remote - SSH, not Microsoft's VS Code.

Decided 2026-10-10 · Toolchain › Development · [ADR 0013](0013-software-rules-and-waivers.md), `packages/register.tsv` (`vscodium-bin`)

### D5

A Markdown vault in git, edited with Zettlr, replaces Obsidian, which is proprietary.
The swap was made on 2026-10-11, after a trial on a copy of the notes.

Decided 2026-10-10 · Toolchain › Profiles · [ADR 0013](0013-software-rules-and-waivers.md), `templates/office/`, `packages/register.tsv` (`obsidian`, `zettlr`)

### D6

Signed FOSS waivers until 2027-10-10 cover Steam, the NVIDIA userspace, firmware and microcode, Spotify, the Jagex Launcher, the Discord service behind Vesktop, nmap, and CUDA with cuDNN for the opt-in ml-cuda role.
Tools a course requires carry a waiver for the length of their term.

Decided 2026-10-10 · Security › Software supply · [ADR 0013](0013-software-rules-and-waivers.md), `packages/register.tsv` (the `waiver` rows)

### D7

Every confirmed Origin failure was swapped out: fastfetch, Papirus, 7-Zip and unrar, ipmitool, qt6ct, Rizin and Cutter.

Decided 2026-10-10 · Security › Software supply · [ADR 0013](0013-software-rules-and-waivers.md), `packages/register.tsv` (`fastfetch`, `papirus-icon-theme`, `7zip`, `unrar`, `ipmitool`, `qt6ct`, `rizin`)

### D8

There is no modchip for the Switch Lite and no Switch emulator on these machines.

Decided 2026-10-10 · Toolchain › Profiles · [ADR 0016](0016-emulation-set-and-flatpak.md)

### D9

The system layer converges with `dram apply`: a host's roles declare its packages, units and files, and the command makes the host match them.
An image-based A/B system is left for a trial in 2027.

Decided 2026-10-10 · Platforms › Arch Linux · [ADR 0008](0008-system-layer-converge.md), `dotfiles/.local/bin/dram`

### D10

cabin builds and signs the `[dram]` repo, with the key made at the fresh start ([D147](#d147)), not the old one restored from its offline export.

Decided 2026-10-10, amended by [D147](#d147) on 2026-10-11 · Toolchain › Packaging · [ADR 0005](0005-own-package-repo.md)

### D11

Windows 11 was to be reinstalled alone on cabin's SATA disk, with the NVMe drives unplugged.
Windows kept its install instead, and its boot files moved to an ESP of its own on its disk ([D65](#d65)).

Superseded by [D65](#d65) on 2026-10-12 · Platforms › Windows · [ADR 0017](0017-cabin-bench-layout.md)

### D12

The plan was borgbackup on the Mac for a restore test, and an encrypted second copy on an external disk, both before the wipe.
The fresh start dropped the pre-wipe run, so neither was needed ([D147](#d147)).

Superseded by [D147](#d147) on 2026-10-11 · Operations › Backups · [ADR 0014](0014-backups-paused-until-nas.md)

### D13

When a project's origin is unclear because its leads publish no location, I rule on it case by case, judging the people who lead the commits; an accepted project becomes `pass-flag`.
The first rulings accepted yazi, strace, SageMath, Logisim-evolution and the emulator group.

Decided 2026-10-10 · Security › Software supply · [ADR 0013](0013-software-rules-and-waivers.md), `packages/register.tsv` (the `pass-flag` rows)

### D14

A license the FSF calls free passes the FOSS rule even when the OSI has not listed it, as ly's WTFPL and vim's license do.
nmap's NPSL is neither, so nmap carries a waiver ([D6](#d6)).

Decided 2026-10-10 · Security › Software supply · [ADR 0013](0013-software-rules-and-waivers.md), `packages/register.tsv` (`ly`, `vim`, `nmap`)

### D15

Arch is installed by the repo's own pacstrap script, not archinstall.
It installs to one disk chosen by id and a typed serial, refuses NTFS and BitLocker disks, and uses a pinned ISO and a shipped mirror list.

Decided 2026-10-10 · Platforms › Arch Linux · [ADR 0010](0010-install-path.md), `install/arch-install.sh`

### D16

Every kernel boots as a signed UKI, and each snapshot has a signed UKI of its own behind systemd-boot.
Since 2026-10-12 rEFInd is the themed menu in front of that chain, and systemd-boot keeps the snapshot and fallback entries.

Decided 2026-10-10, amended on 2026-10-12 · Platforms › Arch Linux · [ADR 0011](0011-disk-boot-secure-boot-snapshots.md)

### D17

Desktops get two btrfs pools, /home gets light snapshots, and snapper keeps 12 snapshots plus 6 marked important.
The laptop hibernates.

Decided 2026-10-10 · Platforms › Arch Linux · [ADR 0011](0011-disk-boot-secure-boot-snapshots.md), `install/arch-install.sh`, `system/snapper/`

### D18

NVIDIA's open kernel modules come prebuilt for each kernel (`nvidia-open`, `nvidia-open-lts`), not built by DKMS.

Decided 2026-10-10 · Platforms › Arch Linux · [ADR 0011](0011-disk-boot-secure-boot-snapshots.md), `packages/gpu-nvidia.txt`

### D19

ly offers the desktop, Gaming Mode on Hyprland with Steam's Big Picture, which is the default Gaming Mode, and Gaming Mode on gamescope.
Decky is not installed, and Proton-GE is opt-in.

Decided 2026-10-10 · Toolchain › Profiles · [ADR 0012](0012-gaming-mode.md), `pkgbuilds/dram-gaming-mode/`

### D20

Homebrew that runs on a console, and never on these PCs, is outside the three rules.
It shares its ruling with [D8](#d8).

Decided 2026-10-10 · Toolchain › Profiles · [ADR 0016](0016-emulation-set-and-flatpak.md)

### D21

Reverse engineering uses radare2 and Ghidra.
Rizin and Cutter left with the Origin swaps ([D7](#d7)).

Decided 2026-10-10 · Toolchain › Profiles · `packages/roles/re-lab.txt`, `packages/register.tsv` (`radare2`, `ghidra`, `rizin`)

### D22

Containers are rootless Podman on the hosts, Docker is an opt-in role, and the Mac runs Colima instead of Docker Desktop.

Decided 2026-10-10 · Toolchain › Development · [ADR 0015](0015-containers-podman.md), `packages/roles/docker.txt`

### D23

Machine learning uses PyTorch managed by uv, llama.cpp, and Jupyter in uv, with CUDA as an opt-in role under a waiver.
Only model weights on the ml role's allowlist are downloaded.

Decided 2026-10-10 · Toolchain › Development · `packages/roles/ml.txt`, `modules/ml.nix`

### D24

The office role keeps accounts in hledger, imports bank CSV files first, and gives the phone no access.
The vault's git remote is a bare repository on the Mac until the NAS exists.

Decided 2026-10-10 · Toolchain › Profiles · `modules/office.nix`, `dotfiles/.local/bin/office-init`, `templates/office/`

### D25

`dram apply` reports undeclared packages and removes them only when asked, and the old `apply-packages.sh` script is retired.
The snapshot hooks are the repo's own: snap-pac failed the Community rule and was replaced before the first rebuild.

Decided 2026-10-10, amended on 2026-10-11 · Platforms › Arch Linux · [ADR 0008](0008-system-layer-converge.md), [ADR 0011](0011-disk-boot-secure-boot-snapshots.md), `system/pacman-hooks/00-dram-snap-pre.hook`

### D26

`nix flake check` runs on the Mac in a throwaway `nixos/nix` container under Colima.
Since 2026-10-12 the Windows render runs there too.

Decided 2026-10-10 · Operations › Quality · `flake.nix`, `bin/render-windows.sh`

### D27

The plan was an sbctl rehearsal on the old cabin install before the wipe, to show that the GPU's option ROM survives with Microsoft's keys enrolled.
The fresh start dropped the pre-wipe run ([D147](#d147)).

Superseded by [D147](#d147) on 2026-10-11 · Security › Boot trust · [ADR 0011](0011-disk-boot-secure-boot-snapshots.md)

### D28

Emulation installs the compliant equivalent of what EmuDeck includes.

Decided 2026-10-10 · Toolchain › Profiles · [ADR 0016](0016-emulation-set-and-flatpak.md), `packages/roles/emulation.txt`

### D29

An emulator that Arch's extra repository lacks comes from a Flathub-verified Flatpak, or from `[dram]` when no verified build exists.

Decided 2026-10-10 · Toolchain › Profiles · [ADR 0016](0016-emulation-set-and-flatpak.md), `packages/flatpak/emulation.txt`

### D30

Projects that failed the Community rule were swapped: wlogout for a rofi power menu, iwgtk for NetworkManager, paru off the hosts, Bibata for the Adwaita cursors, ble.sh dropped, picocom for minicom, wireless_tools for iw, and unzip for libarchive.
unzip came back on 2026-10-12 as winetricks' dependency alone ([D146](#d146)).

Decided 2026-10-10 · Security › Software supply · [ADR 0013](0013-software-rules-and-waivers.md), `packages/register.tsv` (`wlogout`, `iwgtk`, `paru`, `bibata-cursor-theme`, `blesh`, `picocom`, `unzip`)

### D31

The twelve vendored lib32 wine libraries and lib32-pipewire-jack left `pkgbuilds/`.
Gaming Mode does not need them.

Decided 2026-10-11 · Toolchain › Packaging · `pkgbuilds/manifest.txt`

### D32

ES-DE is not installed: it needs FreeImage, which Arch moved to the AUR and whose last release, from 2018, has open CVEs.
Steam ROM Manager adds the games to Steam instead, and ES-DE comes back for a new decision if it drops FreeImage.

Decided 2026-10-11 · Toolchain › Profiles · [ADR 0016](0016-emulation-set-and-flatpak.md), `packages/flatpak/emulation.txt`

### D33

The free libretro cores (Mesen, bsnes, Beetle PSX, BlastEm and the rest) fall under the RetroArch group ruling, without a ruling each.

Decided 2026-10-11 · Toolchain › Profiles · [ADR 0016](0016-emulation-set-and-flatpak.md)

### D34

On a desktop, pam_u2f is required, so sudo over SSH fails there: the key has to be at the machine.
Headless hosts keep password sudo behind an SSH login that needs a YubiKey.

Decided 2026-10-11 · Security › Identity · [ADR 0019](0019-yubikeys.md)

### D35

sudo, polkit, ly, the console and hyprlock each ask for a YubiKey touch.

Decided 2026-10-11 · Security › Identity · [ADR 0019](0019-yubikeys.md), `system/yubikey-setup.sh`

### D36

SSH keys are resident ed25519-sk keys on the YubiKeys, used with a touch and no PIN.

Decided 2026-10-11 · Security › Identity · [ADR 0019](0019-yubikeys.md), `keys/ssh.pub`

### D37

lantern's disk unlocks with TPM2 and a PIN, or with either YubiKey as the backup.

Decided 2026-10-11 · Security › Boot trust · [ADR 0019](0019-yubikeys.md), `system/fido2-enroll.sh`

### D38

age-plugin-yubikey is accepted as `pass-flag`, so the sops key can live on a YubiKey.

Decided 2026-10-11 · Security › Identity · [ADR 0019](0019-yubikeys.md), `packages/register.tsv` (`age-plugin-yubikey`)

### D39

OTP over USB is turned off on the YubiKeys.

Decided 2026-10-11 · Security › Identity · [ADR 0019](0019-yubikeys.md)

### D40

The fleet uses one pam_u2f origin, `pam://dram`.

Decided 2026-10-11 · Security › Identity · [ADR 0019](0019-yubikeys.md), `system/pam-u2f.conf`

### D41

pam_u2f lets a login through when its root-owned state is missing (`nouserok`, `module_unknown=ignore`), and `dram doctor` warns about it.

Decided 2026-10-11 · Security › Identity · [ADR 0019](0019-yubikeys.md)

### D42

The TPM PIN and the FIDO2 PIN are separate, and the keys stay unplugged at boot.

Decided 2026-10-11 · Security › Identity · [ADR 0019](0019-yubikeys.md)

### D43

The Mac (lodge) stays out of the YubiKey setup and keeps its software SSH key in the hosts' `authorized_keys`.

Decided 2026-10-11 · Platforms › macOS · [ADR 0019](0019-yubikeys.md)

### D44

On 2026-10-12 cabin's Windows was set up first and its Arch second.

Decided 2026-10-12 · Platforms › Windows · a one-off action

### D45

Chat (Mumble, IRC and TeamSpeak) belongs on every declarative build, as the apps only, with no servers configured.
Windows has the chat role; Arch's chat list is still to be written.

Decided 2026-10-12 · Toolchain › Profiles · `packages/winget/chat.txt`

### D46

TeamSpeak carries a FOSS waiver on every build until 2027-10-12, as part of the chat role.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`winget:TeamSpeakSystems.TeamSpeakClient`)

### D47

The external drive eva is tidied and never wiped.
Its 2.5 TB of old Linux trash was emptied once its contents were copied.

Decided 2026-10-12 · Operations › Backups · `system/backup-eva.sh`

### D48

No machine restarts while a copy to or from the old drives runs.

Decided 2026-10-12 · Operations › Backups · a one-off rule for the copies of 2026-10-12

### D49

No game was copied from the old Arch Steam library: Steam downloads again whatever is still played.

Decided 2026-10-12 · Operations › Backups · a one-off action

### D50

The old drives are wiped once everything on them is extracted.
The old Windows SSD (the SSK) becomes a spare, and the old Crucial P2 a local borg target.

Decided 2026-10-12 · Operations › Backups · [ADR 0014](0014-backups-paused-until-nas.md)

### D51

Steam does not start at sign-in on Windows.

Decided 2026-10-12 · Platforms › Windows · [ADR 0026](0026-clean-windows.md), `install/windows/dram-windows/autostart.ps1`

### D52

Windows roles carry Arch's role names, plus chat.
Dual-boot and laptop settings are host shape, set in the host file or by detection.

Decided 2026-10-12 · Platforms › Windows · [ADR 0020](0020-windows-from-the-flake.md), `windows/roles/`

### D53

The profiles map to roles: desktop to `desktop`, gaming to `gaming` and `creator`, work to `office` and `college`, finance to `office`, coding to `dev`, homelab to `sysadmin` with `docker` on request, and chat to `chat`.
thermos also takes `re-lab`.

Decided 2026-10-12 · Toolchain › Profiles · `packages/roles/`, `windows/roles/`

### D54

In the WSL clone, containers are rootless Podman, and the Docker engine comes only with the docker role.
Neither Docker Desktop nor Podman Desktop is installed, and Colima stays on the Mac.

Decided 2026-10-12 · Platforms › WSL clone · [ADR 0021](0021-wsl-clone.md)

### D55

VSCodium runs natively on Windows and reaches the clone through Open Remote - SSH, not Open Remote - WSL.

Decided 2026-10-12 · Platforms › WSL clone · [ADR 0021](0021-wsl-clone.md), `windows/units/vscodium-open-remote-ssh.ps1`

### D56

The clone has no k3s; kind makes throwaway clusters there.

Decided 2026-10-12 · Platforms › WSL clone · [ADR 0021](0021-wsl-clone.md)

### D57

Toolchains and npm live in the clone.
Native Node LTS, rustup or Go go on Windows only for Windows targets.

Decided 2026-10-12 · Platforms › WSL clone · [ADR 0021](0021-wsl-clone.md)

### D58

git lives only in the clone, and Git for Windows is not installed.

Decided 2026-10-12 · Platforms › WSL clone · [ADR 0021](0021-wsl-clone.md), `packages/register.tsv` (`winget:Git.Git`)

### D59

`debloat.ps1` and `autostart.ps1` declare what Windows must not have: the removed apps, the stopped services and the startup entries left off.

Decided 2026-10-12 · Platforms › Windows · [ADR 0026](0026-clean-windows.md), `install/windows/dram-windows/debloat.ps1`, `install/windows/dram-windows/autostart.ps1`

### D60

On cabin-win, sshd starts automatically and takes keys only once the Store's Spotify has installed over a key login.
On thermos, sshd starts by hand, answers only private networks and the local subnet, and takes keys only.

Decided 2026-10-12 · Security › Identity · set on each PC; `install/windows/dram-windows/autostart.ps1` keeps sshd running

### D61

The Windows swaps and the never-add list are `fail` rows in the register, so `bin/check-register.py` refuses them.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (the Windows `fail` rows), `bin/check-register.py`

### D62

Windows runs no emulators, except Xenia Canary if I want it.

Decided 2026-10-12 · Toolchain › Profiles · `packages/winget/` (no emulation list)

### D63

Windows is rendered from the flake: `windows/` describes each PC, and `winget configure` applies the result.

Decided 2026-10-12 · Platforms › Windows · [ADR 0020](0020-windows-from-the-flake.md)

### D64

On a PC the build lives in `C:\ProgramData\dram` and arrives only by an explicit push.
A PC follows the main channel while the renderer settles, then stable, and neither Ansible nor WinUtil's data is used.

Decided 2026-10-12 · Platforms › Windows · [ADR 0020](0020-windows-from-the-flake.md), `bin/push-windows.sh`, `install/windows/dram-windows/dram.ps1`

### D65

Windows boots from its own ESP on the MX500, made in place: WinRE rebuilt after a slightly shrunk C:, the new ESP last on the disk, and `bcdboot` pointed at it.
Arch's ESP keeps no Windows files once Windows has booted from its own.

Decided 2026-10-12 · Platforms › Windows · [ADR 0023](0023-windows-own-esp-and-boot-order.md), `install/windows/dram-windows/own-esp.ps1`, `system/windows-esp-retire.sh`

### D66

Windows starts only from its own firmware entry, and rEFInd never chain-loads `bootmgfw.efi`.

Decided 2026-10-12 · Platforms › Arch Linux · [ADR 0023](0023-windows-own-esp-and-boot-order.md), `system/refind-setup.sh`

### D67

Every OS keeps rEFInd first in the boot order, and Arch owns the firmware's boot variables.

Decided 2026-10-12 · Platforms › Windows · [ADR 0023](0023-windows-own-esp-and-boot-order.md), `install/windows/dram-windows/boot-guard.ps1`, `windows/units/boot-guard-task.ps1`

### D68

Windows takes Arch's and the bench's disks offline one by one, and never by a SAN policy that would take every disk offline, eva included.

Decided 2026-10-12 · Platforms › Windows · [ADR 0023](0023-windows-own-esp-and-boot-order.md)

### D69

Windows opts out of changing Secure Boot, the firmware and the boot order: the Firmware device class is denied, the boot guard runs, and Windows' servicing task stays on.

Decided 2026-10-12 · Security › Boot trust · [ADR 0023](0023-windows-own-esp-and-boot-order.md), `windows/hosts/cabin-win.nix`

### D70

Proposed: restore cabin's dbx from Arch, after a preflight over every binary on the ESPs, before BitLocker and before the anti-cheat tests.

Open since 2026-10-12 · Security › Boot trust · [ADR 0024](0024-secure-boot-custody.md)

### D71

Proposed: either Arch's KEK alone, so that only Arch can change db and dbx, or Arch's KEK beside Microsoft's, with Windows' opt-outs and detection.
The recommendation is Arch's alone, kept only if League still runs afterwards.

Open since 2026-10-12 · Security › Boot trust · [ADR 0024](0024-secure-boot-custody.md)

### D72

Proposed: keep `PK.key` and `KEK.key` offline, and bring them back to cabin only for a db or KEK change.
Encrypting cabin's disk is a separate question.

Open since 2026-10-12 · Security › Boot trust · [ADR 0024](0024-secure-boot-custody.md)

### D73

cabin's MSI firmware is updated by M-Flash only, with IOMMU, SVM and NX on, and Arch boots first after any firmware update.

Decided 2026-10-12 · Security › Boot trust · [ADR 0023](0023-windows-own-esp-and-boot-order.md)

### D74

Proposed: Memory Integrity on cabin-win only when Vanguard's on-demand mode or FACEIT needs it, after timing games with it on and off.

Withdrawn by [D226](#d226) on 2026-11-28 · Security › Boot trust · [ADR 0024](0024-secure-boot-custody.md)

### D75

Proposed: BitLocker on cabin-win as the last step, with its recovery key in Proton Pass and its PCR profile checked.

Withdrawn by [D226](#d226) on 2026-11-28 · Security › Boot trust · [ADR 0024](0024-secure-boot-custody.md)

### D76

Enforcing Microsoft's BlackLotus revocations waits until a Windows install medium signed with the 2023 certificates exists.

Decided 2026-10-12 · Security › Boot trust · [ADR 0024](0024-secure-boot-custody.md)

### D77

Proposed: Arch in WSL 2 as a clone of the Arch user layer (`form = "wsl"`), built from the repo and not copied from a disk, without `wsl --mount`.
It is built and runs as cabin-wsl; its acceptance is pending.

Withdrawn by [D228](#d228) on 2026-11-28 · Platforms › WSL clone · [ADR 0021](0021-wsl-clone.md)

### D78

Proposed: cabin-wsl comes first as a disposable proving ground, then thermos-wsl, and machine learning stays on cabin's Arch.
cabin-wsl is built and runs.

Withdrawn by [D228](#d228) on 2026-11-28 · Platforms › WSL clone · [ADR 0021](0021-wsl-clone.md)

### D79

In WSL, the keys reach the clone through a bridge to Windows' SSH agent by default, and through usbipd when the YubiKey itself is needed.

Decided 2026-10-12 · Security › Identity · [ADR 0021](0021-wsl-clone.md), `install/windows/dram-windows/wsl.ps1`

### D80

The clone's `.wslconfig` values are fixed in the repo.

Decided 2026-10-12 · Platforms › WSL clone · [ADR 0021](0021-wsl-clone.md), `install/windows/wslconfig`

### D81

Proposed: on the bench disk each OS gets its own ESP, Arch keeps the firmware's boot variables, installs run in a VM first, and the order is Debian, NixOS, then Fedora 45.

Superseded by [ADR 0029](0029-cabin-four-disks.md) on 2026-11-28 · Platforms · [ADR 0017](0017-cabin-bench-layout.md)

### D82

Proposed: NixOS signs its boot files with its own db key.

Superseded by [ADR 0029](0029-cabin-four-disks.md) on 2026-11-28 · Platforms · [ADR 0017](0017-cabin-bench-layout.md)

### D83

The bench OSes start on nouveau for the GPU.

Superseded by [ADR 0029](0029-cabin-four-disks.md) on 2026-11-28 · Platforms · [ADR 0017](0017-cabin-bench-layout.md)

### D84

Windows takes its look from Arch's palettes: `bin/gen-windows-look.py` writes the files and `look.ps1` applies them.

Decided 2026-10-12 · Design › Themes · [ADR 0025](0025-one-look-on-every-os.md), `bin/gen-windows-look.py`

### D85

Windows installs the house fonts machine-wide from `install/windows/fonts.pin`.

Decided 2026-10-12 · Design › Typography · [ADR 0025](0025-one-look-on-every-os.md)

### D86

The terminal and the prompt look as they do on Arch.
Opacity stays at 100 and the grain stays off until both are tested.

Decided 2026-10-12 · Design › Shell & bars · [ADR 0025](0025-one-look-on-every-os.md), `windows/units/conhost-letterpress.ps1`

### D87

Every app that can take the look gets it, and nothing patches the taskbar or Start.

Decided 2026-10-12 · Design › Themes · [ADR 0025](0025-one-look-on-every-os.md)

### D88

Windows used its Windows Black pointer, played no sounds and showed a clear sign-in screen.
The Adwaita pointer replaced Windows Black ([D132](#d132)); the sounds and the sign-in screen stand.

Superseded by [D132](#d132) on 2026-10-12 · Design › Iconography · [ADR 0025](0025-one-look-on-every-os.md)

### D89

My Windows account has the Russian keyboard layout beside English, and the sign-in screen keeps English only.

Decided 2026-10-12 · Design › Shell & bars · [ADR 0025](0025-one-look-on-every-os.md), `windows/units/keyboard-us-ru.ps1`

### D90

Proposed: HackBGRT from Arch, as a signed `[dram]` package on Windows' ESP with its own boot entry, added before BitLocker, kept only if Vanguard accepts it, and dropped if I play FACEIT.

Withdrawn by [D226](#d226) on 2026-11-28 · Security › Boot trust · [ADR 0024](0024-secure-boot-custody.md)

### D91

The "pj" seal is the account picture on Windows and `~/.face` on Arch.

Decided 2026-10-12 · Design › Iconography · [ADR 0025](0025-one-look-on-every-os.md), `bin/gen-avatar.sh`, `install/windows/dram-windows/account-picture.ps1`

### D92

Riot Client, League of Legends and Vanguard stay on cabin-win under a waiver of the Origin and FOSS rules, re-checked 2027-10-12.
The waiver lapsed when they left cabin-win ([D149](#d149)).

Superseded by [D149](#d149) on 2026-10-19 · Security › Software supply · `packages/register.tsv` (`manual:riot-client`), [ADR 0013](0013-software-rules-and-waivers.md)

### D93

XSplit VCam was swapped for OBS's virtual camera with obs-backgroundremoval.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`winget:OBSProject.OBSStudio`), `windows/units/obs-background-removal.ps1`

### D94

The Epic Games Launcher is accepted with an Origin flag: Tencent holds about 28 % of Epic, without control.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`winget:EpicGames.EpicGamesLauncher`)

### D95

Easy Anti-Cheat is accepted as part of the games that ship it.

Decided 2026-10-12 · Security › Software supply · no row of its own: it comes inside its games

### D96

Ubisoft Connect is accepted with an Origin flag.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`manual:ubisoft-connect`), `windows/units/ubisoft-connect.ps1`

### D97

The EA app with EA Javelin carries a FOSS waiver on cabin-win until 2027-10-12.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`winget:ElectronicArts.EADesktop`)

### D98

Battle.net carries a FOSS waiver on cabin-win until 2027-10-12.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`manual:battle.net`), `windows/units/battle-net.ps1`

### D99

The Hytale launcher carries a FOSS waiver until 2027-10-12.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`winget:HypixelStudios.Hytale`)

### D100

GeForce NOW is dropped, and `debloat.ps1` removes it.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`winget:Nvidia.GeForceNow`), `install/windows/dram-windows/debloat.ps1`

### D101

Proposed: the FACEIT client and its anti-cheat get a waiver only if I play FACEIT.

Withdrawn by [D227](#d227) on 2026-11-28 · Security › Software supply · no register row until then

### D102

The waivers for Steam, the Jagex Launcher, Spotify and the NVIDIA userspace extend to Windows with the same dates.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`winget:Valve.Steam`, `manual:jagex-launcher`, `msstore:9NCBCSZSJRSB`, `manual:nvidia-app`)

### D103

RuneLite is accepted as `pass-flag`.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`winget:RuneLite.RuneLite`)

### D104

Transmission replaces qBittorrent, whose origin is unclear.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`winget:qBittorrent.qBittorrent`, `winget:Transmission.Transmission`)

### D105

VLC is accepted with an Origin flag, as SageMath was: VideoLAN is French, and one of its leads lists Hong Kong.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`winget:VideoLAN.VLC`)

### D106

File Converter is dropped: it failed the Community rule.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`winget:AdrienAllard.FileConverter`)

### D107

Proposed: rule on NAPS2's unclear origin, or scan without it through the scanner's driverless mode.

Withdrawn by [D227](#d227) on 2026-11-28 · Security › Software supply · no register row yet

### D108

Git for Windows and its mingw-w64 toolchain are not installed, and git lives in the WSL clone.
A mingw runtime that ships inside an app belongs to that app ([D143](#d143)).

Decided 2026-10-12, amended by [D143](#d143) on 2026-10-12 · Security › Software supply · `packages/register.tsv` (`winget:Git.Git`), [ADR 0021](0021-wsl-clone.md)

### D109

Proposed: the MSVC Build Tools only if I build Windows binaries.

Withdrawn by [D227](#d227) on 2026-11-28 · Security › Software supply · no register row yet

### D110

Npcap is not installed: its license is its own, and the nmap waiver does not cover it.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`manual:npcap`, `winget:Insecure.Nmap`)

### D111

Proposed: System Informer replaces the Sysinternals tools, and Autoruns and Process Monitor get a waiver only if I use them.

Withdrawn by [D227](#d227) on 2026-11-28 · Security › Software supply · `packages/register.tsv` (`winget:WinsiderSS.SystemInformer`)

### D112

Proposed: a waiver for Lenovo's BIOS and EC firmware on thermos, until thermos retires.

Withdrawn by [D227](#d227) on 2026-11-28 · Security › Software supply · no register row yet

### D113

Proposed: thermos runs without Lenovo's power manager, Base Utility and thermal drivers, and a waiver is signed only for what turns out to be missed.

Withdrawn by [D227](#d227) on 2026-11-28 · Security › Software supply · no register row yet

### D114

Closed tools and drivers that an employer hands out are left out of the package lists.
One comes back only under the work-mandated waiver class ([D128](#d128)).

Decided 2026-10-13 · Security › Software supply · `packages/register.tsv`

### D115

Epson's software and the Access Runtime are not installed: the printer works driverless, and mdbtools in the WSL clone reads Access files.

Decided 2026-10-12 · Security › Software supply · no register rows: nothing installs them

### D116

Proposed: RustDesk is dropped, Moonlight comes only with Sunshine, and the microphone is tested without the Fortemedia driver.
RustDesk was dropped on 2026-10-19 ([D175](#d175)).

Withdrawn by [D227](#d227) on 2026-11-28 · Security › Software supply · no register rows yet

### D117

Proposed: efitools gets a Community waiver for the boot-trust scripts alone, re-checked in 2027-10, so the repo needs no cryptography code of its own.

Open since 2026-10-12 · Security › Software supply · [ADR 0024](0024-secure-boot-custody.md)

### D118

Proposed: usbipd-win gets a waiver until 2027-10-12, if usbip is used.

Withdrawn by [D227](#d227) on 2026-11-28 · Security › Software supply · `packages/register.tsv` (`winget:dorssel.usbipd-win`), [ADR 0021](0021-wsl-clone.md)

### D119

Proposed: the TeamSpeak 6 Flatpak on the bench falls under TeamSpeak's waiver ([D46](#d46)).

Superseded by [ADR 0029](0029-cabin-four-disks.md) on 2026-11-28 · Security › Software supply · no register row

### D120

Proposed: the NVIDIA userspace waiver widens to the bench, and to WSL if the clone takes the ml role.

Open since 2026-10-12 · Security › Software supply · no register row yet

### D121

Proposed: the Windows 11 waiver ([D148](#d148)) also covers the FOSS rule for the closed Windows apps I accepted, never an Origin failure, and not Sysinternals, MSVC or Epson's software.

Withdrawn by [D227](#d227) on 2026-11-28 · Security › Software supply · [ADR 0013](0013-software-rules-and-waivers.md)

### D122

Every app in the Windows catalogue has a register row: `pass` for the apps that passed, such as PrismLauncher, Vortex, Mumble and Halloy, and `fail` for the never-add list.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv`

### D123

The case display runs my own code on both OSes: `dram-case-display` on Arch, and `case-display.ps1` with LibreHardwareMonitor on Windows.
The vendor's iUnity service is removed.

Decided 2026-10-12 · Design › Shell & bars · [ADR 0027](0027-case-display.md), `pkgbuilds/dram-case-display/`, `install/windows/dram-windows/case-display.ps1`

### D124

PawnIO, the kernel driver that LibreHardwareMonitor needs to read the CPU temperature, is accepted as `pass-flag`.

Decided 2026-10-12 · Security › Software supply · [ADR 0027](0027-case-display.md), `packages/register.tsv` (`winget:namazso.PawnIO`)

### D125

Withdrawn; the number is not reused.

Withdrawn 2026-10-14 · Security

### D126

Withdrawn; the number is not reused.

Withdrawn 2026-10-14 · Security

### D127

GnuPG never starts scdaemon: the YubiKeys' PIV is reached through pcscd by age-plugin-yubikey and ykman, and scdaemon would hold the reader for itself.

Decided 2026-10-12 · Security › Identity · [ADR 0019](0019-yubikeys.md), `modules/desktop.nix`

### D128

Proposed: a work-mandated waiver class, like the course-mandated one ([D6](#d6)), for closed tools an employer requires.
Each waiver would cover one tool for one job, named by the employer, and never an Origin failure.

Open since 2026-10-12 · Security › Software supply · [ADR 0013](0013-software-rules-and-waivers.md)

### D129

Withdrawn; the number is not reused.

Withdrawn 2026-10-14 · Security

### D130

Windows has a Zebar top bar on each monitor, generated from washi's palette and Waybar's layout.
The taskbar hides at the bottom, and policies declutter Start and Explorer.

Decided 2026-10-12 · Design › Shell & bars · [ADR 0025](0025-one-look-on-every-os.md), `install/windows/letterpress/zebar/`

### D131

GlazeWM would tile windows on Windows, but it is held: its IPC on `127.0.0.1:6123` accepts any WebSocket without an Origin check and runs `shell-exec`, so a web page could start programs.
It is checked again once glzr-io/glazewm#1443 ships.

Withdrawn by [D229](#d229) on 2026-11-28 · Design › Shell & bars · [ADR 0025](0025-one-look-on-every-os.md), `packages/register.tsv` (`winget:glzr-io.glazewm`)

### D132

Arch and Windows use one pointer: Adwaita, from GNOME's own Windows build, pinned by sha256.

Decided 2026-10-12 · Design › Iconography · [ADR 0025](0025-one-look-on-every-os.md), `install/windows/cursors.pin`

### D133

Windhawk is a register `fail`: its engine injects into every process, and Vanguard reports errors with it.
It is revisited at Windhawk 2.0 in inclusion-only mode, after a test with League.

Decided 2026-10-12 · Platforms › Windows · [ADR 0026](0026-clean-windows.md), `packages/register.tsv` (`winget:RamenSoftware.Windhawk`)

### D134

WinUtil never runs on cabin-win: its reset deletes `HKLM\SOFTWARE\Policies`, and its service tweaks once set Vanguard's `vgc` to Manual.
Its 15 useful items are adopted as declared units.

Decided 2026-10-12 · Platforms › Windows · [ADR 0026](0026-clean-windows.md)

### D135

No system file is ever changed for an icon: `SfcIsFileProtected` is checked before every write, and system icons change only through registry overrides.

Decided 2026-10-12 · Design › Iconography · [ADR 0025](0025-one-look-on-every-os.md), `install/windows/dram-windows/icons.ps1`

### D136

AutoHotkey is off cabin-win: ARC Raiders' anti-cheat treats it as a detection, and nothing in the build uses it.

Decided 2026-10-12 · Platforms › Windows · [ADR 0026](0026-clean-windows.md), `packages/register.tsv` (`winget:AutoHotkey.AutoHotkey`)

### D137

Each display runs at its highest refresh rate: 165 Hz on DisplayPort and 144 Hz on HDMI, as on Arch.
G-SYNC Compatible is ticked once by hand, without NVIDIA Profile Inspector, which ARC Raiders flags.

Decided 2026-10-12 · Design › Shell & bars · [ADR 0025](0025-one-look-on-every-os.md)

### D138

Marvel Rivals stays on cabin-win under a waiver, as League does ([D92](#d92)), re-checked 2027-10-12.
The waiver lapsed when it left cabin-win ([D151](#d151)).

Superseded by [D151](#d151) on 2026-10-19 · Security › Software supply · `packages/register.tsv` (`manual:marvel-rivals`)

### D139

Clock, Sound Recorder, Media Player and Camera are removed from Windows, and the vermilion title bars stay.
KiCad and LibreOffice are `pass-flag`, NixOS-WSL is struck from the plan for one flake on every machine ([ADR 0018](0018-one-flake-every-machine.md)), and Windows repaired itself while idle.

Decided 2026-10-12 · Platforms › Windows · [ADR 0026](0026-clean-windows.md), `install/windows/dram-windows/debloat.ps1`

### D140

The flake renders cabin-win and `dram.ps1` applies the render, the look included: fonts, icons, the bar and the pointer.
This accepted [D63](#d63).

Decided 2026-10-12 · Platforms › Windows · [ADR 0020](0020-windows-from-the-flake.md), `windows/hosts/cabin-win.nix`

### D141

The WSL clones take the terminal halves of office and college (hledger, Taskwarrior, zk, TeX Live, Typst, Octave, the HDL and AVR toolchains), and their GUIs stay native on Windows.
tshark joins sysadmin, and Home Manager makes Rust stable rustup's default.

Decided 2026-10-12 · Platforms › WSL clone · [ADR 0021](0021-wsl-clone.md)

### D142

cabin-win denies WCH's USB-serial driver by device id: vendor 1A86's CH340, CH340K, CH341, CH342, CH343 and CH9102.
thermos keeps the driver for its re-lab work over usbipd, and on Arch the kernel's own driver serves the chips.

Decided 2026-10-12 · Platforms › Windows · [ADR 0026](0026-clean-windows.md), `windows/hosts/cabin-win.nix`

### D143

[D108](#d108) concerns the Git-for-Windows toolchain: a mingw-w64 runtime that ships inside an app (Octave, Xournal++, PDF Arranger, hledger, Zettlr's pandoc) belongs to that app and is not a separate install.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`winget:Git.Git`)

### D144

Blitz is installed by hand and kept out of the build: the host file names it under `windows.unmanaged`, and `dram harvest` skips it.

Decided 2026-10-13 · Platforms › Windows · [ADR 0020](0020-windows-from-the-flake.md), `windows/hosts/cabin-win.nix`

### D145

cabin's firewall is on: `harden.sh`'s default deny, with Steam Remote Play and Steam Link opened to the LAN on Valve's ports.

Decided 2026-10-12 · Security › Network · `system/harden.sh`, `system/nftables.conf`, `system/gaming-setup.sh`

### D146

unzip is installed only as winetricks' dependency, under a waiver until 2027-10-12.

Decided 2026-10-12 · Security › Software supply · `packages/register.tsv` (`unzip`)

### D147

The rebuild started fresh: there was no pre-wipe run, and the `[dram]` signing key, the age keys and the SSH keys were made new at install.
The old keys are retired.

Decided 2026-10-11 · Security › Identity · `keys/dram-repo.asc`, `keys/ssh.pub`

### D148

Windows 11 and the closed software tested inside it carry a FOSS waiver on cabin's Windows disk and on thermos, re-checked 2027-10-11: some of what I use does not run on Linux.

Decided 2026-10-11 · Security › Software supply · [ADR 0013](0013-software-rules-and-waivers.md)

### D149

League of Legends, with the Riot Client and Vanguard, and Blitz are removed from cabin-win, which keeps the games that are good for the mind and for playing with others online; the waiver [D92](#d92) lapses, and `manual:riot-client` is a `fail` row.
With Vanguard's kernel driver gone, the game test after each Secure Boot step ([ADR 0024](0024-secure-boot-custody.md)) and the Vanguard case for Memory Integrity ([D74](#d74)) are to be revisited; `windows.unmanaged` ([D144](#d144)) stays, with no name under it on cabin-win.

Decided 2026-10-19 · Security › Software supply · `packages/register.tsv` (`manual:riot-client`), `packages/winget/gaming.txt`, `windows/hosts/cabin-win.nix`

### D150

World of Warcraft add-ons come through WowUp (GPL-3.0, WowUp LLC, Missouri; `winget:WowUp.Wowup`), from Wago Addons, WoWInterface, GitHub and tukui.org, with its telemetry switch off; CurseForge's client and Overwolf are removed from cabin-win and `manual:curseforge` is a `fail` row.
The WowUp.CF build, which carries Overwolf's ad kit for CurseForge's catalogue, is not installed; an add-on published only on CurseForge is added by its GitHub release, or by hand into `Interface\AddOns`, where WowUp lists it as unmanaged.

Decided 2026-10-19 · Security › Software supply · `packages/winget/gaming.txt`, `packages/register.tsv` (`winget:WowUp.Wowup`, `manual:curseforge`)

### D151

Marvel Rivals is removed from cabin-win, as League was ([D149](#d149)): the games kept are the ones that are good for the mind and for playing with others online, and no game with a kernel anti-cheat from a waived origin stays; the waiver [D138](#d138) lapses, and `manual:marvel-rivals` is a `fail` row.
cabin-win's gaming role now installs nothing by hand but the launchers' own installers; the Windows side carries eight waivers.

Decided 2026-10-19 · Security › Software supply · `packages/register.tsv` (`manual:marvel-rivals`), `packages/winget/gaming.txt`

### D152

Windows keeps Defender as its only antivirus, with the free protections Windows ships but leaves off: the cloud block level High with the longer cloud check, Network Protection, no exclusions, scans only when idle, and the attack surface reduction rules, twelve in Block, four heuristics in Warn until a month of their events stays clean, and the prevalence rule in Audit, since it would stop this repo's own fresh binaries; Controlled Folder Access blocks disk modification only and guards no folder, so games keep saving under Documents ([D162](#d162)).
Memory Integrity, the vulnerable-driver blocklist and protected LSA are declared so they stay; the firewall keeps the Ethernet connection Private, reaches sshd through its own Private-only rule, drops the rules of uninstalled apps and logs what it blocks; NetBIOS over TCP/IP is off as LLMNR is; pj's account requires a password.
No open-source scanner on Windows has on-access protection (ClamAV scans on demand only), and the labs place Defender with the paid suites, so a second antivirus would add nothing; Smart App Control, which shipped in evaluation, is turned off, as it would block unsigned tools and this repo's own builds ([D162](#d162)).

Decided 2026-10-19, amended by [D162](#d162) on 2026-10-19 · Platforms › Windows · `windows/roles/base.nix`, `windows/units/defender-hardening.ps1`, `windows/units/firewall-lan.ps1`, `windows/units/netbios-off.ps1`, `windows/units/account-password-required.ps1`

### D153

A `dram apply -Phase` is recorded as a partial apply: `state.json` gathers the phases of each successful apply of the live release, with Windows' build, and `dram status` and `dram doctor` warn until every phase has run for the release ([D204](#d204)), and when Windows' build has moved since the last apply.
The apply and the doctor read both of winget's wordings for a drifted unit, the one up to 1.28 and the one from 1.29, so the unit is named again.
`dram status` shows a pending restart, and the doctor notes it.

Decided 2026-10-19, amended by [D204](#d204) on 2026-10-19 · Operations › dram CLI · `install/windows/dram-windows/dram.ps1`, `install/windows/dram-windows/converge.ps1`, `docs/platforms/windows/dram-ps1.md`

### D154

A phase script exits 1 when its work is not done, so the apply records it: `debloat.ps1` with a listed app still installed, `autostart.ps1` with a task or service it could not change, `icons.ps1` with a failed tint, and `look.ps1` with a `[!]`, while an expected skip is no failure.
A dry run writes nothing to a script's log or CSV, so a doctor leaves only its own `doctor-*.log`, and `converge.ps1` turns a failing step's code into 1, as `dram.ps1` does.

Decided 2026-10-19 · Platforms › Windows · `install/windows/dram-windows/` (`debloat.ps1`, `autostart.ps1`, `icons.ps1`, `look.ps1`, `converge.ps1`)

### D155

`dram tidy [-DryRun]` removes the files at the top of `C:\ProgramData\dram` that are neither the release's (`build\files.sha256`) nor kept there by `dram` and its scripts, and winget's own logs older than 30 days, but never a directory, since the scripts keep their state in them.
`dram.log` trims itself to its last 500 lines once it passes 1 MB, and `dram tidy` trims each other log there the same way.
`dram doctor` lists the same stray files, so nothing is removed unseen.

Decided 2026-10-19 · Operations › dram CLI · `install/windows/dram-windows/dram.ps1`, `docs/platforms/windows/dram-ps1.md`

### D156

Declared packages carry no version, and `dram upgrade [-DryRun]` moves them with `winget upgrade --all`, never with `--include-unknown` or `--include-pinned`, while Store apps update through the Store.
Pins hold the exceptions: a `version` in `windows/packages.nix`, such as Zebar's 3.3.1, whose IPC the masthead speaks, becomes a gating pin before the upgrade, and Battle.net gets a blocking pin when it is declared, since winget reads its version as Unknown.
The upgrade ends in `dram doctor -Brief`, whose result is printed and does not set the exit code.

Decided 2026-10-19 · Operations › dram CLI · `install/windows/dram-windows/dram.ps1`, `bin/push-windows.sh`, `windows/packages.nix`

### D157

`dram harvest` counts the runtimes the apps bring and Windows' inbox packages on one line without listing them, and prints the rest as `winget:<id>` lines to paste into a role's list.
A `manual:` package whose unit runs the vendor's installer names the winget id it shows up as in `claims`, such as `Ubisoft.Connect` for `ubisoft-connect`, and harvest counts that id as declared; a claim on a `winget:` or `msstore:` name fails the render.

Decided 2026-10-19 · Operations › dram CLI · `install/windows/dram-windows/dram.ps1`, `windows/options.nix`, `windows/lower.nix`, `windows/packages.nix`, `bin/push-windows.sh`

### D158

The render, `bin/push-windows.sh` and `dram.ps1` each refuse a release path into a directory the scripts keep state in (`cache`, `case-display`, `icons`, `repo`, `start-tidy`, `state`), so a release cannot overwrite that state.
`build` stays open on the PC, since the render lists its own documents as `build/<name>`.

Decided 2026-10-19 · Platforms › Windows · `windows/lower.nix`, `bin/push-windows.sh`, `install/windows/dram-windows/dram.ps1`, `tests/windows-push.sh`

### D159

`bin/push-windows.sh` drives a Windows apply from the Mac: `--phase <list>` runs a partial apply ([D153](#d153)), `--doctor` runs `dram doctor -Brief` after it and exits 1 on drift, and once a receive switches the release, the PC's WSL clones get the same commit's bundle through `bin/push-host.sh --wsl`.
`bin/win.sh <host> <cmd...>` runs one command on the PC with the push's options and address, so a `Host cabin-win` block in my ssh config is optional.
The push, `install/windows/apply-windows.sh` and `bin/render-windows.sh` print color only to a terminal, and never under `NO_COLOR`.

Decided 2026-10-19 · Operations › Releases & pushes · `bin/push-windows.sh`, `bin/win.sh`, `bin/push-host.sh`, `install/lib/windows-host.sh`, `docs/operations/releases/pushes.md`

### D160

`tests/windows-units.sh`, a T0 test that `bin/check.sh` §19 runs, checks the Windows PowerShell's rules from its text on the Mac: ASCII with no BOM or CR, no PowerShell 7 syntax outside strings, each unit's shape, `[switch]$DryRun` in each script a manifest runs with `-DryRun`, and YAML and JSON that parse.
PowerShell's own parser then reads each `.ps1`, as `dram receive` does on the PC: `pwsh` when it is installed, else `tests/ps-parse.sh`, PowerShell 7 from the nixpkgs that `flake.lock` pins in a `nixos/nix` container under Colima, which also fails the syntax Windows PowerShell 5.1 lacks.
A `"$sum:"` that 5.1 read as a scoped variable made a receive refuse a release on 2026-10-19, and the Mac's parse fails such a line before a push; with neither `pwsh` nor Colima the step is skipped with a note.

Decided 2026-10-19, amended on 2026-10-19 · Operations › Quality · `tests/windows-units.sh`, `tests/ps-parse.sh`, `bin/check.sh`, `tests/README.md`

### D161

Windows' OpenSSH takes keys only, as Arch's sshd does: the unit `sshd-keys-only` declares the whole `sshd_config`, checks it with `sshd -t`, refuses to write while `administrators_authorized_keys` holds no key sshd would read (a key in a file others may read, or in UTF-16 or behind a byte-order mark, is ignored by sshd), and restarts sshd from a SYSTEM task once no converge has run for half a minute, so the connection running one is never cut.
cabin-win's sshd took passwords with Windows' stock file from its install on 2026-10-12 until this unit, and `dram doctor` on Windows warns when the file lacks `PasswordAuthentication no`.
sshd's start type is the host's, as [D60](#d60) has it, cabin-win's `services-off` holding it Automatic and thermos' `sshd-manual` Manual ([D189](#d189)), and `PubkeyAuthOptions touch-required` waits until the YubiKeys' `sk-` keys are in the keys file and `sshd -t` accepts it.

Decided 2026-10-19, amended on 2026-10-19 · Security › Identity · `windows/units/sshd-keys-only.ps1`, `install/windows/dram-windows/sshd-restart.ps1`, `windows/roles/base.nix`, `windows/units/services-off.ps1`, `docs/security/identity/ssh.md`

### D162

Smart App Control is turned off by the unit `smart-app-control-off`, which only a reinstall undoes: Windows shipped it in evaluation, from which it may turn itself on, and on it blocks this repo's own builds and puts PowerShell in Constrained Language Mode, which breaks `dram.ps1`.
Controlled Folder Access blocks disk modification only and guards no folder, so games keep saving under Documents, and Defender's scheduled scans take in removable drives.
This amends [D152](#d152), which took Smart App Control for off and left Controlled Folder Access off.

Decided 2026-10-19 · Platforms › Windows · `windows/units/smart-app-control-off.ps1`, `windows/units/defender-hardening.ps1`, `windows/roles/base.nix`

### D163

The Windows firewall declares inbound Block and outbound Allow on each profile and turns off the inbound groups a desktop on one LAN never serves, among them Remote Assistance, Cast to Device, Network Discovery, mDNS (Windows' multicast DNS is off by policy, as Arch's `MulticastDNS=no`), Wi-Fi Direct, the Connected Devices Platform, Wireless Display, Delivery Optimization and Windows Backup's PC-to-PC transfer.
The rules of removed Store packages go as those of uninstalled programs do ([D152](#d152)), and the games' rules, the prompt that gives a new game its rule, and LocalSend's, Steam's and Spotify's rules stay.

Decided 2026-10-19 · Security › Network · `windows/units/firewall-lan.ps1`, `windows/roles/base.nix`

### D164

Each Windows PC carries Microsoft's workstation baseline for credentials and UAC: NTLMv2 only, no anonymous enumeration, no WDigest plaintext, consent at every elevation with standard users denied, and passwords of at least 14 characters with a lockout of 10 minutes after five tries, as faillock has on Arch.
Logging follows the baseline's audit subcategories (`audit-policy`), with the command line in event 4688, a 192 MB Security log and PowerShell's script block logging, but no transcription, module logging or Constrained Language Mode, which would write every run to disk or break `dram.ps1`.
Administrator protection is declared off, since it would stop `dram apply` from elevating over ssh, and Credential Guard is left out: Pro does not license it, and it protects domain credentials only.

Decided 2026-10-19 · Security › Identity · `windows/roles/base.nix`, `windows/units/audit-policy.ps1`, `windows/units/account-password-required.ps1`

### D165

AutoRun and AutoPlay are off for every drive, SmartScreen is on at Warn for Windows and on for Edge with no way past its warnings, and winget's ways around its own checks (hash override, the malware scan override, local manifests, protocol links, the Store pin bypass, experimental features) are shut by policy, leaving unset the three policies `dram` needs.
Kernel-mode hardware-enforced stack protection runs in audit, and enforcement waits while a game with a kernel anti-cheat is installed: Epic documents Easy Anti-Cheat drivers that fail under it, and GameGuard is reported to block it.

Decided 2026-10-19, amended on 2026-10-19 · Platforms › Windows · `windows/roles/base.nix`, `windows/units/edge-policies.ps1`

### D166

Microsoft's policies turn off, on each Windows PC, the network surfaces a desktop on one LAN never serves: proxy auto-detection, the Connected Devices Platform and its cross-device clipboard, Remote Desktop and Remote Assistance, WinRM, anonymous RPC, the print spooler's network side, the network map and Windows Connect Now.
`smb-server-off` unbinds the SMB server from the physical adapters and drops the administrative shares, and cabin-win also turns off the 6to4 and ISATAP tunnels, keeping Teredo, which Xbox network play needs, and, with `services-off`, the WinRM, SSDP Discovery, UPnP Device Host and Remote Desktop services.
sshd, ssh-agent, Internet Connection Sharing for WSL 2's NAT, the spooler for Print to PDF and IP Helper keep running.

Decided 2026-10-19, amended on 2026-10-19 · Security › Network · `windows/roles/base.nix`, `windows/hosts/cabin-win.nix`, `windows/units/services-off.ps1`, `windows/units/smb-server-off.ps1`, `windows/units/privacy-user.ps1`

### D167

BitLocker's policy on cabin-win is declared and converges with the build: a TPM with a startup PIN of 8 or more characters, XTS-AES-256 on the system and fixed drives, a 48-digit recovery password as the one recovery method, and external DMA blocked while the PC is locked.
The PCR profile is left to Windows, which binds to PCR 0, 2, 4 and 11 on cabin, where the GPU's option ROM, signed by the UEFI CA, and Arch's certificate in `db` rule out PCR 7: a firmware flash, a VBIOS update or a new boot manager can ask for the recovery password, and Arch's key, `db` and `dbx` changes do not.
Turning it on stays the step by hand of [D75](#d75), at the console after the `dbx` and KEK rulings, with the recovery passwords in Proton Pass and BitLocker suspended before any firmware work.

Decided 2026-10-19 · Security › Boot trust · `windows/hosts/cabin-win.nix`, `docs/security/boot-trust/bitlocker-windows.md`

### D168

The shell on Windows gets what `modules/shell.nix` gives bash: eza, bat, fd, ripgrep, fzf, zoxide and dust from winget on each Windows PC, wired by a staged profile, and PSFzf 2.7.12 for fzf's Ctrl-T, Alt-C and Ctrl-R, pinned by sha256 in `install/windows/modules.pin`, so no converge calls the PowerShell Gallery.
fzf and zoxide carry the Origin flag of their Arch rows ([D13](#d13)), and oh-my-posh and gsudo are refused beside starship ([D86](#d86)) and the inbox sudo ([D170](#d170)).
yazi and btop stay in the WSL clone: yazi on Windows detects file types with Git for Windows' `file.exe` ([D108](#d108)), and btop4win fails the Community rule.

Decided 2026-10-19 · Design › Shell & bars · `packages/winget/base.txt`, `packages/register.tsv`, `install/windows/modules.pin`, `install/windows/dram-windows/shell/profile.ps1`, `windows/roles/base.nix`

### D169

Windows Terminal takes the rest of `kitty.conf`: its cell height, bold as a face, tabs as words without icons, no close confirmation or animations, the window frame in the accent, and kitty's split, focus, tab and clear keys, generated from one table in `bin/gen-windows-look.py`.
The shell marks its prompts with OSC 133 and its directory with OSC 9;9, so a duplicated pane opens where the shell is, and `look.ps1` merges the keys by id, chord and GUID, keeping my own unless a chord is kitty's.
`selectOutput` waits until it is seen working on Terminal 1.24.

Decided 2026-10-19 · Design › Shell & bars · `bin/gen-windows-look.py`, `install/windows/letterpress/wt-settings.json`, `install/windows/dram-windows/look.ps1`

### D170

The base role turns on the Sudo for Windows that 24H2 and later ship off, in its default `forceNewWindow` mode (`sudo-inbox`), where the elevated command runs in a new window.
The in-window modes stay off, since Microsoft's own page names them as an escalation path, and gsudo is refused beside it.

Decided 2026-10-19 · Platforms › Windows · `windows/units/sudo-inbox.ps1`, `windows/roles/base.nix`, `packages/register.tsv` (`winget:gerardog.gsudo`)

### D171

`explorer-quiet` keeps the desktop quiet: no Snap bar at the top edge, where it dropped under the masthead, no Snap flyout on the maximize button, since FancyZones arranges, Alt+Tab limited to windows, no Home node in Explorer's pane and no recent or frequent items in Quick access.
Clipboard history is on, as cliphist is on Arch, with its cross-device sync off ([D166](#d166)), Print opens the Snipping Tool, as it opens satty on Arch, and the drag tray is off by a community-documented value not yet seen on cabin-win's Windows build.
The desktop shows no icons, as Hyprland has none (`letterpress-look`), and `apply-live.ps1` hides them without a sign-out.

Decided 2026-10-19 · Design › Themes · `windows/units/explorer-quiet.ps1`, `windows/units/letterpress-look.ps1`, `install/windows/dram-windows/apply-live.ps1`, `windows/roles/desktop.nix`

### D172

`look.ps1` sets four of PowerToys' module switches while PowerToys is closed, as it does the colors: Text Extractor on for Win+Shift+T, Arch's OCR bind, and Grab And Move on for Alt+drag, as Hyprland's Super+drag, but off under Game Mode.
Keyboard Manager is off, since a game PC needs no low-level keyboard hook, PowerToys Run is off, since Command Palette is the launcher, and the other switches and Workspaces are left to me, as is picking FancyZones' declared layout on each monitor ([D184](#d184)).

Decided 2026-10-19, amended by [D184](#d184) on 2026-10-19 · Design › Themes · `install/windows/dram-windows/look.ps1`

### D173

Vortex, unused, left cabin-win's gaming list on 2026-10-19, and mintty comes only with Git for Windows ([D108](#d108)), so `look.ps1` runs neither step.
Both functions and both generated theme folders stay, as qBittorrent's do, for a host that has the app.

Decided 2026-10-19 · Design › Themes · `install/windows/dram-windows/look.ps1`, `docs/design/themes/windows-look.md`

### D174

Seven apps fill gaps the Arch role lists left on Windows: Monitorian for the external monitors' brightness over DDC/CI, Zotero for citations, Playnite as a trial library over the launchers, Bruno as Postman's swap, held on cabin-win until thermos is rendered, MediaInfo's GUI, WinSCP with its update check and usage statistics off, and CrystalDiskInfo's plain edition for the disks' SMART data.
ImHex, Zadig and PulseView join thermos' re-lab list.
None starts at sign-in, and Monitorian's own switch for that is allowed by `autostart.ps1` but not declared.

Decided 2026-10-19 · Security › Software supply · `packages/register.tsv`, `packages/winget/` (the desktop, college, gaming, dev, creator, sysadmin and re-lab lists), `windows/hosts/cabin-win.nix`, `install/windows/dram-windows/look.ps1`

### D175

Nine Windows candidates become `fail` rows, so no review scores them again: Everything, HWiNFO, GPU-Z and Fan Control are closed, Stellarium, Notepads and Microsoft PC Manager fail the Origin rule, Zoom is closed with much of its development in China, and RustDesk's origin is unresolved.
A course that mandates Zoom gets a waiver for its term ([D6](#d6)), and RustDesk's row decides its half of [D116](#d116): it is dropped.

Decided 2026-10-19 · Security › Software supply · `packages/register.tsv`, `docs/security/software-supply/register.md`

### D176

restic is the backup tool of each Windows PC, since borg has no Windows build: on PATH from the base list, it backs up `C:\Users\pj` with `--use-fs-snapshot` to eva by hand until the NAS, then from a scheduled task to a REST or sftp target on the NAS, with the repository password in Proton Pass beside the borg passphrase.
Kopia and Duplicati were not taken: Kopia is the larger tool, with a GUI, and Duplicati's company publishes no location and ships a proprietary tree.

Decided 2026-10-19 · Operations › Backups · [ADR 0014](0014-backups-paused-until-nas.md), `packages/winget/base.txt`, `packages/register.tsv` (`winget:restic.restic`), `docs/operations/backups/README.md`

### D177

The dev role turns on Windows Sandbox, a throwaway desktop to try an installer in before it gets a register row, and its unit counts the restart it waits for as converged, so the enable is not queued again at each run.
Dev Drive is not declared: no native toolchain is planned ([D57](#d57)).

Decided 2026-10-19 · Platforms › Windows · `windows/roles/dev.nix`, `windows/units/windows-sandbox.ps1`

### D178

The WSL clone's Windows side is the `wsl` role of the PC's build, and Microsoft's thirteen WSL Group Policy values enforce what [ADR 0021](0021-wsl-clone.md) only agreed, such as WSL 2 only, no `wsl --mount`, Microsoft's kernel, the Hyper-V firewall on and no WSL containers.
WSL is a winget package pinned in `windows/packages.nix`, not the Store's, so a bump there is its update and `dram upgrade` holds it ([D156](#d156)), and the role's units hold the clone's steady state up to the `dram-wsl-receive` task, which pulls the bundles the push stages ([D159](#d159)) two minutes after sign-in, in a hidden console, and never at a fixed hour, when the clone's VM would boot in the middle of a game.
The first build stays `wsl.ps1` by hand and `dram update` in the clone a step by hand, since both ask for the password, and a role may stage generated text files into the build (`windows.role.<role>.generated.<path>`).

Decided 2026-10-19, amended on 2026-10-19 · Platforms › WSL clone · [ADR 0021](0021-wsl-clone.md), `windows/roles/wsl.nix`, `windows/units/wsl-receive-task.ps1`, `packages/winget/wsl.txt`, `windows/packages.nix`, `windows/options.nix`, `windows/lower.nix`, `windows/hosts/cabin-win.nix`

### D179

The clone's root account is locked (`passwd -l root`): `wsl -d <distro> -u root` is the console and sshd forbids root, so a password served only `su`, and `dram doctor` warns when root is not locked, while metal keeps root's password as its console fallback.
The default user is set in the registry with `wsl --manage --set-default-user`, so a broken `/etc/wsl.conf` cannot make every shell root, and whether the disk is sparse, which `fstrim.timer` needs to give freed blocks back to C:, is reported and not set, since WSL 2.5.6 put `--set-sparse` behind `--allow-unsafe`, which neither `wsl.ps1` nor a converge passes.
`/etc/wsl.conf` and `.wslconfig` are compared without their comment lines, no unit runs `wsl --shutdown`, since WSL's VM stops by itself a minute after its last distribution and reads `.wslconfig` at its next start, and `--terminate` runs only while no distribution runs, an error from `wsl.exe` counting as one running: otherwise the unit reports pending.

Decided 2026-10-19, amended on 2026-10-19 · Platforms › WSL clone · `install/windows/dram-windows/wsl.ps1`, `system/wsl-setup.sh`, `system/wsl/fstrim.conf`, `windows/units/wsl-distro-present.ps1`, `windows/units/wsl-config.ps1`, `dotfiles/.local/bin/dram`

### D180

The Arch WSL image is pinned by URL and sha256 in `install/windows/wsl-image.pin`, which `bin/pin-wsl-image.sh` writes on the Mac after `cosign verify-blob` checks the image's Sigstore bundle against the archlinux-wsl project's CI, and `wsl.ps1` installs it with `wsl --install --from-file` after checking its hash on the PC.
The first pin, 2026.10.01.179549, carries the sha256 that Microsoft's manifest names for the same file, and the signature check runs at the next monthly bump.
Without a pin `wsl.ps1` falls back to `wsl --install archlinux` with a warning, and a hash mismatch is a refusal, never a fallback.

Decided 2026-10-19 · Security › Software supply · `install/windows/wsl-image.pin`, `bin/pin-wsl-image.sh`, `install/windows/dram-windows/wsl.ps1`, `packages/register.tsv` (`manual:archlinux-wsl`, `winget:Microsoft.WSL`)

### D181

A monthly whole-system copy of the clone is held until BitLocker is on for C: ([D75](#d75)), since an export carries `/etc/shadow` and, once backups run in the clone, the borg passphrase.
The `wsl-export-task` unit would run `wsl --export` into `C:\WSL\exports` from a task at 03:00, skip its run while the clone is in use, and keep the two newest copies.
The data-level copy is the clone's own borgmatic once the NAS exists ([ADR 0014](0014-backups-paused-until-nas.md)).

Withdrawn by [D228](#d228) on 2026-11-28 · Platforms › WSL clone · `docs/platforms/wsl/README.md`

### D182

A host's documents can be rendered in DSC 3's form (`windows.schema = "0.3"`) by `windows/render-dsc3.nix`: registry values as `Microsoft.Windows/Registry`, Script units as `Microsoft.DSC.Transitional/WindowsPowerShellScript` calling the same `units\<id>.ps1`, and packages as `Microsoft.WinGet/Package` with their version when pinned, never `useLatest`, while cabin-win stays on `"0.2"`.
`bin/winget-diff.rb --v3` finds no difference between the two forms over all 244 of cabin-win's units, and `tests/windows-dsc3.sh` checks the v3 documents against DSC's own schemas, vendored with their sha256s, all but the instance-name pattern, which refuses the dashes winget's processor takes.
The switch waits for each v3 document to pass `winget configure test` on cabin-win and for a pinned processor, since the Store's DSC package updates itself and `dsc.exe` from DSC's GitHub release, pinned by sha256, is the other way, so [ADR 0020](0020-windows-from-the-flake.md)'s 0.2 schema stands until then.

Decided 2026-10-19 · Platforms › Windows · [ADR 0020](0020-windows-from-the-flake.md), `windows/render-dsc3.nix`, `windows/options.nix`, `windows/render.nix`, `bin/render-windows.sh`, `bin/winget-diff.rb`, `tests/windows-dsc3.sh`, `tests/schemas/dsc/`, `docs/platforms/windows/renderer.md`

### D183

Start's pinned grid is declared: each Windows role names its pins in `windows/roles/<role>.nix` (`startPins`, a Start menu link or a Store app's AUMID), the render joins them in the host's role order with base first, and the desktop role writes them as the machine policy Configure Start Pins.
`applyOnce` is false, so Start takes the list again at each sign-in and a pin made by hand lasts until the next one; I kept it so once I had seen it work.
cabin-win pins seventeen apps, with Settings off the grid and Zotero added once it was installed.
A sign-in on cabin-win (26H2, build 26300) showed the first sixteen on 2026-10-19, with Start responsive, where 24H2 and 25H2 PCs have been reported on which the policy did nothing or, in its user form, left Start unresponsive.

Decided 2026-10-19, amended on 2026-10-19 · Design › Themes · `windows/options.nix`, `windows/lower.nix`, `windows/roles/desktop.nix`, `windows/roles/base.nix`, `windows/roles/college.nix`, `docs/design/themes/windows-look.md`

### D184

With GlazeWM held ([D131](#d131)), FancyZones stands in for tiling: `look.ps1` keeps a declared two-column Letterpress layout (`install/windows/fancyzones-layout.json`) among FancyZones' custom layouts while its editor and PowerToys' settings are closed, and Shift+drag drops a window into a zone.
Its spacing is 12, the gap between two windows on Hyprland, where a `gaps_in` of 6 insets each window, and since a grid has one spacing, the screen's edge gets 12 rather than `gaps_out`'s 18.
The layout is picked once per monitor in the editor (`` Win+Shift+` ``), since FancyZones keeps each monitor's choice under the monitor's device and instance id, which the repo does not write; this amends [D172](#d172), which left the layout to me.

Decided 2026-10-19 · Design › Shell & bars · `install/windows/fancyzones-layout.json`, `install/windows/dram-windows/look.ps1`, `windows/roles/desktop.nix`, `docs/design/shell-and-bars/zebar.md`

### D185

A Windows PC installed from the stick lets the Mac in from its first sign-in, keys only: `firstlogon.ps1` installs the OpenSSH server, starts sshd and ssh-agent at every boot, writes the stick's copy of the Mac's key into `administrators_authorized_keys`, makes the network Private and runs `sshd-keys-only` ([D161](#d161)), which restarts sshd at once, since its restart helper comes with the first push.
The first logon no longer waits for a key at its end, its log being the record: I set pj's password at the next sign-in and the first push follows, and OpenSSH by hand stays only for a stick without the key.

Decided 2026-10-19 · Platforms › Windows · `install/windows/dram-windows/firstlogon.ps1`, `windows/units/sshd-keys-only.ps1`, `install/windows/autounattend.xml`, `docs/platforms/windows/README.md`, `docs/security/identity/ssh.md`

### D186

The answer file keeps both ways past the Microsoft account: `HideOnlineAccountScreens` with the `LocalAccounts` block, the answer file's documented way, and the `BypassNRO` registry value beside it, since Microsoft removed `bypassnro.cmd` in build 26200.5516 and either may stop working in a later build.
`tests/windows-vm.sh` runs again after each new ISO, before the install steps name it.

Decided 2026-10-19 · Platforms › Windows · `install/windows/autounattend.xml`, `tests/windows-vm.sh`

### D187

thermos is declared and rendered (`windows/hosts/thermos.nix`, `windows/build/thermos/`) and pushed nowhere until its reset: the desktop, chat, office, college, dev, sysadmin, re-lab and wsl roles with the clone thermos-wsl, reached at its own name until it has a LAN reservation, with Proton Pass's CLI, ykman, SumatraPDF and Qalculate held as on cabin-win and usbipd-win held until [D118](#d118) is ruled.
Its own settings are Fast Startup off, BitLocker's policy as cabin-win's ([D167](#d167)), no installers from firmware tables, cabin-win's two Windows Update restart units, and the feature version held at 25H2 by three registry values.
None of cabin-win's dual-boot or desktop settings come along: the UTC clock, the boot guard, the Secure Boot opt-outs, the firmware-class block while [D112](#d112) is open, the WCH ban ([D142](#d142)), DNS over HTTPS on Ethernet, `services-off`, the time zone and the case panel.

Decided 2026-10-19 · Platforms › Windows · `windows/hosts/thermos.nix`, `packages/winget/host-thermos.txt`, `windows/build/thermos/`, `docs/platforms/windows/README.md`

### D188

thermos' power follows Arch's laptop idle rules (hypridle, logind): the screen locks at 30 minutes idle, and on battery the screen goes off and the laptop sleeps at 30 minutes, a 30-minute hibernate timeout takes it on to hibernation, and a closed lid hibernates it at once, since its sleep is Modern Standby, which drains and warms in a bag.
On AC it never sleeps or hibernates by itself, the screen goes off at 45 minutes and a closed lid sleeps, and since Windows cannot tell a docked lid from an undocked one, a docked laptop with its lid closed sleeps too.
Hibernation is on for it, and Fast Startup stays off.

Decided 2026-10-19 · Platforms › Windows · `windows/units/power-laptop.ps1`, `windows/hosts/thermos.nix`

### D189

[D60](#d60)'s half for thermos is the unit `sshd-manual`: sshd starts by hand, its firewall rule answers Private networks and the local subnet only, and keys only stays the base role's `sshd-keys-only`.
The first sign-in leaves sshd starting at every boot ([D185](#d185)), so the first push needs nobody at the laptop, and the converge turns it back to Manual without stopping a running sshd; after a restart, `Start-Service sshd` comes before a push.

Decided 2026-10-19 · Security › Identity · `windows/units/sshd-manual.ps1`, `windows/hosts/thermos.nix`, `docs/platforms/windows/operate.md`

### D190

`tests/windows-vm.sh --converge` takes the stick to a converged PC in a VM on cabin: `bin/push-windows.sh` pushes the commit to the VM's sshd on 127.0.0.1:2222 with the run's own key, a restart and a second apply follow, and `dram doctor -Json` may warn only about the boot guard, since a VM has no rEFInd, and the WSL clone and the Jagex installer, which no PC converges alone.
For it the stick's `vm-test` holds a throwaway password that `firstlogon.ps1` sets in place of mine, and each VM test carries a throwaway key as `authorized_keys`, so the first logon's OpenSSH steps run each time.
It had not run on 2026-10-19, when cabin was running Windows.

Decided 2026-10-19 · Operations › Quality · `tests/windows-vm.sh`, `tests/README.md`, `install/windows/dram-windows/firstlogon.ps1`

### D191

Where a read fails, nothing is removed: `firewall-lan` keeps each Store package's rule when the package list does not load, and `dram tidy` removes nothing without a current `build\files.sha256` and manifest, since a stale list would name as stray the scripts that tasks run from the top of `C:\ProgramData\dram` ([D155](#d155)).
`firewall-lan` drops the spare ssh rule only once the Ethernet connection reads Private, where the built-in rule admits the Mac, and `dram upgrade` upgrades nothing when a pin does not hold ([D156](#d156)).
`sshd-keys-only` puts its checked candidate in place of `sshd_config` in one step, the first time keeping Windows' own file as `sshd_config.before-dram` ([D161](#d161)).

Decided 2026-10-19 · Platforms › Windows · `windows/units/firewall-lan.ps1`, `install/windows/dram-windows/dram.ps1`, `windows/units/sshd-keys-only.ps1`

### D192

The feature units `wsl-features` and `windows-sandbox` read and set a Windows feature with `dism.exe /English`, never the DISM cmdlets, which throw "Class not registered" in the PowerShell 7 host that `winget configure` runs units in.
Exit code 3010, done with a restart pending, counts as done, as [D177](#d177) has it.

Decided 2026-10-19 · Platforms › Windows · `windows/units/wsl-features.ps1`, `windows/units/windows-sandbox.ps1`

### D193

The base unit `telemetry-tasks` disables, never deletes, 21 of Microsoft's telemetry, feedback and nag tasks, among them the Customer Experience Improvement Program's, the feedback client's, Windows Error Reporting's queue, the disk and TPM usage reports, the account-recovery and performance-feedback toasts and the tasks of removed apps, and each account's Spotlight task under `\SoftLanding\`, which `autostart.ps1` never sees.
Defender's, Windows Update's, the Store's and WSL's tasks and the Compatibility Appraiser stay off the list, and a task a build lacks passes.
The Downloaded Maps Manager, which served the removed Maps app, is Disabled (`maps-broker-off`).

Decided 2026-10-19 · Platforms › Windows · `windows/units/telemetry-tasks.ps1`, `windows/units/maps-broker-off.ps1`, `windows/roles/base.nix`, `docs/platforms/windows/debloat.md`

### D194

The base unit `windows-features-trim` removes the capabilities Windows Hello face, which cabin's camera cannot use, Steps Recorder, Math Input Panel, PowerShell ISE, OneSync and Print Management, and turns off the optional features Work Folders, Internet Printing and SMB Direct, through `dism.exe` as the feature units do ([D192](#d192)).
Virtual Machine Platform, Print to PDF, Media Playback, .NET 3.5 and Windows Sandbox stay, Legacy Windows Media Player, Internet Explorer mode and the handwriting pack stay until I rule on them, and a PC with an infrared camera drops the unit in its host file.

Decided 2026-10-19 · Platforms › Windows · `windows/units/windows-features-trim.ps1`, `windows/roles/base.nix`, `docs/platforms/windows/debloat.md`

### D195

Twelve more of Microsoft's own policies that act on Pro join the base role: no feedback prompts, Find My Device off, no advertising ID and no online speech recognition for any account, no activity feed, no search highlights, no Settings home page or online tips, Windows Error Reporting off, no offline-map downloads or map traffic from Settings, and OneDrive kept off after its uninstall.
`privacy-user` turns off the nags Settings has switches for, such as suggested content, account notifications, the finish-setup page, the Suggested and Windows Backup toasts and phone suggestions, and the language list offered to websites.

Decided 2026-10-19 · Platforms › Windows · `windows/roles/base.nix`, `windows/units/privacy-user.ps1`, `docs/platforms/windows/debloat.md`

### D196

`edge-policies` adds the twelve Edge policies Microsoft documents as acting on a local profile: no Microsoft content, default top sites or Bing chat on the new tab page, no tips for Microsoft's services, no tab-organization service, Acrobat or wallet-checkout offers or Drop, no AI-enhanced history search or local AI model, no browsing data for Windows Search, and the Experimentation and Configuration Service restricted.
Microsoft advises against restricting that service, since its configurations carry site fixes, and it is restricted because Edge is a system part here and LibreWolf the browser; five candidates that act only on iOS, Entra ID profiles or a tenant's Outlook links stay out.

Decided 2026-10-19 · Platforms › Windows · `windows/units/edge-policies.ps1`, `windows/roles/base.nix`, `docs/platforms/windows/debloat.md`

### D197

The base user unit `winget-settings` merges five keys into winget's `settings.json` and keeps every other key: no telemetry, machine-wide installers preferred where a package offers both, no install notes, the retro progress bar, and logs from warning up.
The scope is a preference, so a package with only a per-user installer still installs, and the per-user apps already installed keep their place.

Decided 2026-10-19 · Platforms › Windows · `windows/units/winget-settings.ps1`, `windows/roles/base.nix`, `docs/platforms/windows/debloat.md`

### D198

Game Bar stays on cabin-win for Win+G and the Xbox sign-in that games use, but the gaming role's `game-bar-no-dvr` turns off its background recording for pj, game capture, the record-what-happened buffer and Game DVR, since they cost frame time in every game and the NVIDIA App and OBS record when asked.
The `AllowGameDVR` policy is not used: it would lock the switch for every account.

Decided 2026-10-19 · Platforms › Windows · `windows/units/game-bar-no-dvr.ps1`, `windows/roles/gaming.nix`, `docs/toolchain/profiles/gaming.md`

### D199

`debloat.ps1` removes Edge Game Assist, Edge's in-game overlay that no policy turns off, and the runtime the removed widgets board left, and it deletes the folders and Start-menu entries of apps that left, EVGA's, the Riot Client's, Vortex's, OneDrive's, File Converter's and Google's, with the Startup-apps switch OneDrive left; an app that comes back takes its paths off `$Leftovers` first.
The debloat page's tables list `$Appx` and `$Win32` name for name, and `tests/windows-units.sh` fails when they differ.

Decided 2026-10-19 · Platforms › Windows · `install/windows/dram-windows/debloat.ps1`, `docs/platforms/windows/debloat.md`, `tests/windows-units.sh`

### D200

The privacy and debloat pass takes only Microsoft's own switches that act on Pro and touches no service beyond those its page names: disabling DiagTrack and setting `AllowTelemetry` or `ContentDeliveryAllowed` to 0 stay out, as do the policies that act only on Enterprise or Education, such as CloudContent's consumer-feature and Spotlight policies, `DisableConsumerAccountStateContent`, `ConnectedSearchUseWeb`, `RemoveDefaultMicrosoftStorePackages`, `RemoveMicrosoftCopilotApp`, `DisableGetStarted` and `DisableShareAppPromotions`.
`DisableOneSettingsDownloads` stays out, since Microsoft warns that apps may break, and O&O ShutUp10++, Sophia Script, WinUtil ([D134](#d134)) and privacy.sexy were read for coverage only, never run.

Decided 2026-10-19 · Platforms › Windows · `docs/platforms/windows/debloat.md`

### D201

A registry value carries an `undo`: `delete`, the default under a `\Policies\` key, which Windows then reads as not configured, `keep`, the default elsewhere, or the value Windows ships (`undo.data`), and the render writes beside each document an undo document with those values, staged in `build\undo\` and listed under the manifest's new `undo` key.
A Script unit may add a Clear, and 22 do, among them the fonts, the pointer, the tasks, DNS, the Windows Update, Edge and Windows AI policies, the services, SMB, the audit subcategories, sudo, NetBIOS and the firewall's logging, while `sshd-keys-only`'s leaves the keys-only file in place, with Windows' own file beside it as `sshd_config.before-dram` for a restore by hand.
Security stays on after a forget, and so do cabin-win's UTC clock and Fast Startup off, which Arch beside it needs: Memory Integrity, the driver blocklist, LSA protection, UAC's prompts, the credential and network hardening, the firmware-class and WCH bans and the Secure Boot opt-outs are `keep`, Defender's Clear keeps its hardening, and Smart App Control's says that only a reinstall turns it back on.

Decided 2026-10-19 · Platforms › Windows · `windows/options.nix`, `windows/lower.nix`, `windows/render.nix`, `windows/roles/base.nix`, `windows/hosts/cabin-win.nix`, `windows/units/` (the 22 with a Clear), `docs/platforms/windows/dram-ps1.md`

### D202

`dram forget [-DryRun] [-KeepApps]` takes dram off a Windows PC: it reverts the icons, runs each unit's Clear, last phase first, then the undo documents, removes dram's tasks, the Windows Terminal fragment and `bin` from the machine PATH, prints the apps' uninstall lines, none with `-KeepApps`, and uninstalls nothing, and deletes `C:\ProgramData\dram` last from a one-shot SYSTEM task, since a script cannot delete the folder it runs from.
`dram rollback -Apply` first undoes the units only the live release declares, then switches `build` and `build.previous` and applies when every file the release before lists is on the PC with its sha256; otherwise it prints the Mac's way back and exits 1.
Both take `-DryRun`, which prints each step and changes nothing.

Decided 2026-10-19 · Operations › dram CLI · `install/windows/dram-windows/dram.ps1`, `docs/platforms/windows/dram-ps1.md`, `docs/platforms/windows/operate.md`

### D203

`bin/forget-host.sh --windows <host>` is the Mac's half of retiring a Windows PC, after `dram forget` on it or a wipe: with `--execute`, once the host name is typed back, it removes the host file, the build, the host's list and the units only that host file names, and prints the register rows, `windows/packages.nix` entries and roles only it used, its WSL clone and the pages that name it.
It ends with `bin/render-windows.sh --check`, which, like `windows/default.nix`, accepts a repo with no Windows host left.

Decided 2026-10-19 · Platforms › Windows · `bin/forget-host.sh`, `bin/render-windows.sh`, `windows/default.nix`, `docs/records/handbook/10-teardown.md`

### D204

The base role's `dram-apply-user` task runs `dram apply -Phase 10,20,30,40 -IfStale` two minutes after pj signs in, hidden and elevated as pj, never as SYSTEM, for at most two hours and never twice at once, and phase 00 stays a step by hand, since an uninstaller there can want clicks.
`-IfStale` exits at once unless the live release was never applied, another release applied last, a named phase never ran for it, Windows' build moved since its last apply, or that apply failed over an hour ago, so a bad release never loops at each sign-in.
An apply's recorded phases gather each successful apply of the same release, so the task's 10 to 40 after a full apply leaves the release complete; this amends [D153](#d153).

Decided 2026-10-19 · Platforms › Windows · `windows/units/dram-apply-user.ps1`, `windows/roles/base.nix`, `install/windows/dram-windows/dram.ps1`, `install/windows/dram-windows/autostart.ps1`, `docs/platforms/windows/dram-ps1.md`

### D205

Phase 50, for steps that need me at the desktop, leaves `dram.ps1`, `converge.ps1`, the render and `bin/push-windows.sh`: nothing used it, and BitLocker, its one candidate, stays a step by hand ([D75](#d75)), so a manifest that names phase 50 is refused like any unknown phase.
This amends [ADR 0020](0020-windows-from-the-flake.md)'s phases, which are 00 debloat, 10 system, 20 user, 30 apps and 40 autostart.

Decided 2026-10-19 · Platforms › Windows · [ADR 0020](0020-windows-from-the-flake.md), `install/windows/dram-windows/dram.ps1`, `install/windows/dram-windows/converge.ps1`, `windows/options.nix`, `windows/render.nix`, `bin/push-windows.sh`, `docs/platforms/windows/renderer.md`

### D206

`CiTool -r`, which has Windows reread its code integrity policies once `smart-app-control-off` has written its value ([D162](#d162)), sat for ten minutes under cabin-win's first converge on 2026-10-19, so the unit runs it with no input and waits a minute at most, and Smart App Control is off from the next restart either way.

Decided 2026-10-19 · Platforms › Windows · `windows/units/smart-app-control-off.ps1`

### D207

WARDOGS leaves cabin-win: Elytra, the kernel anti-cheat Steam installed with it on 2026-10-12, is signed by Vaiiya Corporate Limited of Sheung Wan, Hong Kong, so it fails the Origin rule as XSplit VCam did ([D93](#d93)), and since [D151](#d151) no game with a kernel anti-cheat from a waived origin stays; `manual:wardogs` is a `fail` row.
I uninstall the game through Steam, and `debloat.ps1` uninstalls the Elytra Anti-Cheat Framework, whose service stayed up with no game running, wherever it is left.

Decided 2026-10-19 · Security › Software supply · `packages/register.tsv` (`manual:wardogs`), `install/windows/dram-windows/debloat.ps1`, `docs/platforms/windows/debloat.md`

### D208

Helldivers 2 stays on cabin-win under a waiver, re-checked 2027-10-19: the game and nProtect GameGuard, its kernel anti-cheat, are closed, but neither fails Origin, since Arrowhead Game Studios of Sweden makes it, Sony Interactive Entertainment publishes it and INCA Internet of South Korea signs GameGuard, which comes in the game's own folder and runs only while the game does.
Kernel shadow stacks stay in audit while it is installed ([D165](#d165)).

Decided 2026-10-19, amended by [D220](#d220) on 2026-11-28 · Security › Software supply · `packages/register.tsv` (`manual:helldivers-2`), `packages/winget/gaming.txt`, `windows/packages.nix`

### D209

A test, tool or folder is named for its subject, not for its tier: the tests become `tests/windows-push.sh`, `install-vm.sh`, `install-vm-auto.sh`, `bootstrap-vm.sh`, `rollback-vm.sh`, `yubikey-offline.sh` and `yubikey-container.sh`, the push test's fixture moves into `tests/fixtures/cabin-win/`, and the Mac's launchd job moves to `bin/mac-launchd.sh`.
[ADR 0028](0028-tidy-names.md) lists each rename with its old name.

Decided 2026-10-20 · Office of Records · [ADR 0028](0028-tidy-names.md), `tests/README.md`, `bin/mac-launchd.sh`

### D210

The boot look's setup scripts take the `<topic>-setup.sh` form the other sixteen setup scripts in `system/` already had: they become `system/boot-screens-setup.sh`, `system/refind-setup.sh` and `system/ly-setup.sh`.
The scripts that harden, maintain or enrol a host, such as `system/harden.sh`, `system/maintenance.sh` and `system/tpm2-enroll.sh`, keep names for what they do.
The pacman hooks share `system/pacman-hooks/`, `99-refind.hook` included, so "hooks" alone means the `dram apply` hooks of `system/apply-hooks.tsv`; the WSL clone's fstrim drop-in becomes `system/wsl/fstrim.conf`.
The files those scripts write onto a host keep naming the old scripts until their next real change, so the renames rewrite none of them ([ADR 0028](0028-tidy-names.md)).

Decided 2026-10-20 · Platforms › Arch Linux · [ADR 0028](0028-tidy-names.md), `system/apply-hooks.tsv`, `system/files.tsv`, `system/pacman-hooks/README.md`

### D211

The render of a host's documents in DSC 3's form ([D182](#d182)) and its test are named for DSC 3, as `tests/schemas/dsc/` is: `windows/render-dsc3.nix` and `tests/windows-dsc3.sh`, where "v3" had read as a third version of the render.
`windows.schema = "0.3"` and the `--v3` switch of `bin/winget-diff.rb` keep their spelling, since a host file and the test pass them; [ADR 0028](0028-tidy-names.md) lists the old names.

Decided 2026-10-20 · Platforms › Windows · [ADR 0028](0028-tidy-names.md), `windows/render-dsc3.nix`, `tests/windows-dsc3.sh`, `docs/platforms/windows/renderer.md`

### D212

The recipes of the `[dram]` repo live in `pkgbuilds/`, Arch's own word for them, so `packages/` alone means the lists of what a host installs and `pkgs` keeps its Nix meaning; each recipe folder keeps its package's name, and `bin/pkgs.sh` keeps the name of `dram pkgs`.
The repo's public key joins the other public keys as `keys/dram-repo.asc`.
The list packages/aur.txt, empty by policy since 2026-10-06 ([ADR 0005](0005-own-package-repo.md)), is removed with the special cases its readers kept for it: a foreign package is now accounted for only by `pkgbuilds/manifest.txt`.
The checksummed package sources, the stanza `system/pacman-dram-repo.sh` writes into `/etc/pacman.d/dram.conf` and `case-display.ps1` on cabin-win keep the old paths in their comments until their next real change ([ADR 0028](0028-tidy-names.md)).

Decided 2026-10-20 · Toolchain › Packaging · [ADR 0028](0028-tidy-names.md), `pkgbuilds/README.md`, `keys/dram-repo.asc`, `bin/pkgs.sh`

### D213

What `dram harvest` records about each Arch host and WSL clone, and the page written by hand about its hardware, live in `inventory/<host>/`, so "hosts" names only the host files that declare a machine, `modules/hosts/` and `windows/hosts/`.
`dram harvest`, `bin/harvest.sh`, `bin/diff-hosts.sh`, `bin/forget-host.sh`, `system/decommission.sh` and `bin/check.sh` §2 and §3 read and write the new folder; nothing installed on a host names it ([ADR 0028](0028-tidy-names.md)).

Decided 2026-10-20 · Platforms › Arch Linux · [ADR 0028](0028-tidy-names.md), `inventory/README.md`, `bin/harvest.sh`

### D214

The boot screens' look is one folder, `system/boot-screens/`: the house palette, the rEFInd and Plymouth themes, old and new, and `gen-boot-assets.py`, which renders their images.
The setup scripts that install them stay flat in `system/` with the other setup scripts, and the destinations on a host keep the theme's name, so nothing installed moves.
Each theme's page is the README in its folder, the Plymouth splash's included: `system/plymouth-setup.sh` installs a theme without its Markdown, so a README never reaches a UKI and an edit to it rebuilds nothing ([ADR 0028](0028-tidy-names.md)).

Decided 2026-10-20 · Design › Shell & bars · [ADR 0028](0028-tidy-names.md), `system/boot-screens/README.md`, `system/plymouth-setup.sh`, `docs/design/shell-and-bars/boot-screens.md`

### D215

The boot screens and Windows' wallpaper, lock screen and sign-in screen show the PC's name in the lower-left corner, where "pj" stood: rEFInd's menu, the Plymouth splash in the same place, and on Windows one page for the desktop and the lock screen, which the sign-in screen shows unblurred.
One PC has one name: cabin's Arch and cabin-win's Windows both show `cabin`, from `windows.pc`, which is the host without `-win` unless the host file sets it, the rule HostKeyAlias and `dram.ps1` already follow.
Each name is rendered into `system/boot-screens/host-marks/<name>/`, the theme folders keep a page with no name for a PC without one, and `bin/check.sh` §11 fails for a desktop host whose name is not rendered.
The account picture stays the "pj" seal ([D91](#d91)): it stands for the user, not the PC.
Windows stages the page as `wallpaper.png`, a new path, so both units set it again once instead of leaving Windows on the copy it cached of the old picture.
Zebar's bar shows the same name: it takes the computer name in lower case without `-win`, since one masthead serves every PC.

Decided 2026-10-20 · Design › Shell & bars · `system/boot-screens/host-marks/README.md`, `system/boot-screens/gen-boot-assets.py`, `windows/options.nix`, `docs/design/shell-and-bars/boot-screens.md`

### D216

Battle.net's waiver ([D98](#d98)) extends to cabin's Arch with the same re-check date, 2027-10-12, so World of Warcraft and Hearthstone run there as well as on cabin-win.
On Arch it runs through Lutris (GPL-3.0-or-later; lead Mathieu Comandon, Los Angeles; Arch's extra; Community 4 of 4), whose Battle.net installer makes a Wine prefix with its own runner, GE-Proton through umu, and DXVK and VKD3D, each fetched from GitHub at first use.
Lutris was on cabin before and left on 2026-10-06; it comes back with the gaming role, not on every host.
Its default installation folder is `~/games`, the data pool's games subvolume, seeded once in `~/.config/lutris/system.yml` by `modules/gaming.nix`, so no prefix lands in a `~/Games` that `dram doctor` flags.
Steam with Proton, which needs no new package, was the other way; it was not taken, because adding the installer as a non-Steam game, forcing Proton and re-pointing the shortcut after the install are all done by hand.

Decided 2026-11-28, amended by [D218](#d218) on 2026-11-28 · Security › Software supply · `packages/register.tsv` (`manual:battle.net`, `lutris`), `packages/roles/gaming.txt`, `modules/gaming.nix`, `docs/toolchain/profiles/gaming.md`

### D217

World of Warcraft add-ons come through WowUp on cabin's Arch too, as `wowup-bin` from `[dram]`: the official Linux AppImage of the plain build, pinned by the digest GitHub publishes for the release, never WowUp-CF ([D150](#d150)).
WowUp has no Arch or verified Flathub package, and the AUR's `wowup-bin` was three releases behind, so the recipe follows `rpcs3-bin`'s: the AppImage installed as it is, nothing from it run during the build.
Since 2.25 WowUp is a shell that loads newer app bundles from `WowUp/wowup-bundles` on its own, each signed with an ed25519 key built into the shell, with no setting to stop it; the pin therefore covers the shell and the first bundle, not the interface that runs, on cabin-win as here.
The add-on folder it manages is `~/games/battlenet/drive_c/Program Files (x86)/World of Warcraft/_retail_`, inside the Battle.net prefix ([D218](#d218)).

Decided 2026-11-28 · Security › Software supply · `pkgbuilds/wowup-bin/REVIEW.md`, `packages/register.tsv` (`wowup-bin`), `packages/roles/gaming.txt`

### D218

Battle.net on cabin's Arch runs through umu-launcher, not Lutris: Arch's Lutris hard-depends on `p7zip`, which `7zip` provides, a register `fail` since [D7](#d7) (its sole author is documented in Novosibirsk), and on `unzip`, waived only as winetricks' dependency; Lutris itself passes, and its row is a `fail` now so it does not come back unnoticed.
umu-launcher (GPL-3.0-only; Open Wine Components, lead GloriousEggroll in Denver; multilib; Community 4 of 4) is the runner Lutris used underneath, and it needs neither.
`dotfiles/.local/bin/battlenet` keeps the prefix in `~/games/battlenet`, as [D216](#d216) placed it, has umu fetch the newest GE-Proton, downloads Blizzard's installer on the first run and starts Battle.net on every later one; `battlenet.desktop` starts it from the launcher.
Lutris's per-game installer scripts are what this gives up: a quirk they handled is fixed in the script or by a newer GE-Proton.
`system/maintenance.sh` names a swapped-out package that comes back as another package's dependency, with what needs it, instead of suggesting `pacman -Rns`, which would refuse.

Decided 2026-11-28 · Security › Software supply · `packages/register.tsv` (`lutris`, `umu-launcher`, `manual:battle.net`), `packages/roles/gaming.txt`, `dotfiles/.local/bin/battlenet`, `modules/gaming.nix`, `system/maintenance.sh`

### D219

Hytale's waiver ([D99](#d99)) extends to cabin's Arch with the same re-check date, 2027-10-12, through Hypixel's own Linux build: a Flatpak bundle, `com.hypixel.HytaleLauncher`, that is not on Flathub and that Hypixel publishes at launcher.hytale.com with no remote, no signature and no checksum of its own.
`dotfiles/.local/bin/hytale` downloads the bundle of one launcher version, checks it against the sha256 the script pins, and installs it into the system installation, as every Flatpak here, with polkit asking once; a Flatpak remote added by `system/flatpak-setup.sh` was the other way, and Hypixel offers none.
The bundle's runtime is Flathub's `org.gnome.Platform` 49 (the GNOME Foundation, US), which passes the three rules and which `dram update` keeps current; its sandbox asks for the network, X11 and Wayland, audio and every device but for no folder, and its override keeps host and home out should a later bundle ask.
The bundle never updates itself: its origin remote has no URL, which Flatpak treats as disabled.
Its wrapper copies the launcher into `~/.var/app/com.hypixel.HytaleLauncher/data/Hytale/`, where the launcher updates itself from launcher.hytale.com, each build listed with its sha256 in `launcher.json`, and installs and updates the game, so the pin covers the first launcher only, as WowUp's covers its shell ([D217](#d217)).
Hypixel serves only the current version, so the pin moves by hand when a fresh install needs it, and `dram doctor` accepts this one app from outside Flathub.
As with Battle.net, the script comes with the gaming role and installs nothing until it is run.

Decided 2026-11-28 · Security › Software supply · `packages/register.tsv` (`winget:HypixelStudios.Hytale`), `dotfiles/.local/bin/hytale`, `modules/gaming.nix`, `dotfiles/.local/share/flatpak/overrides/com.hypixel.HytaleLauncher`, `docs/toolchain/profiles/gaming.md`

### D220

Helldivers 2's waiver ([D208](#d208)) keeps its re-check date, 2027-10-19, and its grounds change for cabin's Arch, where Steam installs the game and runs it on Proton: since patch 7.2.0 of 2026-10-20 its anti-cheat is Easy Anti-Cheat, with Proton support turned on by Arrowhead, in place of nProtect GameGuard.
Under Proton, Easy Anti-Cheat is the Linux library beside the game's Windows one, loaded into the game's own process, so no anti-cheat driver runs in the kernel; ProtonDB rates the game gold.
What stays waived is FOSS alone: the game is closed, and Origin passes (Arrowhead Game Studios, Sweden; Sony Interactive Entertainment publishes it).
Should the game move to Easy Anti-Cheat Linux v2, which Epic announced on 2026-10-14 with a root systemd service, eBPF programs and a Secure Boot and TPM gate, the waiver is ruled again.
cabin-win's side of D208 goes with the change that takes Windows off cabin.

Decided 2026-11-28 · Security › Software supply · `packages/register.tsv` (`manual:helldivers-2`), `docs/toolchain/profiles/gaming.md`

### D221

The waived game launchers, `battlenet` (Battle.net, [D216](#d216)) and `hytale` ([D219](#d219)), are linked only on a host that sets `dram.gaming.waivedLaunchers`, and only cabin does, since both waivers name cabin; the gaming role alone no longer brings them to lantern.
umu-launcher stays in the gaming role: it passes the three rules on its own.
The chat role (Mumble and Halloy) goes to lantern as well as cabin.

Decided 2026-11-28 · Security › Software supply · `modules/options.nix` (`dram.gaming.waivedLaunchers`), `modules/gaming.nix`, `modules/hosts/cabin.nix`, `modules/hosts/lantern.nix`

### D222

Windows left cabin on 2026-11-28: its disk was wiped and reused, and cabin runs Arch alone.
The Windows engine, which is `windows/`, `install/windows/`, `packages/winget/`, the Windows scripts in `bin/` and their tests and pages, leaves master, and so does the WSL host form with its two clones, cabin-wsl and thermos-wsl, which ran only inside Windows; the tag `windows-final` keeps all of it as it last stood, at 63e9b12.
thermos, the laptop with Windows 11, is not managed here; if it or another Windows PC is managed again, that work starts from the tag.
The waiver for Windows 11 and the closed software tested inside it ([D148](#d148)) lapses, and with it the Windows side of every waiver that named cabin-win or thermos.
A page may still cite a path the tag keeps: `bin/check-docs.py` resolves it there, so the decisions that name Windows' files stay checked.

Decided 2026-11-28 · Platforms · `bin/check-docs.py` (`ARCHIVED`), `docs/map.tsv`

### D223

cabin's boot chain is Arch's alone since Windows left it ([D222](#d222)): rEFInd's menu has no Windows tile, so `system/refind-setup.sh` writes neither a `firmware_bootnum` entry nor a `bootmgfw.efi` loader, `system/windows-esp-retire.sh` and its hook are gone, and `dram doctor --boot` no longer looks for Windows' ESP, its NVRAM entry or Microsoft's files on Arch's ESP ([D65](#d65) and [D66](#d66) end with it).
`dram boot-to` goes as well: its targets were Windows and the bench's Debian, Fedora and NixOS, which were never installed; the firmware's boot menu and `efibootmgr --bootnext` do the same job.
Microsoft's keys stay in db, and `system/secureboot-setup.sh` still enrolls them: the RTX 3080 Ti's option ROM is signed by Microsoft's UEFI CA, and without them cabin shows no picture before the OS.
Whether Microsoft's KEK stays beside mine is still [D71](#d71)'s question.

Decided 2026-11-28 · Security › Boot trust · `system/refind-setup.sh`, `docs/security/boot-trust/secure-boot.md`, `docs/platforms/arch/boot-chain.md`

### D224

The WSL host form leaves with the clones ([D222](#d222)): the options `dram.form` and `dram.wsl`, the platform guard, `dram receive` and the bundle it took from Windows, the doctor's wsl section, `bin/push-host.sh --wsl`, the clones' hook, units and files, `packages/wsl-skip.tsv` and `bin/check.sh` §21 are gone, and `install/lib/detect.sh` no longer asks whether it runs in WSL.
Every host is an Arch host on its own hardware, so the pseudo-role `metal` of `system/*.tsv` folds into `base`: each host runs the rows, units and hooks it ran before.
`packages/metal.txt` keeps its name, the kernel, firmware and boot chain every host reads, and `gpu = "none"` stays for a host with no driver of its own.

Decided 2026-11-28 · Platforms › Arch Linux · `install/lib/roles.sh`, `system/apply-hooks.tsv`, `system/units.tsv`, `dotfiles/.local/bin/dram`

### D225

The register drops its Windows rows with Windows ([D222](#d222)): every `winget:` and `msstore:` row, and each `manual:` row that only Windows could take: the Windows cursors, the Arch WSL image and NixOS-WSL, the case display's library, the NVIDIA App, the Jagex installer, PSFzf, the Ubisoft launcher, the Windows build of obs-backgroundremoval, and the `fail` rows for Windows-only tools and drivers.
A `manual:<name>` row is now what no list on Arch declares: `manual:battle.net`; `manual:hytale`, which takes Hytale's waiver over from `winget:HypixelStudios.Hytale` with the same verdict and date ([D219](#d219)); `manual:helldivers-2` ([D220](#d220)); the dev role's `manual:open-remote-ssh`; and the `fail` rows for what can still reach cabin's Arch through Steam, a download or a store: CurseForge's client, Millennium, SFP, Spicetify, RustDesk, Marvel Rivals, the Riot client, WARDOGS and Delta Force.
`wowup-bin` carries WowUp's ruling ([D150](#d150)) in its own note, `mtools` leaves the sysadmin role with the Windows VM test it served, and `bin/check-register.py` fails a row with any other prefix.
cabin-win's side of Helldivers 2's waiver ([D208](#d208)) lapses, as D220 said it would.

Decided 2026-11-28 · Security › Software supply · `packages/register.tsv`, `bin/check-register.py`, `tests/register-waivers.sh`, `docs/security/software-supply/register.md`

### D226

With Windows gone from cabin ([D222](#d222)), its own boot-trust steps are withdrawn: Memory Integrity ([D74](#d74)), BitLocker ([D75](#d75)) and HackBGRT on Windows' ESP ([D90](#d90)).
dbx from Arch ([D70](#d70)), the KEK ([D71](#d71)), the offline keys ([D72](#d72)) and efitools' waiver for them ([D117](#d117)) stay open, for Arch alone: db keeps Microsoft's CAs for the GPU's option ROM ([D223](#d223)), so dbx is still what keeps revoked Microsoft-signed loaders from booting, and since Windows' servicing no longer writes it, nothing keeps it current.
Their conditions on BitLocker, the anti-cheat tests and League go, and so does [D76](#d76)'s wait for a Windows medium signed with the 2023 certificates; whether dbx takes the BlackLotus revocations is D70's question now.

Decided 2026-11-28 · Security › Boot trust · [ADR 0024](0024-secure-boot-custody.md), `docs/security/boot-trust/secure-boot.md`

### D227

The open software questions that only Windows or thermos raised are withdrawn with them ([D222](#d222)): the FACEIT client ([D101](#d101)), NAPS2 ([D107](#d107)), the MSVC Build Tools ([D109](#d109)), System Informer and the Sysinternals tools ([D111](#d111)), Lenovo's firmware and utilities on thermos ([D112](#d112), [D113](#d113)), RustDesk, Moonlight and the Fortemedia driver ([D116](#d116)), usbipd-win ([D118](#d118)), and the reach of the Windows 11 waiver ([D121](#d121)), which lapsed.
[D120](#d120) keeps its bench half; its WSL half lapses.
TeamSpeak's waiver ([D46](#d46)) keeps its date and covers nothing installed now, since only Windows took the client; the bench's question about its Flatpak ([D119](#d119)) stays open.
A question of the same kind on Arch is asked again, with its own number.

Decided 2026-11-28 · Security › Software supply · [ADR 0013](0013-software-rules-and-waivers.md), `docs/security/software-supply/register.md`

### D228

The WSL clone's record ([ADR 0021](0021-wsl-clone.md)) is superseded before it was accepted, and its open and held decisions are withdrawn: the clone as the form of Arch in WSL ([D77](#d77)), the order of cabin-wsl and thermos-wsl ([D78](#d78)), and the monthly copy of the clone ([D181](#d181)).
Machine learning stays on cabin's Arch, as D78 already had it.

Decided 2026-11-28 · Platforms › WSL clone · [ADR 0021](0021-wsl-clone.md), [D224](#d224)

### D229

The look leaves Windows and stays on Arch: [ADR 0025](0025-one-look-on-every-os.md) loses its Windows half (`bin/gen-windows-look.py`, `look.ps1`, the Zebar masthead, the Windows Terminal schemes, the cursors and fonts pinned for Windows), and the held GlazeWM ([D131](#d131)) is withdrawn.
[ADR 0027](0027-case-display.md) loses its Windows half too: `dram-case-display` on Arch feeds cabin's case panel alone, and LibreHardwareMonitor and PawnIO ([D124](#d124)) left with Windows.
The palettes keep their 21 slots: the three only Windows apps read, `maroon`, `sky` and `pink`, stay beside the two nothing reads.

Decided 2026-11-28 · Design › Themes · [ADR 0025](0025-one-look-on-every-os.md), [ADR 0027](0027-case-display.md), `dotfiles/.config/themes/README.md`

### D230

The records of Windows ([ADR 0020](0020-windows-from-the-flake.md), [0023](0023-windows-own-esp-and-boot-order.md), [0026](0026-clean-windows.md)) and of the WSL clone ([0021](0021-wsl-clone.md)) are superseded by [D222](#d222) and stay, with their History, for the work that starts again from the tag `windows-final`.
`bin/gen-org-doc.py` reads a record superseded by a log decision, and the two divisions they belong to are retired in `docs/map.tsv`: they keep their decisions and draw no branch.
[ADR 0018](0018-one-flake-every-machine.md) is amended: the flake declares the Arch hosts, with no Windows or WSL row, and macOS may join it later through nix-darwin, as its lodge row has it.

Decided 2026-11-28 · Platforms · [ADR 0018](0018-one-flake-every-machine.md), `docs/map.tsv`, `bin/gen-org-doc.py`

### D231

cabin's two SATA SSDs are Arch's: the Samsung 870 EVO 2 TB, labelled `dram-backup`, holds the nightly local backups, and the Crucial MX500 1 TB, labelled `dram-bulk`, holds bulk storage: archives, ROM and ISO libraries, old recordings and a second Steam library.
The test-OS bench of [ADR 0017](0017-cabin-bench-layout.md) is dropped, with its open proposals ([D81](#d81), [D82](#d82), [D119](#d119)) and its driver choice ([D83](#d83)); test systems will run in VMs on cabin's KVM.

Decided 2026-11-28 · Platforms › Arch Linux · [ADR 0029](0029-cabin-four-disks.md), `docs/platforms/arch/disks.md`

### D232

Each SATA SSD carries a GPT with one Linux partition from 1 MiB to the end, named like the btrfs filesystem on it: `dram-bulk`, with the subvolume `@bulk` owned by the main user, and `dram-backup`, whose top level and its `<host>/` directory are root's alone.
`system/sata-disk.sh` lays either out again with sfdisk, which an installed host has where sgdisk is the ISO's, and replaces the bench's `bench-disk.sh`; it refuses a disk with anything mounted or in use on it, a `dram-*` or ESP label, Arch's ESP, or NTFS or BitLocker, and wants the disk's serial typed.

Decided 2026-11-28 · Platforms › Arch Linux · [ADR 0029](0029-cabin-four-disks.md), `system/sata-disk.sh`

### D233

`system/disks-setup.sh`, an `auto` hook on every host, mounts the SATA disks it finds by label through fstab lines by UUID: `@bulk` at `/data/bulk`, and `dram-backup`'s top level at `/backup` with zstd level 3, both `nofail` with a 10-second device timeout.
It owns only the lines under its marker comment, replaces a stale one where it stands, keeps the line of a disk that is absent, skips a mount point with a line of its own and a label two filesystems carry, and writes nothing that fails `findmnt --verify`.
It is `auto`, not `ask`, because a mistake in a `nofail` line costs a mount, never a boot or remote access.

Decided 2026-11-28 · Platforms › Arch Linux · [ADR 0029](0029-cabin-four-disks.md), `system/disks-setup.sh`, `system/apply-hooks.tsv`

### D234

Local backups resume on cabin through btrbk (GPL-3.0-or-later; Axel Burri, Digital Integrity GmbH, Zurich; Arch's extra; Community 2 of 4), whose dependencies, btrfs-progs and perl, are on every host already, with nothing beneath them that the register forbids.
Arch's `btrbk.timer` runs it nightly as root: it snapshots `@home` and `@sbctl` on the system pool and `@emulation` and `@recordings` on the data pool, and sends each incrementally to `/backup/cabin`; `@games`, `@`, the work pool and `/data/bulk` are left out.
Host-to-host backups and the NAS stay paused ([ADR 0014](0014-backups-paused-until-nas.md), amended).

Decided 2026-11-28 · Operations › Backups · [ADR 0029](0029-cabin-four-disks.md), `packages/register.tsv` (`btrbk`), `system/btrbk/btrbk.conf`

### D235

btrbk keeps every snapshot on the sources for 2 days and the first of each day for 7 days in all, and on the backup disk the newest always, with 14 daily, 8 weekly and 12 monthly.
It takes a snapshot only while the backup disk is there (`snapshot_create ondemand`), so a dead disk leaves no snapshots piling up on the sources.

Decided 2026-11-28 · Operations › Backups · `system/btrbk/btrbk.conf`

### D236

btrbk reads each source pool at its top level, through an fstab automount of `subvolid=5` at `/run/btrbk/<label>` that `system/disks-setup.sh` writes with the `local-backup` role and that unmounts after 10 idle minutes, and keeps its snapshots in `btrbk_snapshots/` at that top level, outside snapper's configurations.
A drop-in makes `btrbk.service` require `/backup` and both top levels mounted, so with the backup disk missing a run fails instead of writing into the empty mount point on `/`, and runs it at nice 19 in the idle I/O class.

Decided 2026-11-28 · Operations › Backups · `system/btrbk/btrbk-service.conf`, `system/disks-setup.sh`

### D237

A role, `local-backup`, carries btrbk: its package list, btrbk's configuration and drop-in in `system/files.tsv`, and `btrbk.timer` in `system/units.tsv`, since those tables scope a row by role, not by host.
cabin alone has it, and `system/disks-setup.sh` skips btrbk on a host whose name is not the one in the configuration's target.

Decided 2026-11-28 · Platforms › Arch Linux · `packages/roles/local-backup.txt`, `modules/hosts/cabin.nix`

### D238

`dram doctor`'s backup section checks btrbk on a host with the `local-backup` role: the timer enabled, its last run and when it last fired, and the newest backup of each source in `/backup/<host>`, with a warning after 2 days, which needs root and runs only when sudo asks for no password; on every host whose fstab has them, `/backup` and `/data/bulk` mounted, with a warning below 15 % free.
Its borgmatic lines stay, for the host-to-host backups paused until the NAS.
mbuffer, which btrbk's `--progress` needs, is not added: its author publishes no location, so its Origin waits for a ruling, and the first run is `btrbk -v run`.

Decided 2026-11-28 · Operations › Backups · `dotfiles/.local/bin/dram` (`doctor_backup_local`), `tests/sata-disks.sh`

### D239

macOS carries a FOSS waiver for lodge alone, re-checked 2027-11-28: it is Apple's closed OS (Apple Inc., Cupertino, US), so Origin passes, and no FOSS OS runs on the M4 Pro (as of 2026-11, Asahi Linux has no installer and no GPU driver for the M4).
`packages/brew/Brewfile` declares the register's `macos` row, so `bin/check-register.py` warns 30 days ahead and fails the day after, on a `Mac:` line of its own.
The docker-desktop and visual-studio-code casks are `fail` rows: both left lodge on 2026-11-28, for Colima ([ADR 0015](0015-containers-podman.md)) and VSCodium ([D4](#d4)).

Decided 2026-11-28 · Security › Software supply · `packages/register.tsv` (`macos`, `cask:docker-desktop`, `cask:visual-studio-code`), [ADR 0030](0030-mac-user-layer.md)

### D240

The Mac's Homebrew is declared in `packages/brew/Brewfile`: git, Python 3.14, shellcheck, shfmt and gh for the checks and the releases; QEMU and swtpm for the VM tests; Colima, the docker CLI and docker-credential-helper for the containers; and the kitty cask.
Each line is one `brew` or `cask` from Homebrew's own repositories, with a `brew:` or `cask:` register row that twins its Arch row where there is one; `homebrew` itself passes.
What I install for anything else stays outside the list.
`bin/mac-brew.sh` names what is missing and what was installed by hand, and `--apply` runs `brew bundle install --no-upgrade` with analytics off; nothing is ever removed by it.

Decided 2026-11-28 · Platforms › macOS · `packages/brew/Brewfile`, `bin/mac-brew.sh`, `bin/check-register.py`, [ADR 0030](0030-mac-user-layer.md)

### D241

lodge's user layer is `homeConfigurations."pj@lodge"`: Home Manager standalone for aarch64-darwin, built from `modules/macs/lodge.nix`, the hosts' modules and `modules/mac.nix`; there is no nix-darwin.
Nix comes only after the Mac's move to macOS 27, from the upstream installer `install/nix-install.sha256` pins, never Determinate's, whose daemon is closed.
`bin/mac-switch.sh` alone applies it: it finds the Mac by its `LocalHostName`, works only from `~/git/dotfiles`, and runs the pinned home-manager through `nix run`.
Apple's bash 3.2 stays first on PATH, so the Mac keeps testing what its scripts run under: `programs.bash.package = null` with bash 5 linked off PATH for kitty, an assertion that bars a bash or a GNU tool from the profile, and `bin/check.sh` and `bin/release.sh` running under `/bin/bash` with `/bin` first.
The Mac keeps its own `~/.ssh/config` and Apple's ssh-agent.

Decided 2026-11-28 · Platforms › macOS · [ADR 0030](0030-mac-user-layer.md), [ADR 0018](0018-one-flake-every-machine.md), `flake.nix`, `modules/mac.nix`, `bin/mac-switch.sh`, `bin/check.sh`, `bin/release.sh`

### D242

The Mac's login shell stays `/bin/zsh` or `/bin/bash`, never a `/nix` path, so a Nix store that fails to mount after a macOS update still leaves a shell; `bin/mac-switch.sh` refuses to run while the login shell is a `/nix` path.
kitty starts bash 5 through `dotfiles/.config/kitty/macos/bash`, which falls back to the login shell, and with the store unmounted kitty, its settings out of reach, runs the login shell with its defaults.
`~/.bashrc` sources Nix's profile itself, so a macOS update that resets `/etc/zshrc` and `/etc/bashrc` does not drop Nix from bash's PATH.

Decided 2026-11-28 · Platforms › macOS · [ADR 0030](0030-mac-user-layer.md), `dotfiles/.config/kitty/macos/`, `modules/mac.nix`, `bin/mac-switch.sh`

### D243

An upgrade is rehearsed on cabin before a risky one reaches a host (a kernel, systemd, NVIDIA or Hyprland jump, or after a long absence): `tests/upgrade-rehearsal.sh` installs a replica of the host's record, `inventory/<host>/packages/versions.lock`, with `install/arch-install.sh` from the Arch Linux Archive day the record matches best, adds the real `[dram]` packages from `/srv/dram`, then runs the keyring and `pacman -Syu` as `dram update` does, boots the result and checks it against the boot before.
The replica is kept per host and day, and each rehearsal runs on an overlay of it; the T2 disk was rejected, since its 12 GiB system pool cannot hold cabin's 25 GiB and its install day would mean downgrading the base system.
The replica boots Secure Boot firmware in Setup Mode with swtpm, as T3 does, so `sbctl` signs during the upgrade as it does on cabin.
It proves packages and boot, not the desktop: no NVIDIA, gamescope or Hyprland session runs in the guest.
The four VM tests run under KVM with the host's CPU where `/dev/kvm` opens, and under TCG as before on the Mac (`tests/lib/vm-host.sh`).

Decided 2026-11-29 · Operations › Quality · `tests/upgrade-rehearsal.sh`, `tests/lib/vm-host.sh`, `tests/lib/rehearsal-plan.py`, `tests/README.md`

### D244

expect joins the sysadmin role, with the Community flag: the VM tests answer the installer's and ssh's prompts with it, and no list installed it on cabin.
Its licence is a public-domain notice, its author Don Libes (US), and the Tcl community keeps it; it depends on tcl alone, and its last release is of 2018.

Decided 2026-11-29 · Security › Software supply · `packages/roles/sysadmin.txt`, `packages/register.tsv` (`expect`)

### D245

The docs drop the org chart: `docs/map.tsv` and its per-file rules, the chart on the front page and in `docs/README.md`, and the decision index's "By division" table go, and the docs folders are plain topics, each with one index page.
The pages that restated another source go with their generators: the command reference page (each script's `--help` is the reference, and `bin/check.sh` §13 keeps it truthful), the catalogue page (each README's fact box is the record), the pages on check.sh and the changelog, the frozen history pages, and every template but the module README's.
What is not done yet lives on one page, `docs/open.md`, each item with its date and what closes it, and no page keeps a Status section of its own.
A decision still names its topic, which `bin/gen-org-doc.py` checks against the docs folders and the topics that left: Windows, the WSL clone and the bench OSes.
`bin/release.sh` warns about each commit without a `Changelog:` trailer instead of letting it count as Changed in silence.

Decided 2026-11-29 · Office of Records · `docs/README.md`, `docs/open.md`, `bin/gen-org-doc.py`, `bin/check-docs.py`, `bin/release.sh`

