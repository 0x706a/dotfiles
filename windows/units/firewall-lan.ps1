# firewall-lan (windows/roles/base.nix): the Windows Firewall as Arch's nftables on the LAN
# (decisions/log.md#d152). The Ethernet connection is Private (the home network), so sshd is
# reached through its own Private-only rule and no hand-made "ssh" rule opens port 22 on every
# profile; the default actions are declared (inbound Block, outbound Allow) instead of left to
# Windows; the inbound groups a desktop on one LAN never serves are off: Remote Assistance,
# Cast to Device, Network Discovery, mDNS (together with the policy EnableMDNS = 0), Wi-Fi
# Direct, Connected Devices Platform, Wireless Display, AllJoyn, DIAL, Delivery Optimization,
# Proximity Sharing, the WFD rules and the Media Foundation network source; the port-7000 rules
# of Windows Backup's PC-to-PC transfer are off too; rules an uninstalled app left for ports,
# for programs that no longer exist or for Store packages that are gone go; and every profile
# logs what it blocks (%systemroot%\system32\LogFiles\Firewall\pfirewall.log, 16 MB).
# Left alone: the games' rules on every profile, NotifyOnListen (the prompt is how a new game
# gets its rule), LocalSend's, Steam's and Spotify's own rules.
# Test reads the rules once and their program filters once, then decides in memory.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
# -Mode Clear is its inverse: dram forget runs it as pj, elevated, and dram rollback -Apply
# for a unit the release before does not have.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set', 'Clear')][string]$Mode)

$OffGroups = @(
  'Remote Assistance', 'Cast to Device functionality', 'Network Discovery', 'mDNS',
  'Wi-Fi Direct Network Discovery', 'Connected Devices Platform', 'Wireless Display',
  'AllJoyn Router', 'DIAL protocol server', 'Delivery Optimization', 'Proximity Sharing',
  'WLAN Service - WFD Services Kernel Mode Driver Rules',
  'WLAN Service - WFD Application Services Platform Coordination Protocol (Uses UDP)',
  'Microsoft Media Foundation Network Source'
)
# Windows Backup's and OOBE's PC-to-PC transfer listeners (TCP and UDP 7000), by program
$OffPrograms = @('*\WindowsBackupClient.exe', '*\OobeHostApp.exe')

function Get-Rules {
  # every rule, each with its program filter (Program, Package): one call for the rules, one for
  # the filters, joined by the rule's instance id
  $apps = @{}
  foreach ($f in @(Get-NetFirewallApplicationFilter -All -ErrorAction SilentlyContinue)) { if ($f.InstanceID) { $apps[[string]$f.InstanceID] = $f } }
  foreach ($r in @(Get-NetFirewallRule -ErrorAction SilentlyContinue)) {
    $f = $apps[[string]$r.InstanceID]
    $prog = $null; $pkg = $null
    if ($f) { $prog = [string]$f.Program; $pkg = [string]$f.Package }
    [pscustomobject]@{ Rule = $r; Program = $prog; Package = $pkg }
  }
}
function Test-Enabled($x) { [string]$x.Rule.Enabled -eq 'True' }
function Test-InboundAllow($x) { [string]$x.Rule.Direction -eq 'Inbound' -and [string]$x.Rule.Action -eq 'Allow' }
function Get-OffGroupRules($rules) { @($rules | Where-Object { (Test-Enabled $_) -and $OffGroups -contains [string]$_.Rule.DisplayGroup }) }
function Get-OffProgramRules($rules) {
  @($rules | Where-Object { $x = $_; (Test-Enabled $x) -and (Test-InboundAllow $x) -and $x.Program -and @($OffPrograms | Where-Object { $x.Program -like $_ }).Count -gt 0 })
}
function Get-StaleRules($rules) {
  # inbound allow rules whose program is a path that is not there any more (a game or an app
  # uninstalled without its rules); the apps that are installed recreate theirs when asked
  @($rules | Where-Object {
      (Test-InboundAllow $_) -and $_.Program -and $_.Program -ne 'Any' -and $_.Program -ne 'System' -and $_.Program -notmatch '^\\' -and
      -not (Test-Path -LiteralPath ([Environment]::ExpandEnvironmentVariables($_.Program))) })
}
function Get-StalePackageRules($rules) {
  # a Store app's rule names the package in its DisplayName, as @{<full name>?ms-resource:...};
  # Windows shows the resolved name while the package is installed and that raw string once
  # it is gone; the family name (name_publisherid) is checked against what is installed
  $cands = @($rules | Where-Object { (Test-InboundAllow $_) -and $_.Package -and [string]$_.Rule.DisplayName -match '^@\{([^?]+)\?' })
  if ($cands.Count -eq 0) { return @() }
  $families = @{}
  foreach ($p in @(Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue)) { if ($p.PackageFamilyName) { $families[[string]$p.PackageFamilyName] = 1 } }
  # no package list (the Appx module did not load in this host) is no evidence that the
  # packages are gone: nothing counts as stale then, or every Store app would lose its rule
  if ($families.Count -eq 0) { return @() }
  @($cands | Where-Object {
      $full = ([regex]::Match([string]$_.Rule.DisplayName, '^@\{([^?]+)\?')).Groups[1].Value
      $parts = $full -split '_'
      $fam = $parts[0] + '_' + $parts[$parts.Count - 1]
      -not $families.ContainsKey($fam) })
}
function Get-Ethernet { Get-NetConnectionProfile -ErrorAction SilentlyContinue | Where-Object { $_.InterfaceAlias -match '^Ethernet' } | Select-Object -First 1 }
function Get-SpareSshRule($rules) {
  # a hand-made "ssh" rule beside the built-in sshd one
  $builtin = @($rules | Where-Object { [string]$_.Rule.DisplayName -eq 'OpenSSH SSH Server (sshd)' -and (Test-Enabled $_) })
  if ($builtin.Count -gt 0) { @($rules | Where-Object { [string]$_.Rule.DisplayName -eq 'ssh' }) } else { @() }
}
function Get-MsiRules($rules) { @($rules | Where-Object { [string]$_.Rule.DisplayName -like 'MSI Center*' }) }

