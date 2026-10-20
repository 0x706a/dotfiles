{ config, lib, repo, wlib, ... }:

# wsl - the PC carries an Arch clone in WSL 2 (decisions/0021, docs/platforms/wsl/README.md),
# declared like the rest of the build: WSL itself is the role's pinned winget package
# (packages/winget/wsl.txt, windows/packages.nix), its Group Policy values pin what the decision
# says (no WSL 1, no inbox WSL, no wsl --mount, Microsoft's kernel, no nested virtualization,
# the Hyper-V firewall on, mirrored networking, no WSL containers), and the Script units hold
# the clone's steady state: the Windows features, %UserProfile%\.wslconfig, the ssh stanza
# VSCodium uses, the registered distro with its default user, and the task
# that pulls the staged bundle into the clone. The clone's first build stays
# install/windows/dram-windows/wsl.ps1 (-Bootstrap once; it asks for the password, which a unit
# cannot type), and everything inside the clone is the clone's own dram apply.
#
# The files the units read are rendered here from the clone's host file
# (modules/hosts/<windows.wsl.clone>.nix: dram.user, wsl.distro, wsl.windowsHost) and the PC's
# row of install/windows/wslconfig, into windows/build/<host>/wsl/ and staged as
# C:\ProgramData\dram\wsl\. WSL registrations are per Windows user, so every unit that touches
# the distro runs in pj's context (elevated = false): a SYSTEM task cannot see pj's distro.
let
  w = config.windows;
  # the PC as its clone names it: the Windows host without -win (cabin-win -> cabin), as
  # bin/push-windows.sh and HostKeyAlias pair them; windows.pc names the screens only
  pc = lib.removeSuffix "-win" w.host;
  on = lib.elem "wsl" w.roles;
  c = if w.wsl.clone == "" then null else wlib.wslClone pc w.wsl.clone;
  policy = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\WSL'';
  dword = name: description: data: { inherit description name data; key = policy; type = "Dword"; };
  lines = s: lib.splitString "\n" s;
  # the [wsl2] body of install/windows/wslconfig, filled; the header is this one, not the template's
  wslconfigBody =
    let
      ls = lines (builtins.readFile (repo + "/install/windows/wslconfig"));
      i = lib.lists.findFirstIndex (l: lib.hasPrefix "[" l) null ls;
    in
    builtins.replaceStrings [ "@MEMORY@" "@SWAP@" "@VHD@" ] [ c.row.memory c.row.swap c.row.vhd ]
      (lib.concatStringsSep "\n" (lib.drop i ls));
  wslconfig = ''
    # %UserProfile%\.wslconfig for the WSL Arch clone ${c.clone} on ${w.host} (decisions/0021,
    # docs/platforms/wsl/README.md): rendered from install/windows/wslconfig (${pc}'s row) by
    # windows/roles/wsl.nix; the wsl-config unit writes it, so edit the repo, never this. A change
    # takes effect once WSL has stopped: wsl --shutdown (the unit does it when no distro runs).
  '' + wslconfigBody;
  wslConf = builtins.replaceStrings [ "@HOST@" "@USER@" "@DISTRO@" ] [ c.clone c.user c.distro ]
    (builtins.readFile (repo + "/system/wsl/wsl.conf"));
  # the stanza docs/platforms/wsl/README.md describes, between markers the unit replaces whole
  sshConfig = ''
    # >>> dram wsl ${c.clone}
    Host ${c.clone}
        HostName 127.0.0.1
        Port 2222
        User ${c.user}
        HostKeyAlias ${c.clone}
        ProxyCommand C:\Windows\System32\wsl.exe -d ${c.distro} -- ncat 127.0.0.1 2222
    # <<< dram wsl ${c.clone}
  '';
  facts = ''
    distro=${c.distro}
    user=${c.user}
    location=${w.wsl.location}
    host=${c.clone}
    pc=${pc}
  '';
