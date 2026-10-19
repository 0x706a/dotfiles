# services-off (windows/hosts/cabin-win.nix): the services that listen for the LAN and that
# nothing here uses are Disabled and stopped: WinRM (dram converges over OpenSSH; winget
# configure runs in-process and never uses it), SSDP Discovery and the UPnP Device Host (the
# discovery firewall group is off too), Remote Desktop Services (RDP is off by policy), and
# Remote Registry and Routing and Remote Access, which Windows ships Disabled, declared so.
# Kept, on purpose: sshd (the Mac's way in), ssh-agent (the YubiKey and WSL key path),
# SharedAccess (WSL 2's NAT needs Internet Connection Sharing), Spooler (Print to PDF; it accepts
# no network client by policy) and iphlpsvc. A unit of the host file: a laptop that joins other
# networks may want some of these.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

$Off = @('WinRM', 'SSDPSRV', 'upnphost', 'TermService', 'RemoteRegistry', 'RemoteAccess')

function Get-Present {
  # the declared services this PC has (a build may lack one), as objects
  @($Off | ForEach-Object { Get-Service -Name $_ -ErrorAction SilentlyContinue } | Where-Object { $_ })
}

function Get-DramUnit {
  @{ Result = ((@(Get-Present) | ForEach-Object { '{0} {1}/{2}' -f $_.Name, $_.StartType, $_.Status }) -join ', ') }
}

function Test-DramUnit {
  foreach ($s in @(Get-Present)) {
    if ([string]$s.StartType -ne 'Disabled') { return $false }
    if ([string]$s.Status -eq 'Running') { return $false }
  }
  return $true
}

function Set-DramUnit {
  foreach ($s in @(Get-Present)) {
    if ([string]$s.Status -eq 'Running') { Stop-Service -Name $s.Name -Force -ErrorAction SilentlyContinue }
    if ([string]$s.StartType -ne 'Disabled') { Set-Service -Name $s.Name -StartupType Disabled -ErrorAction SilentlyContinue }
  }
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