function Get-DramUnit {
  $rules = @(Get-Rules)
  $e = Get-Ethernet
  $cat = 'none'
  if ($e) { $cat = [string]$e.NetworkCategory }
  @{ Result = ('ethernet {0}, groups on {1}, port-7000 on {2}, stale rules {3}, stale packages {4}, spare ssh rule {5}, log blocked {6}, inbound default {7}' -f $cat,
      @(Get-OffGroupRules $rules).Count, @(Get-OffProgramRules $rules).Count, @(Get-StaleRules $rules).Count, @(Get-StalePackageRules $rules).Count, @(Get-SpareSshRule $rules).Count,
      ((Get-NetFirewallProfile | ForEach-Object { $_.LogBlocked }) -join '/'), ((Get-NetFirewallProfile | ForEach-Object { $_.DefaultInboundAction }) -join '/')) }
}

function Test-DramUnit {
  $ErrorActionPreference = 'Continue'
  $e = Get-Ethernet
  if ($e -and $e.NetworkCategory -ne 'Private') { return $false }
  foreach ($p in Get-NetFirewallProfile) {
    if ($p.LogBlocked -ne 'True' -or $p.Enabled -ne 'True') { return $false }
    if ([string]$p.DefaultInboundAction -ne 'Block' -or [string]$p.DefaultOutboundAction -ne 'Allow') { return $false }
  }
  $rules = @(Get-Rules)
  if (@(Get-SpareSshRule $rules).Count -gt 0) { return $false }
  if (@(Get-MsiRules $rules).Count -gt 0) { return $false }
  if (@(Get-OffGroupRules $rules).Count -gt 0) { return $false }
  if (@(Get-OffProgramRules $rules).Count -gt 0) { return $false }
  if (@(Get-StaleRules $rules).Count -gt 0) { return $false }
  if (@(Get-StalePackageRules $rules).Count -gt 0) { return $false }
  return $true
}

function Set-DramUnit {
  $ErrorActionPreference = 'Continue'
  $e = Get-Ethernet
  if ($e -and $e.NetworkCategory -ne 'Private') { Set-NetConnectionProfile -InterfaceIndex $e.InterfaceIndex -NetworkCategory Private }
  Set-NetFirewallProfile -All -Enabled True -DefaultInboundAction Block -DefaultOutboundAction Allow -LogBlocked True -LogMaxSizeKilobytes 16384
  $rules = @(Get-Rules)
  # the spare ssh rule goes only once the Ethernet connection reads Private, where the built-in
  # sshd rule admits the Mac: on a Public or unknown profile it is the one way in
  $e = Get-Ethernet
  if ($e -and [string]$e.NetworkCategory -eq 'Private') { foreach ($x in @(Get-SpareSshRule $rules)) { Remove-NetFirewallRule -Name $x.Rule.Name } }
  foreach ($x in @(Get-MsiRules $rules)) { Remove-NetFirewallRule -Name $x.Rule.Name }
  foreach ($x in @(Get-StaleRules $rules)) { Remove-NetFirewallRule -Name $x.Rule.Name }
  foreach ($x in @(Get-StalePackageRules $rules)) { Remove-NetFirewallRule -Name $x.Rule.Name }
  foreach ($g in $OffGroups) { Set-NetFirewallRule -DisplayGroup $g -Enabled False -ErrorAction SilentlyContinue }
  foreach ($x in @(Get-OffProgramRules $rules)) { Set-NetFirewallRule -Name $x.Rule.Name -Enabled False }
}

function Clear-DramUnit {
  # logging back to Windows' own (off, 4 MB); the default actions Set declared are Windows' own
  # already. What stays: the Ethernet connection Private, the rule groups Set turned off (Windows
  # Defender Firewall turns one back on), and the rules Set removed, gone for good (an app asks
  # for its rule again)
  Set-NetFirewallProfile -All -LogBlocked False -LogMaxSizeKilobytes 4096
  Write-Output 'firewall logging off, as Windows ships it; the rule groups turned off stay off, and the rules removed are gone for good'
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
  'Clear' { Clear-DramUnit }
}