in
{
  windows.role.wsl = {
    registry = {
      # --- Microsoft's WSL policies (the ADMX's key; learn.microsoft.com/windows/wsl/intune): what
      # decisions/0021 forbids, enforced rather than agreed ---
      wsl-no-wsl1 = dword "AllowWSL1" "no WSL 1 distributions (the clone is WSL 2; the component stays off)" "0";
      wsl-no-inbox = dword "AllowInboxWSL" "only the packaged WSL (the microsoft-wsl unit's), never the Windows component" "0";
      wsl-no-debug-shell = dword "AllowDebugShell" "no wsl --debug-shell into the VM" "0";
      wsl-no-disk-mount = dword "AllowDiskMount" "no wsl --mount: Arch's disks stay Arch's (decisions/0021)" "0";
      wsl-no-custom-kernel = dword "AllowKernelUserSetting" "Microsoft's kernel only: no kernel= in .wslconfig" "0";
      wsl-no-kernel-cmdline = dword "AllowKernelCommandLineUserSetting" "no kernel command line from .wslconfig" "0";
      wsl-no-system-distro = dword "AllowSystemDistroUserSetting" "Microsoft's system distribution only" "0";
      wsl-no-kernel-debug = dword "AllowKernelDebugUserSetting" "no kernel debugger port" "0";
      wsl-no-nested-virt = dword "AllowNestedVirtualization" "no nested virtualisation: the VM kit stays on Arch" "0";
      wsl-firewall-locked = dword "AllowFirewallUserSetting" "the Hyper-V firewall filters the clone, and .wslconfig cannot turn it off" "0";
      wsl-mirrored-default = dword "DefaultNetworkingMode" "mirrored networking is the default mode (3): 127.0.0.1 shared with Windows" "3";
      wsl-no-containers = dword "AllowWSLContainer" "no WSL containers: rootless Podman lives in the clone (decisions/log.md#d54)" "0";
      wsl-no-priv-containers = dword "AllowWSLContainerPrivileged" "no privileged WSL containers either" "0";
    };
    script = {
      wsl-features = {
        description = "Virtual Machine Platform on, the WSL 1 component off (a restart turns the feature on)";
        elevated = true;
      };
      wsl-config = {
        description = "%UserProfile%\\.wslconfig is the render's wsl\\wslconfig (install/windows/wslconfig filled for this PC); WSL shut down for it only when no distro runs";
        elevated = false;
      };
      wsl-ssh-config = {
        description = "Host ${w.wsl.clone} in %UserProfile%\\.ssh\\config: 127.0.0.1:2222 through wsl.exe, for VSCodium's Open Remote - SSH";
        elevated = false;
      };
      # the distro itself: registered by wsl.ps1 (it asks for the password), kept here. After the
      # microsoft-wsl package (30-machine runs before 30-user) and the .wslconfig it reads
      wsl-distro-present = {
        description = "the clone ${w.wsl.clone} registered at ${w.wsl.location}\\<distro>, default user ${if c == null then "pj" else c.user}, its disk's sparse flag reported, not set (wsl.ps1 builds it; this holds it)";
        elevated = false;
        phase = "30";
        package = "manual:archlinux-wsl";
        dependsOn = [ "wsl-config" "microsoft-wsl" ];
      };
      wsl-receive-task = {
        description = "the task dram-wsl-receive: the staged bundle into the clone's checkout (dram receive) two minutes after sign-in, in a hidden console";
        elevated = false;
        phase = "40";
        dependsOn = [ "wsl-distro-present" ];
      };
    };
    files = {
      # the first build, by hand (Terminal (Admin)); the units take the rest
      "wsl.ps1".source = repo + "/install/windows/dram-windows/wsl.ps1";
      # the Arch image it installs from: URL and sha256, verified on the Mac (bin/pin-wsl-image.sh)
      "wsl/image.pin".source = repo + "/install/windows/wsl-image.pin";
    };
    generated = lib.optionalAttrs (c != null) {
      "wsl/wslconfig".text = wslconfig;
      "wsl/wsl.conf".text = wslConf;
      "wsl/ssh-config.txt".text = sshConfig;
      "wsl/facts.txt".text = facts;
    };
  };

  windows.inputs = lib.optionals (c != null) c.inputs;

  assertions = [
    {
      assertion = !on || c != null;
      message = "${w.host} plays the wsl role and sets no windows.wsl.clone (the clone's host, modules/hosts/<clone>.nix)";
    }
    {
      assertion = !on || c == null || c.form == "wsl";
      message = "windows.wsl.clone = ${w.wsl.clone}: modules/hosts/${w.wsl.clone}.nix is not a WSL clone (form = \"wsl\")";
    }
    {
      assertion = !on || c == null || c.windowsHost == pc;
      message = "windows.wsl.clone = ${w.wsl.clone}: its wsl.windowsHost is ${toString c.windowsHost}, not ${pc}, this PC's name without -win";
    }
    {
      assertion = !on || c == null || c.user != null;
      message = "modules/hosts/${w.wsl.clone}.nix sets no dram.user";
    }
    {
      assertion = !on || c == null || c.row != null;
      message = "install/windows/wslconfig has no '#: ${pc} <memory> <swap> <vhd>' row for ${w.host}";
    }
  ];
}
