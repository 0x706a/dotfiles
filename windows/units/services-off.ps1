# services-off (windows/hosts/cabin-win.nix): the services that listen for the LAN and that
# nothing here uses are Disabled and stopped: WinRM (dram converges over OpenSSH; winget
# configure runs in-process and never uses it), SSDP Discovery and the UPnP Device Host (the
# discovery firewall group is off too), Remote Desktop Services (RDP is off by policy), and
# Remote Registry and Routing and Remote Access, which Windows ships Disabled, declared so.
# Kept, on purpose, and sshd held Automatic here (a restart must never leave the Mac without
# its way in; thermos holds its sshd Manual with its own unit sshd-manual): sshd, ssh-agent (the YubiKey and WSL key path),
# SharedAccess (WSL 2's NAT needs Internet Connection Sharing), Spooler (Print to PDF; it accepts
# no network client by policy) and iphlpsvc. A unit of the host file: a laptop that joins other
# networks may want some of these.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
# -Mode Clear is its inverse: dram forget runs it as pj, elevated, and dram rollback -Apply
# for a unit the release before does not have.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set', 'Clear')][string]$Mode)

$Off = @('WinRM', 'SSDPSRV', 'upnphost', 'TermService', 'RemoteRegistry', 'RemoteAccess')

function Get-Present {
  # the declared services this PC has (a build may lack one), as objects
  @($Off | ForEach-Object { Get-Service -Name $_ -ErrorAction SilentlyContinue } | Where-Object { $_ })
}

function Get-DramUnit {
  @{ Result = (((@(Get-Present) | ForEach-Object { '{0} {1}/{2}' -f $_.Name, $_.StartType, $_.Status }) -join ', ') + ('; sshd {0}' -f (Get-SshdStart))) }
}

function Get-SshdStart {
  $s = Get-Service -Name sshd -ErrorAction SilentlyContinue
  if ($null -eq $s) { return '' }
  return [string]$s.StartType
}

function Test-DramUnit {
  $st = Get-SshdStart
  if ($st -and $st -ne 'Automatic') { return $false }
  foreach ($s in @(Get-Present)) {
    if ([string]$s.StartType -ne 'Disabled') { return $false }
    if ([string]$s.Status -eq 'Running') { return $false }
  }
  return $true
}

function Set-DramUnit {
  $st = Get-SshdStart
  if ($st -and $st -ne 'Automatic') { Set-Service -Name sshd -StartupType Automatic }
  foreach ($s in @(Get-Present)) {
    if ([string]$s.Status -eq 'Running') { Stop-Service -Name $s.Name -Force -ErrorAction SilentlyContinue }
    if ([string]$s.StartType -ne 'Disabled') { Set-Service -Name $s.Name -StartupType Disabled -ErrorAction SilentlyContinue }
  }
}

function Clear-DramUnit {
  # as Windows ships them: WinRM, SSDP Discovery, the UPnP Device Host and Remote Desktop
  # Services Manual (each starts when something asks for it; none is started here); Remote
  # Registry and Routing and Remote Access stay Disabled, as shipped
  $n = 0
  foreach ($s in @(Get-Present | Where-Object { @('WinRM', 'SSDPSRV', 'upnphost', 'TermService') -contains $_.Name })) {
    Set-Service -Name $s.Name -StartupType Manual -ErrorAction SilentlyContinue
    $n++
  }
  Write-Output ('{0} service(s) back to Manual, as Windows ships them (WinRM, SSDPSRV, upnphost, TermService); RemoteRegistry and RemoteAccess stay Disabled, as shipped' -f $n)
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
  'Clear' { Clear-DramUnit }
}
