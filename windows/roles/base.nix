{ repo, wlib, ... }:

# base - every Windows PC of the repo (docs/platforms/windows/renderer.md; its apps are
# packages/winget/base.txt): Microsoft's own privacy switches (Windows AI, activity history,
# peer downloads, typing and speech data, feedback and error reports, Settings' nags, offline
# maps, OneDrive, Edge's nags; Edge itself stays),
# the hardening beside Arch's harden.sh (sshd keys only, Smart App Control off, Defender, the
# firewall, the credential, logging and network baselines), a few comforts, the shell (PowerShell
# 7, starship, the CLI staples eza/bat/fd/ripgrep/fzf/zoxide/dust and PSFzf, the inbox sudo) and
# Windows Terminal for every console app, and the keyboard (US and Russian, Left Alt+Shift as on
# Arch). The converge's own passes are base too: debloat.ps1 (what must not be there, with
# --debloat) and autostart.ps1 (what may start by itself), converge.ps1, which applies the build,
# and the sign-in task that applies it again when the PC has drifted from it (dram-apply-user).
# Start's first two pins are base's: the terminal and the file manager.
{
  windows.role.base = {
    steps = {
      "debloat.ps1" = { source = repo + "/install/windows/dram-windows/debloat.ps1"; phase = "00"; when = "debloat"; };
      "autostart.ps1" = { source = repo + "/install/windows/dram-windows/autostart.ps1"; phase = "40"; };
    };
    files = {
      "converge.ps1".source = repo + "/install/windows/dram-windows/converge.ps1";
      # run by the one-shot SYSTEM task the unit sshd-keys-only registers, after the converge
      "sshd-restart.ps1".source = repo + "/install/windows/dram-windows/sshd-restart.ps1";
      # Arch's own prompt, byte for byte (starship-config points STARSHIP_CONFIG at it)
      "starship.toml".source = repo + "/dotfiles/.config/starship.toml";
      # the shell's profile body, byte for byte: the stub look.ps1 writes to the user's profile
      # dot-sources it (docs/design/shell-and-bars/terminal.md#windows)
      "shell/profile.ps1".source = repo + "/install/windows/dram-windows/shell/profile.ps1";
    } // wlib.psmodules;   # the pinned PowerShell Gallery packages (install/windows/modules.pin)
    # Start's pins, first on every PC (the desktop role's start-pins units write every role's):
    # Windows Terminal, and File Explorer by pj's own link, as Microsoft's example pins it
    startPins = [
      { aumid = "Microsoft.WindowsTerminal_8wekyb3d8bbwe!App"; }
      { link = ''%APPDATA%\Microsoft\Windows\Start Menu\Programs\File Explorer.lnk''; }
    ];
    registry = {
      # --- privacy -----------------------------------------------------------------------
      telemetry-required = {
        description = "diagnostic data at required only";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\DataCollection'';
        name = "AllowTelemetry"; type = "Dword"; data = "1";
      };
      # The machine's half: Microsoft's own switches, each documented to act on Pro (the
      # Enterprise-only ones are no-ops here and stay out). Nothing is uninstalled for them, no
      # service is touched but the AI fabric's and the Maps broker's, and Defender keeps its
      # cloud protection and sample submission as shipped.
      activity-history-off = {
        description = "no activity history published (the record Windows keeps of the apps and files used)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\System'';
        name = "PublishUserActivities"; type = "Dword"; data = "0";
      };
      activity-history-off-upload = {
        description = "no activity history uploaded to Microsoft";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\System'';
        name = "UploadUserActivities"; type = "Dword"; data = "0";
      };
      activity-feed-off = {
        description = "no activity feed (the third of Microsoft's three activity-history switches)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\System'';
        name = "EnableActivityFeed"; type = "Dword"; data = "0";
      };
      delivery-optimization-http-only = {
        description = "updates and Store apps download from Microsoft alone, never from or for other PCs (Delivery Optimization over HTTP only)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'';
        name = "DODownloadMode"; type = "Dword"; data = "0";
      };
      no-device-metadata = {
        description = "no device companion apps or icons fetched for new hardware (the way MSI's and Lenovo's helpers arrive); drivers still come from Windows Update";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Device Metadata'';
        name = "PreventDeviceMetadataFromNetwork"; type = "Dword"; data = "1";
      };
      powershell-telemetry-off = {
        description = "PowerShell 7 sends no telemetry (a machine environment variable, read by each new session)";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Session Manager\Environment'';
        name = "POWERSHELL_TELEMETRY_OPTOUT"; type = "String"; data = "1";
        undo = "delete";
      };
      windows-ai-user = {
        description = "no Click to Do for this user either (the policy's per-user half)";
        key = ''HKEY_CURRENT_USER\Software\Policies\Microsoft\Windows\WindowsAI'';
        name = "DisableClickToDo"; type = "Dword"; data = "1";
      };
      # --- the rest of Microsoft's switches a desktop with a local account needs, each documented to
      # act on Pro (Policy CSP's edition tables, or an ADMX with no edition limit): feedback
      # prompts, Find My Device, the advertising ID and online speech for every account, search
      # highlights, the Settings home page and its online tips, Windows Error Reporting, offline
      # maps and OneDrive. Their Enterprise-only neighbors (the CloudContent consumer-feature and
      # Spotlight policies, DisableConsumerAccountStateContent, ConnectedSearchUseWeb,
      # AllowTelemetry 0) do nothing on Pro and stay out ---
      feedback-notifications-off = {
        description = "Windows asks for no feedback (the machine half of privacy-user's feedback rule)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\DataCollection'';
        name = "DoNotShowFeedbackNotifications"; type = "Dword"; data = "1";
      };
      find-my-device-off = {
        description = "Find My Device off (a local account has nothing to find the PC with)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\FindMyDevice'';
        name = "AllowFindMyDevice"; type = "Dword"; data = "0";
      };
      advertising-id-policy = {
        description = "no advertising ID for any account (privacy-user turns pj's off; this is the machine policy)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo'';
        name = "DisabledByGroupPolicy"; type = "Dword"; data = "1";
      };
      input-personalization-off = {
        description = "online speech recognition off for every account, and nobody can turn it on (privacy-user turns pj's off; this is the machine policy)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\InputPersonalization'';
        name = "AllowInputPersonalization"; type = "Dword"; data = "0";
      };
      search-highlights-off = {
        description = "no search highlights in Start's search box or search home";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Windows Search'';
        name = "EnableDynamicContentInWSB"; type = "Dword"; data = "0";
      };
      settings-no-home = {
        description = "Settings has no Home page with its account and Microsoft 365 cards, and opens on System";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'';
        name = "SettingsPageVisibility"; type = "String"; data = "hide:home";
      };
      settings-no-online-tips = {
        description = "Settings fetches no online tips or help content";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'';
        name = "AllowOnlineTips"; type = "Dword"; data = "0";
      };
      wer-off = {
        description = "Windows Error Reporting off: no problem reports collected or sent, no solutions looked up (a stop error's memory dump is still written)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting'';
        name = "Disabled"; type = "Dword"; data = "1";
      };
      maps-no-download = {
        description = "no offline maps downloaded or updated (the Maps app is gone)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Maps'';
        name = "AutoDownloadAndUpdateMapData"; type = "Dword"; data = "0";
      };
      maps-no-settings-traffic = {
        description = "the Offline maps page in Settings makes no network calls of its own";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Maps'';
        name = "AllowUntriggeredNetworkTrafficOnSettingsPage"; type = "Dword"; data = "0";
      };
      onedrive-off = {
        description = "OneDrive kept off: no file sync, no OneDrive in Explorer or the file pickers, whatever a new account or a feature update sets up (debloat.ps1 uninstalls the app)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\OneDrive'';
        name = "DisableFileSyncNGSC"; type = "Dword"; data = "1";
      };
      # --- the network and Defender ---
      llmnr-off = {
        description = "no LLMNR name queries broadcast on the network, as Arch's harden.sh";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient'';
        name = "EnableMulticast"; type = "Dword"; data = "0";
      };
      # mDNS off too, by Microsoft's own 26H2 policy, as Arch's MulticastDNS=no: *.local names stop
      # resolving (nothing here uses them); LocalSend finds peers by its own multicast, and Spotify
      # and Edge cast through their own sockets. firewall-lan turns the mDNS rule group off with it.
      mdns-off = {
        description = "no mDNS queries or answers (Windows' multicast DNS off, as Arch's MulticastDNS=no); its firewall group goes with it";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient'';
        name = "EnableMDNS"; type = "Dword"; data = "0";
      };
      # --- the network surfaces a desktop on one LAN never serves, declared off by policy (each
      # on Pro): proxy auto-detection (WPAD; the per-user half is in privacy-user, Edge's in
      # edge-policies), the Connected Devices Platform listener and the cross-device clipboard,
      # Remote Desktop and Remote Assistance, WinRM's service and client, anonymous RPC, the
      # print spooler's network endpoint and driver installs, the network map (LLTD) and Windows
      # Connect Now. The services behind some of them are Disabled by the host unit services-off ---
      wpad-off = {
        description = "no proxy auto-detection (WPAD) for WinHTTP callers: a spoofed proxy on the LAN gets no traffic";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Internet Settings\WinHttp'';
        name = "DisableWpad"; type = "Dword"; data = "1";
      };
      cdp-off = {
        description = "no Connected Devices Platform (Nearby Share, Phone Link, Continue on PC): its listener on port 5040 goes";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\System'';
        name = "EnableCdp"; type = "Dword"; data = "0";
      };
      cross-device-clipboard-off = {
        description = "no clipboard shared across devices";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\System'';
        name = "AllowCrossDeviceClipboard"; type = "Dword"; data = "0";
      };
      rdp-off = {
        description = "Remote Desktop off by policy (OpenSSH is the way in)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services'';
        name = "fDenyTSConnections"; type = "Dword"; data = "1";
      };
      remote-assistance-off = {
        description = "no solicited Remote Assistance";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services'';
        name = "fAllowToGetHelp"; type = "Dword"; data = "0";
      };
      remote-assistance-no-unsolicited = {
        description = "no unsolicited Remote Assistance offers";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services'';
        name = "fAllowUnsolicited"; type = "Dword"; data = "0";
      };
      winrm-service-no-autoconfig = {
        description = "the WinRM service never configures its listener by itself";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WinRM\Service'';
        name = "AllowAutoConfig"; type = "Dword"; data = "0";
      };
      winrm-service-no-basic = {
        description = "the WinRM service takes no Basic authentication";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WinRM\Service'';
        name = "AllowBasic"; type = "Dword"; data = "0";
      };
      winrm-service-no-unencrypted = {
        description = "the WinRM service takes no unencrypted traffic";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WinRM\Service'';
        name = "AllowUnencryptedTraffic"; type = "Dword"; data = "0";
      };
      winrm-client-no-basic = {
        description = "the WinRM client uses no Basic authentication";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WinRM\Client'';
        name = "AllowBasic"; type = "Dword"; data = "0";
      };
      winrm-client-no-digest = {
        description = "the WinRM client uses no Digest authentication";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WinRM\Client'';
        name = "AllowDigest"; type = "Dword"; data = "0";
      };
      winrm-client-no-unencrypted = {
        description = "the WinRM client sends no unencrypted traffic";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WinRM\Client'';
        name = "AllowUnencryptedTraffic"; type = "Dword"; data = "0";
      };
      rpc-authenticated-only = {
        description = "the RPC endpoint mapper (port 135) answers authenticated clients only";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows NT\Rpc'';
        name = "RestrictRemoteClients"; type = "Dword"; data = "1";
      };
      spooler-no-remote-rpc = {
        description = "the print spooler accepts no client connections over RPC (Print to PDF is local)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows NT\Printers'';
        name = "RegisterSpoolerRemoteRpcEndPoint"; type = "Dword"; data = "2";
      };
      print-driver-install-admins-only = {
        description = "only an administrator installs a print driver (Point and Print; the default, declared)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows NT\Printers\PointAndPrint'';
        name = "RestrictDriverInstallationToAdministrators"; type = "Dword"; data = "1";
      };
      lltd-mapper-off = {
        description = "no Link-Layer Topology Discovery mapping (the network map)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\LLTD'';
        name = "EnableLLTDIO"; type = "Dword"; data = "0";
      };
      lltd-responder-off = {
        description = "this PC answers no Link-Layer Topology Discovery mapper";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\LLTD'';
        name = "EnableRspndr"; type = "Dword"; data = "0";
      };
      wcn-registrars-off = {
        description = "no Windows Connect Now registrars (wireless setup over the network or USB)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WCN\Registrars'';
        name = "EnableRegistrars"; type = "Dword"; data = "0";
      };
      wcn-ui-off = {
        description = "no Windows Connect Now wizards";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WCN\UI'';
        name = "DisableWcnUi"; type = "Dword"; data = "1";
      };
      defender-pua-block = {
        description = "Defender blocks potentially unwanted apps (bundlers, adware, miners) by its own policy; Protection history lists what it stopped";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows Defender'';
        name = "PUAProtection"; type = "Dword"; data = "1";
      };
      # --- the kernel's own guards, declared so they stay (decisions/log.md#d152): Memory
      # Integrity keeps unsigned or known-bad drivers out of the kernel (a restart turns it on),
      # the vulnerable-driver blocklist names the known-bad ones, and LSA runs protected, so
      # nothing reads the sign-in secrets out of it (2: no firmware lock, Arch owns the firmware).
      # A forget keeps all three: security stays on after dram leaves ---
      memory-integrity = {
        description = "Memory Integrity (hypervisor-protected code integrity): only signed, allowed drivers run in the kernel";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'';
        name = "Enabled"; type = "Dword"; data = "1";
        undo = "keep";
      };
      vulnerable-driver-blocklist = {
        description = "Microsoft's blocklist of vulnerable drivers stays on";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\CI\Config'';
        name = "VulnerableDriverBlocklistEnable"; type = "Dword"; data = "1";
        undo = "keep";
      };
      lsa-protected = {
        description = "LSA runs as a protected process (no firmware lock), so its sign-in secrets cannot be read out of it";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Lsa'';
        name = "RunAsPPL"; type = "Dword"; data = "2";
        undo = "keep";
      };
      # --- credentials and anonymous access: Microsoft's security baseline for a workstation,
      # each a Security Option that acts on Pro, none with a cost on a standalone PC. NTLMv2 only,
      # no anonymous enumeration or remote SAM reads, 128-bit NTLM sessions, no plaintext
      # credentials kept for WDigest, and UAC that asks for consent at every elevation, Windows'
      # own tools included (ConsentPromptBehaviorAdmin 2, where 5 asks only for other binaries).
      # A forget keeps them all, the two UAC prompts under \Policies\ included ---
      lm-compatibility-ntlmv2-only = {
        description = "NTLMv2 only, and LM and NTLM refused (LmCompatibilityLevel 5)";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Lsa'';
        name = "LmCompatibilityLevel"; type = "Dword"; data = "5";
      };
      restrict-anonymous = {
        description = "no anonymous enumeration of accounts and shares";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Lsa'';
        name = "RestrictAnonymous"; type = "Dword"; data = "1";
      };
      restrict-remote-sam = {
        description = "remote calls to the account database (SAM) allowed to administrators only";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Lsa'';
        name = "RestrictRemoteSAM"; type = "String"; data = "O:BAG:BAD:(A;;RC;;;BA)";
      };
      audit-subcategories-win = {
        description = "the audit subcategories (the unit audit-policy) override the legacy category settings";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Lsa'';
        name = "SCENoApplyLegacyAuditPolicy"; type = "Dword"; data = "1";
      };
      ntlm-min-client-sec = {
        description = "NTLM SSP clients require NTLMv2 session security and 128-bit encryption";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Lsa\MSV1_0'';
        name = "NTLMMinClientSec"; type = "Dword"; data = "537395200";
      };
      ntlm-min-server-sec = {
        description = "NTLM SSP servers require NTLMv2 session security and 128-bit encryption";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Lsa\MSV1_0'';
        name = "NTLMMinServerSec"; type = "Dword"; data = "537395200";
      };
      no-null-session-fallback = {
        description = "no fall back to a null session when NTLM fails";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Lsa\MSV1_0'';
        name = "allownullsessionfallback"; type = "Dword"; data = "0";
      };
      no-online-id-pku2u = {
        description = "no online identities (Microsoft accounts) authenticating to this PC through PKU2U";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Lsa\pku2u'';
        name = "AllowOnlineID"; type = "Dword"; data = "0";
      };
      wdigest-no-plaintext = {
        description = "WDigest keeps no plaintext credentials in memory (the default since Windows 8.1, declared)";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\SecurityProviders\WDigest'';
        name = "UseLogonCredential"; type = "Dword"; data = "0";
      };
      uac-remote-token-filter = {
        description = "a local administrator's remote logon over the network gets a filtered token (the default, declared; sshd's logons are not filtered)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'';
        name = "LocalAccountTokenFilterPolicy"; type = "Dword"; data = "0";
      };
      uac-admin-consent = {
        description = "UAC asks an administrator for consent on the secure desktop at every elevation, Windows' own tools included";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'';
        name = "ConsentPromptBehaviorAdmin"; type = "Dword"; data = "2";
        undo = "keep";
      };
      uac-user-no-elevation = {
        description = "a standard user's elevation request is denied outright, not answered with a credential prompt";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'';
        name = "ConsentPromptBehaviorUser"; type = "Dword"; data = "0";
        undo = "keep";
      };
      # Administrator protection (the Oct-2026 baseline default) stays off, declared so that a
      # later baseline or the Windows Security toggle cannot turn it on unnoticed: with it on, an
      # administrator's token is deprivileged and elevation goes through Windows Hello, Microsoft
      # documents remote logons as running without elevation (its opt-in policy covers domain
      # users only), Hyper-V and WSL are listed against it, and a dram apply over ssh would fail
      # at Test-Admin. Wanted one day, it needs an elevation path that does not hang on the
      # logon token (a SYSTEM task started from the ssh connection, as boot-guard runs), tested in
      # tests/windows-vm.sh first.
      administrator-protection-off = {
        description = "Administrator protection off (1, the legacy admin approval mode): on, remote logons of a local administrator run deprivileged and dram apply over ssh could not elevate";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'';
        name = "TypeOfAdminApprovalMode"; type = "Dword"; data = "1";
      };
      no-password-reset-questions = {
        description = "no security questions for a local account's password reset (they are a weaker password)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\System'';
        name = "NoLocalPasswordResetQuestions"; type = "Dword"; data = "1";
      };
      no-password-reveal = {
        description = "no password reveal button in credential prompts";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\CredUI'';
        name = "DisablePasswordReveal"; type = "Dword"; data = "1";
      };
      no-admin-enumeration = {
        description = "a UAC credential prompt lists no administrator accounts";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\CredUI'';
        name = "EnumerateAdministrators"; type = "Dword"; data = "0";
      };
      # --- logging that would explain an incident (the unit audit-policy sets the subcategories):
      # the command line in event 4688, a Security log of 192 MB and 32 MB for Application and
      # System, and PowerShell's script block logging (event 4104, the code each script block
      # ran). Not here, on purpose: Transcription (plaintext transcripts of every PowerShell run,
      # dram's included, written to disk), Module logging (the volume says nothing new) and
      # Constrained Language Mode (__PSLockDownPolicy or an App Control policy: it breaks
      # dram.ps1, every unit and debloat.ps1's P/Invoke) ---
      process-command-line-audit = {
        description = "event 4688 (process creation) carries the command line";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\Audit'';
        name = "ProcessCreationIncludeCmdLine_Enabled"; type = "Dword"; data = "1";
      };
      security-log-size = {
        description = "the Security log holds 192 MB (Windows ships 20)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\EventLog\Security'';
        name = "MaxSize"; type = "Dword"; data = "196608";
      };
      application-log-size = {
        description = "the Application log holds 32 MB";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\EventLog\Application'';
        name = "MaxSize"; type = "Dword"; data = "32768";
      };
      system-log-size = {
        description = "the System log holds 32 MB";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\EventLog\System'';
        name = "MaxSize"; type = "Dword"; data = "32768";
      };
      powershell-script-block-logging = {
        description = "PowerShell logs each script block it runs (event 4104); no invocation logging, no transcription, no Constrained Language Mode";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging'';
        name = "EnableScriptBlockLogging"; type = "Dword"; data = "1";
      };
      # --- what runs from a disk or a download: no AutoRun or AutoPlay from any drive or device,
      # and SmartScreen pinned on at Warn (Block would stop an unknown downloaded installer with
      # no way past; this repo's own builds arrive by scp, with no mark of the web, either way) ---
      autorun-off-all-drives = {
        description = "AutoRun off for every drive type (255)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'';
        name = "NoDriveTypeAutoRun"; type = "Dword"; data = "255";
      };
      autorun-off = {
        description = "no autorun.inf command runs, whatever the drive";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'';
        name = "NoAutorun"; type = "Dword"; data = "1";
      };
      autoplay-off-non-volume = {
        description = "no AutoPlay for devices that are not volumes (cameras, phones)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Explorer'';
        name = "NoAutoplayfornonVolume"; type = "Dword"; data = "1";
      };
      smartscreen-on = {
        description = "SmartScreen checks downloaded programs before they run (declared on; Edge's half is in edge-policies)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\System'';
        name = "EnableSmartScreen"; type = "Dword"; data = "1";
      };
      smartscreen-warn = {
        description = "SmartScreen warns and lets an administrator run an unknown program anyway (Warn, not Block)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\System'';
        name = "ShellSmartScreenLevel"; type = "String"; data = "Warn";
      };
      # --- kernel-mode hardware-enforced stack protection (shadow stacks; Zen 3 and Memory
      # Integrity meet its needs): 2 is audit, which logs a driver that would break under it to
      # the System log without stopping anything; either value takes a restart. 1 (enforce)
      # waits while a game with a kernel anti-cheat is installed: Epic documents Easy Anti-Cheat
      # drivers that fail under enforcement (error 1275), and GameGuard is reported to block it ---
      kernel-shadow-stacks-audit = {
        description = "kernel shadow stacks in audit mode (2); enforcement waits while a game with a kernel anti-cheat is installed";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard'';
        name = "ConfigureKernelShadowStacksLaunch"; type = "Dword"; data = "2";
      };
      # --- winget's own policies (DesktopAppInstaller.admx; winget reads them itself): the ways
      # around its checks stay shut. Never set here: EnableAppInstaller,
      # EnableWindowsPackageManagerConfiguration and
      # EnableWindowsPackageManagerCommandLineInterfaces, which dram needs all three of; and
      # EnableDefaultSource, EnableMicrosoftStoreSource and EnableFontSource stay unset, since the
      # lists use those sources ---
      winget-no-protocol-handler = {
        description = "no ms-appinstaller: links from a browser installing packages";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\AppInstaller'';
        name = "EnableMSAppInstallerProtocol"; type = "Dword"; data = "0";
      };
      winget-no-hash-override = {
        description = "winget's --ignore-security-hash stays unavailable: an installer whose hash is not the manifest's never runs";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\AppInstaller'';
        name = "EnableHashOverride"; type = "Dword"; data = "0";
      };
      winget-no-malware-scan-override = {
        description = "archives from local manifests keep their malware scan";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\AppInstaller'';
        name = "EnableLocalArchiveMalwareScanOverride"; type = "Dword"; data = "0";
      };
      winget-no-store-pinning-bypass = {
        description = "the Store source keeps its certificate pin";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\AppInstaller'';
        name = "EnableBypassCertificatePinningForMicrosoftStore"; type = "Dword"; data = "0";
      };
      winget-no-local-manifests = {
        description = "no local manifest files: every package comes from a source";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\AppInstaller'';
        name = "EnableLocalManifestFiles"; type = "Dword"; data = "0";
      };
      winget-no-experimental = {
        description = "winget's experimental features stay off";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\AppInstaller'';
        name = "EnableExperimentalFeatures"; type = "Dword"; data = "0";
      };
      storage-sense-weekly = {
        description = "Storage Sense runs weekly (temporary files and the recycle bin), not only when the disk is nearly full";
        key = ''HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'';
        name = "2048"; type = "Dword"; data = "7";
      };
      # --- small comforts: no prompt mid-game, a stop screen that says more ---
      no-sticky-keys-prompt = {
        description = "five Shift presses no longer ask about Sticky Keys (a string, as Windows stores it; from the next sign-in)";
        key = ''HKEY_CURRENT_USER\Control Panel\Accessibility\StickyKeys'';
        name = "Flags"; type = "String"; data = "506";
        undo.data = "510";
      };
      bsod-details = {
        description = "a stop screen shows its four parameters beside the stop code (something to search on when PawnIO or the NVIDIA driver fails)";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\CrashControl'';
        name = "DisplayParameters"; type = "Dword"; data = "1";
        undo.data = "0";
      };
      bsod-details-no-emoticon = {
        description = "a stop screen without the sad face";
        key = ''HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\CrashControl'';
        name = "DisableEmoticon"; type = "Dword"; data = "1";
        undo.data = "0";
      };
      starship-config = {
        description = "starship reads Arch's starship.toml, staged byte for byte by apply-windows.sh";
        key = ''HKEY_CURRENT_USER\Environment'';
        name = "STARSHIP_CONFIG"; type = "String"; data = ''C:\ProgramData\dram\starship.toml'';
        undo = "delete";
      };
      powershell-5-profile-policy = {
        description = "Windows PowerShell 5.1 runs local profiles (RemoteSigned; PowerShell 7 already does)";
        key = ''HKEY_CURRENT_USER\Software\Microsoft\PowerShell\1\ShellIds\Microsoft.PowerShell'';
        name = "ExecutionPolicy"; type = "String"; data = "RemoteSigned";
        undo = "delete";
      };
      terminal-default-console = {
        description = "Windows Terminal hosts every console app (the console half)";
        key = ''HKEY_CURRENT_USER\Console\%%Startup'';
        name = "DelegationConsole"; type = "String"; data = "{2EACA947-7F5F-4CFA-BA87-8F7FBEEFBE69}";
        undo = "delete";
      };
      terminal-default-terminal = {
        description = "Windows Terminal hosts every console app (the terminal half)";
        key = ''HKEY_CURRENT_USER\Console\%%Startup'';
        name = "DelegationTerminal"; type = "String"; data = "{E12CFF52-A866-4C77-9A90-F570A7AA2C6B}";
        undo = "delete";
      };
      keyboard-toggle = {
        description = "Left Alt+Shift switches the input language (Win+Space does too)";
        key = ''HKEY_CURRENT_USER\Keyboard Layout\Toggle'';
        name = "Language Hotkey"; type = "String"; data = "1";
      };
      keyboard-toggle-legacy = {
        description = "Left Alt+Shift (the older value of the same switch)";
        key = ''HKEY_CURRENT_USER\Keyboard Layout\Toggle'';
        name = "Hotkey"; type = "String"; data = "1";
      };
      keyboard-toggle-layout = {
        description = "no hotkey between layouts of one language";
        key = ''HKEY_CURRENT_USER\Keyboard Layout\Toggle'';
        name = "Layout Hotkey"; type = "String"; data = "3";
        undo.data = "2";
      };
    };
    script = {
      privacy-user = {
        description = "no advertising ID, tailored experiences, web search, suggestions or silently installed apps; no online speech recognition, inking and typing data, typing insights, feedback prompts or app-launch tracking; none of Settings' nags (suggested content, account notifications, the finish-setting-up page, the Suggested and backup-reminder toasts, phone suggestions); websites don't get the language list";
        elevated = false;
      };
      # --- winget's own settings: five keys merged into its settings.json, the user's others kept ---
      winget-settings = {
        description = "winget writes no telemetry, prefers a machine-wide installer where a package offers both, shows no install notes, draws the retro progress bar and logs from warning up";
        elevated = false;
      };
      # --- Windows AI: off through Microsoft's policies, never by removing its packages (Click to
      # Do lives in the CoreAI package, and removing that has left Explorer on its old ribbon) ---
      windows-ai-off = {
        description = "Recall removed (at the next restart) and no snapshots, no Click to Do, no AI in Notepad or Paint";
        elevated = true;
      };
      windows-ai-fabric-manual = {
        description = "the Windows AI Fabric service starts only when something asks for it (Manual), on builds that have it";
        elevated = true;
      };
      # --- Microsoft's own telemetry, feedback and nag tasks: the one place the build changes
      # Windows' own schedule (Defender's, Windows Update's, the Store's and WSL's tasks are never
      # listed); and the service of an app that is gone ---
      telemetry-tasks = {
        description = "Microsoft's telemetry, feedback and nag tasks Disabled: the Customer Experience Improvement Program's, the feedback prompts', Windows Error Reporting's queue, the disk and TPM usage reports, the Microsoft-account and performance-feedback toasts, usage and sustainability telemetry, the tasks of removed apps, and each account's Spotlight task (SoftLanding)";
        elevated = true;
      };
      maps-broker-off = {
        description = "the Downloaded Maps Manager (MapsBroker) Disabled and stopped: the Maps app it serves is gone";
        elevated = true;
      };
      # --- the optional parts of Windows no role uses, removed through dism.exe (a restart
      # finishes some); WSL's Virtual Machine Platform, Print to PDF, Media Playback, .NET 3.5
      # and Windows Sandbox are not on the list. A PC with an infrared camera that wants Windows
      # Hello face takes the unit back in its host file:
      #   windows.role.base.script.windows-features-trim = lib.mkForce null; ---
      windows-features-trim = {
        description = "the capabilities Windows Hello face, Steps Recorder, Math Input Panel, PowerShell ISE, OneSync and Print Management removed, and the optional features Work Folders, Internet Printing and SMB Direct off (a restart finishes some)";
        elevated = true;
      };
      # --- sshd and Smart App Control, before anything else on the network: Windows' OpenSSH
      # takes keys only, as Arch's harden.sh makes sshd (the unit refuses to lock a PC out and
      # restarts sshd from a SYSTEM task once the converge is over), and Smart App Control is
      # off, not in evaluation (on, it would block this repo's own builds and put PowerShell in
      # Constrained Language Mode, which breaks dram.ps1; decisions/log.md#d161 and #d162) ---
      sshd-keys-only = {
        description = "Windows' OpenSSH takes keys only: sshd_config declared whole (no password or empty-password login, three tries, administrators by administrators_authorized_keys), checked with sshd -t, never written while that file holds no key; sshd restarts after the converge";
        elevated = true;
      };
      smart-app-control-off = {
        description = "Smart App Control off, not in evaluation (it would promote itself, block unsigned builds and put PowerShell in Constrained Language Mode)";
        elevated = true;
      };
      # --- Defender, the firewall and the network beside Arch's harden.sh (decisions/log.md#d152):
      # the free protections Windows ships but leaves off, nothing bought, no second antivirus ---
      defender-hardening = {
        description = "Defender's cloud block level High, Network Protection, no exclusions, scans only when idle (removable drives included, signatures checked first), Controlled Folder Access guarding disk sectors only, and the attack surface reduction rules: twelve in Block, four heuristics in Warn, the prevalence rule in Audit";
        elevated = true;
      };
      firewall-lan = {
        description = "the Ethernet connection is Private, inbound Block and outbound Allow declared on every profile, sshd reached only through its own Private rule; the discovery, casting, Remote Assistance, mDNS, Wi-Fi Direct, Connected Devices and Windows Backup transfer groups off; rules of uninstalled apps and Store packages gone; every profile logs what it blocks";
        elevated = true;
      };
      netbios-off = {
        description = "NetBIOS over TCP/IP off on every interface, as LLMNR is";
        elevated = true;
      };
      smb-server-off = {
        description = "the SMB server unbound from every physical adapter (445 and 139 stop listening on the LAN) and no administrative shares; the Server service stays for WSL's and Hyper-V's adapters";
        elevated = true;
      };
      account-password-required = {
        description = "pj's account requires a password (the OEM image's flag that lets a blank one through is cleared); passwords from 14 characters at the next change, and five wrong tries lock the account for 10 minutes, as faillock on Arch";
        elevated = true;
      };
      # --- the shell: Windows' own sudo (24H2+), as Arch's is a word away ---------------------
      sudo-inbox = {
        description = "the inbox Sudo for Windows on, in its forceNewWindow mode (the elevated command runs in a new window; the in-window modes stay off); nothing on a build without sudo.exe";
        elevated = true;
      };
      # --- the Security log explains an incident: the baseline's audit subcategories, by auditpol
      # (the registry values above add the command line and the log sizes) ---
      audit-policy = {
        description = "the audit subcategories a workstation needs: process creation, credential validation, the logon family, account and policy changes, privilege use, the system family, removable storage and Plug and Play, shares and other object access; the PowerShell/Operational channel at 64 MB";
        elevated = true;
      };
      # --- Edge stays: only its preload, nags and data sharing go; SmartScreen is pinned on
      # (sites, downloads, unwanted apps, no way past a warning) and Edge asks the network for no
      # proxy; certificates and sign-in are left as shipped ---
      edge-policies = {
        description = "Edge is not preloaded or left running, asks nothing at first run, shows no rewards, shopping, sidebar, widgets, suggestions or Microsoft content on the new tab page, offers no tab services, Acrobat or wallet-checkout upsell or Drop, has no AI history search or local AI model, runs no Microsoft experiments, shares no browsing data (with Windows Search either) and blocks the Copilot extension; SmartScreen on with no way past its warnings; no proxy auto-detection; Edge Update makes no desktop shortcut";
        elevated = true;
      };
      # --- the keyboard: US and Russian, Left Alt+Shift as on Arch ---------------------------
      # (this user only: copied to the sign-in screen, a stray Alt+Shift would turn a typed
      # password into Cyrillic; the International cmdlets run in Windows PowerShell 5.1)
      keyboard-us-ru = {
        description = "English (US) first, so Windows stays in English, then Russian; no language pack";
        elevated = false;
      };
      # --- dram itself: the PC converges at sign-in when it needs to (a release received and
      # not applied, a phase that never ran, Windows' build moved), and does nothing when it is
      # current (docs/platforms/windows/dram-ps1.md) ---
      dram-apply-user = {
        description = "the sign-in task \\dram\\apply-user: dram apply -Phase 10,20,30,40 -IfStale, hidden and elevated as pj two minutes in; a current PC ends it at once";
        elevated = true;
        phase = "40";
      };
    };
  };
}
