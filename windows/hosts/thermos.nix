{ ... }:

# thermos - the travel laptop, a Lenovo ThinkPad L14 Gen 1 AMD (Ryzen 5 PRO 4650U, 32 GB, a
# 512 GB NVMe) with Windows 11 Pro 25H2 alone on its disk (docs/platforms/windows/README.md#thermos).
# Rendered by bin/render-windows.sh into windows/build/thermos/; once the laptop is reset from
# the stick, bin/push-windows.sh thermos puts it on the PC for dram.ps1. Nothing is pushed yet.
#   Disk:  the NVMe alone; no Arch beside it, so none of cabin-win's dual-boot settings
#   Reach: Windows' OpenSSH at the name below, HostKeyAlias thermos, keys only; sshd starts by
#          hand (decisions/log.md#d60, #d189), so `Start-Service sshd` on the laptop before a push
#
# base is implicit; host-thermos (packages/winget/host-thermos.txt, empty for now, and the
# settings below) comes with the host. Its own settings are a laptop's: Fast Startup off,
# hibernation on and used on battery (power-laptop), Windows Update's version and restarts,
# sshd started by hand, BitLocker's policy for the TPM-and-PIN step done by hand, and no
# installers from firmware tables. Not here, unlike cabin-win: the UTC clock (no other OS reads
# the hardware clock), the boot guard and the Secure Boot opt-outs (Windows keeps its own Secure
# Boot servicing), the firmware block (Lenovo's BIOS and EC updates come through Windows
# Update while decisions/log.md#d112 is open), the WCH driver ban (re-lab hands a CH341A to
# the clone; decisions/log.md#d142), DNS over HTTPS pinned to an Ethernet adapter (a laptop
# roams Wi-Fi and captive portals), cabin-win's services-off (a laptop on other networks may
# want SSDP or UPnP; decided once this one has converged), the time zone (the answer file's US
# Eastern; a laptop may travel), the case panel.
{
  windows = {
    host = "thermos";
    roles = [ "desktop" "chat" "office" "college" "dev" "sysadmin" "re-lab" "wsl" ];   # one line, as on Arch (decisions/log.md#d52)
    address = "thermos";   # its own name on the LAN: no reservation yet (decisions/0021)
    user = "pj";
    wsl.clone = "thermos-wsl";   # the Arch clone this laptop carries (modules/hosts/thermos-wsl.nix; the wsl role)
    # listed by its roles, not installed here yet (remove a line to install it)
    hold = [
      "winget:Proton.ProtonPass.CLI"
      "winget:Yubico.YubiKeyManagerCLI"
      "winget:SumatraPDF.SumatraPDF"
      "winget:Qalculate.Qalculate"
      "winget:dorssel.usbipd-win"   # until its waiver is ruled (decisions/log.md#d118)
    ];
  };

  windows.role.host-thermos = {
    registry = {
      # --- a laptop alone on its disk (a forget turns Fast Startup back on, as Windows ships it;
      # the BitLocker and Windows Update policies below go back to not configured) ---------
      no-fast-startup = {
        description = "Fast Startup off: a shut-down laptop is off, not half hibernated with its drivers and the clone's disk mid-state";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Session Manager\Power'';
        name = "HiberbootEnabled"; type = "Dword"; data = "0";
        undo.data = "1";
      };
      no-auto-device-encryption = {
        description = "no automatic device encryption (TPM alone, its key in a Microsoft account): BitLocker is turned on by hand with a TPM and a PIN";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\BitLocker'';
        name = "PreventDeviceEncryption"; type = "Dword"; data = "1";
      };
      no-firmware-installers = {
        description = "Windows runs nothing a firmware table hands it (WPBT; Lenovo has shipped software that way)";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Session Manager'';
        name = "DisableWpbtExecution"; type = "Dword"; data = "1";
      };
      # --- BitLocker's policy, as cabin-win's (docs/security/boot-trust/bitlocker-windows.md):
      # TPM and a startup PIN required, XTS-AES-256, a 48-digit recovery password as the one
      # recovery method (it goes to Proton Pass), new DMA devices shut out while locked. The
      # step that encrypts is by hand at the laptop; nothing here encrypts anything ---
      bitlocker-advanced-startup = {
        description = "BitLocker requires additional authentication at startup";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "UseAdvancedStartup"; type = "Dword"; data = "1";
      };
      bitlocker-tpm-required = {
        description = "no BitLocker without a TPM";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "EnableBDEWithNoTPM"; type = "Dword"; data = "0";
      };
      bitlocker-no-tpm-only = {
        description = "the TPM alone is not allowed as the protector (0: do not allow)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "UseTPM"; type = "Dword"; data = "0";
      };
      bitlocker-tpm-pin = {
        description = "a startup PIN with the TPM is required (1: require)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "UseTPMPIN"; type = "Dword"; data = "1";
      };
      bitlocker-no-tpm-key = {
        description = "no USB startup key with the TPM";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "UseTPMKey"; type = "Dword"; data = "0";
      };
      bitlocker-no-tpm-key-pin = {
        description = "no USB startup key and PIN with the TPM";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "UseTPMKeyPIN"; type = "Dword"; data = "0";
      };
      bitlocker-enhanced-pin = {
        description = "the startup PIN may hold letters and symbols (typed on a US layout at boot)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "UseEnhancedPin"; type = "Dword"; data = "1";
      };
      bitlocker-min-pin = {
        description = "the startup PIN has at least 8 characters";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "MinimumPIN"; type = "Dword"; data = "8";
      };
      bitlocker-os-xts-256 = {
        description = "the OS drive encrypts with XTS-AES-256 (7)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "EncryptionMethodWithXtsOs"; type = "Dword"; data = "7";
      };
      bitlocker-fixed-xts-256 = {
        description = "fixed data drives encrypt with XTS-AES-256 (7)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "EncryptionMethodWithXtsFdv"; type = "Dword"; data = "7";
      };
      bitlocker-os-recovery = {
        description = "how the OS drive is recovered is set by policy";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "OSRecovery"; type = "Dword"; data = "1";
      };
      bitlocker-os-recovery-password = {
        description = "a 48-digit recovery password is required (2); it goes to Proton Pass";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "OSRecoveryPassword"; type = "Dword"; data = "2";
      };
      bitlocker-os-no-recovery-key = {
        description = "no recovery key on a USB drive (0: do not allow)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "OSRecoveryKey"; type = "Dword"; data = "0";
      };
      bitlocker-os-no-dra = {
        description = "no data recovery certificate (a DRA; there is no domain to issue one)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "OSManageDRA"; type = "Dword"; data = "0";
      };
      bitlocker-os-no-ad-backup = {
        description = "no recovery information backed up to Active Directory (there is none)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "OSActiveDirectoryBackup"; type = "Dword"; data = "0";
      };
      bitlocker-os-no-ad-backup-required = {
        description = "BitLocker does not wait for an Active Directory backup";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "OSRequireActiveDirectoryBackup"; type = "Dword"; data = "0";
      };
      bitlocker-os-recovery-page = {
        description = "the recovery options page is shown when BitLocker is turned on (0: not hidden)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "OSHideRecoveryPage"; type = "Dword"; data = "0";
      };
      bitlocker-no-dma-under-lock = {
        description = "new external DMA devices get no access while the laptop is locked";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FVE'';
        name = "DisableExternalDMAUnderLock"; type = "Dword"; data = "1";
      };
      # --- Windows' feature version held where the laptop is, 25H2, until this line moves, as
      # cabin-win's unit windows-update-feature-pin holds 26H2; data here rather than a copy
      # of that unit, whose version is written in its PowerShell ---
      windows-update-target-release = {
        description = "Windows Update holds the feature version named below (TargetReleaseVersion)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'';
        name = "TargetReleaseVersion"; type = "Dword"; data = "1";
      };
      windows-update-product-version = {
        description = "the product the held version belongs to: Windows 11";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'';
        name = "ProductVersion"; type = "String"; data = "Windows 11";
      };
      windows-update-feature-version = {
        description = "Windows 11 stays on 25H2, the version thermos runs, until this line moves";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'';
        name = "TargetReleaseVersionInfo"; type = "String"; data = "25H2";
      };
    };
    script = {
      power-laptop = {
        description = "as Arch's hypridle on a laptop: the screen locks at 30 min idle; on battery the laptop sleeps at 30 min idle and hibernates on a 30-minute timeout, and a closed lid hibernates it; on AC it never sleeps by itself, the screen goes off at 45 min and a closed lid sleeps; hibernation on";
        elevated = true;
      };
      # --- Windows Update as on cabin-win, the same two units: monthly updates install by
      # themselves, a restart waits for pj ---
      windows-update-active-hours = {
        description = "active hours 08:00 to 02:00 (18 hours, the most Windows allows): no update restart inside them";
        elevated = true;
      };
      windows-update-no-restart-signed-in = {
        description = "updates download and install by themselves, but Windows never restarts for them while pj is signed in (option 4, the one that restart rule needs)";
        elevated = true;
      };
      # --- sshd by hand, its rule for the local subnet (decisions/log.md#d60, #d189); keys only is
      # the base role's sshd-keys-only ---
      sshd-manual = {
        description = "sshd starts by hand (Manual) and its firewall rule answers Private networks and the local subnet only; a running sshd is left running";
        elevated = true;
      };
    };
  };
}
