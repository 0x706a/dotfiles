# audit-policy (windows/roles/base.nix): the Security log explains an incident. Windows ships
# with logons and account changes audited and nothing else; this unit turns on the
# subcategories Microsoft's baseline asks for on a workstation: process creation (event 4688;
# the policy ProcessCreationIncludeCmdLine_Enabled in base.nix adds the command line),
# credential validation, the logon family, account and group management, policy changes
# (firewall rules among them), sensitive privilege use, the system family (drivers and services
# installed), removable storage and Plug and Play, file shares and other object access
# (scheduled tasks). SCENoApplyLegacyAuditPolicy (base.nix) makes these subcategory settings the
# ones that count. The PowerShell/Operational channel, where script block logging lands, grows
# to 64 MB. Names are auditpol's English ones: Windows stays in English here (keyboard-us-ru).
# Logging only: PowerShell stays in FullLanguage, nothing is transcribed to disk.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
# -Mode Clear is its inverse: dram forget runs it as pj, elevated, and dram rollback -Apply
# for a unit the release before does not have.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set', 'Clear')][string]$Mode)

# subcategory -> what auditpol prints for it when set: 'Success and Failure', 'Success', 'Failure'
$Want = [ordered]@{
  'Process Creation'                = 'Success'
  'Credential Validation'           = 'Success and Failure'
  'Logon'                           = 'Success and Failure'
  'Logoff'                          = 'Success'
  'Special Logon'                   = 'Success and Failure'
  'Other Logon/Logoff Events'       = 'Success and Failure'
  'Account Lockout'                 = 'Failure'
  'Security Group Management'       = 'Success'
  'User Account Management'         = 'Success and Failure'
  'Audit Policy Change'             = 'Success and Failure'
  'Authentication Policy Change'    = 'Success'
  'MPSSVC Rule-Level Policy Change' = 'Success and Failure'
  'Other Policy Change Events'      = 'Failure'
  'Sensitive Privilege Use'         = 'Success and Failure'
  'Security State Change'           = 'Success'
  'Security System Extension'       = 'Success and Failure'
  'System Integrity'                = 'Success and Failure'
  'Other System Events'             = 'Success and Failure'
  'Removable Storage'               = 'Success and Failure'
  'Plug and Play Events'            = 'Success'
  'File Share'                      = 'Success and Failure'
  'Detailed File Share'             = 'Failure'
  'Other Object Access Events'      = 'Success and Failure'
}
$Channel = 'Microsoft-Windows-PowerShell/Operational'
$ChannelBytes = 67108864
# the same subcategories as a Windows 11 client ships them (Clear puts these back): logons,
# account and policy changes and the system's integrity audited, the rest not
$Shipped = [ordered]@{
  'Process Creation'                = 'No Auditing'
  'Credential Validation'           = 'No Auditing'
  'Logon'                           = 'Success and Failure'
  'Logoff'                          = 'Success'
  'Special Logon'                   = 'Success'
  'Other Logon/Logoff Events'       = 'No Auditing'
  'Account Lockout'                 = 'Success'
  'Security Group Management'       = 'Success'
  'User Account Management'         = 'Success'
  'Audit Policy Change'             = 'Success'
  'Authentication Policy Change'    = 'Success'
  'MPSSVC Rule-Level Policy Change' = 'No Auditing'
  'Other Policy Change Events'      = 'No Auditing'
  'Sensitive Privilege Use'         = 'No Auditing'
  'Security State Change'           = 'Success'
  'Security System Extension'       = 'No Auditing'
  'System Integrity'                = 'Success and Failure'
  'Other System Events'             = 'Success and Failure'
  'Removable Storage'               = 'No Auditing'
  'Plug and Play Events'            = 'No Auditing'
  'File Share'                      = 'No Auditing'
  'Detailed File Share'             = 'No Auditing'
  'Other Object Access Events'      = 'No Auditing'
}
$ShippedBytes = 15728640

function Get-Current {
  # subcategory -> inclusion setting, from one auditpol call (CSV: Machine Name, Policy Target,
  # Subcategory, Subcategory GUID, Inclusion Setting, Exclusion Setting)
  $h = @{}
  $rows = @(& auditpol.exe /get /category:* /r 2>$null | ForEach-Object { [string]$_ } | Where-Object { $_.Trim() })
  foreach ($r in @($rows | ConvertFrom-Csv)) { if ($r.Subcategory) { $h[[string]$r.Subcategory] = [string]$r.'Inclusion Setting' } }
  return $h
}
function Get-ChannelSize {
  try { return [long](Get-WinEvent -ListLog $Channel -ErrorAction Stop).MaximumSizeInBytes } catch { return 0 }
}

function Get-DramUnit {
  $cur = Get-Current
  $off = @($Want.Keys | Where-Object { $cur[$_] -ne $Want[$_] })
  @{ Result = ('{0} of {1} subcategories as declared, PowerShell channel {2} MB' -f ($Want.Count - $off.Count), $Want.Count, [int]((Get-ChannelSize) / 1MB)) }
}

function Test-DramUnit {
  $cur = Get-Current
  if ($cur.Count -eq 0) { return $false }
  foreach ($k in $Want.Keys) { if ($cur[$k] -ne $Want[$k]) { return $false } }
  return ((Get-ChannelSize) -ge $ChannelBytes)
}

function Set-DramUnit {
  foreach ($k in $Want.Keys) {
    $s = 'disable'; $f = 'disable'
    if ($Want[$k] -match 'Success') { $s = 'enable' }
    if ($Want[$k] -match 'Failure') { $f = 'enable' }
    & auditpol.exe /set /subcategory:"$k" /success:$s /failure:$f | Out-Null
  }
  if ((Get-ChannelSize) -lt $ChannelBytes) { & wevtutil.exe sl $Channel /ms:$ChannelBytes | Out-Null }
}

function Clear-DramUnit {
  # the same subcategories as Windows ships them ($Shipped; never auditpol /clear, which would
  # switch Windows' own logon auditing off too), the PowerShell channel back to 15 MB
  foreach ($k in $Shipped.Keys) {
    $s = 'disable'; $f = 'disable'
    if ($Shipped[$k] -match 'Success') { $s = 'enable' }
    if ($Shipped[$k] -match 'Failure') { $f = 'enable' }
    & auditpol.exe /set /subcategory:"$k" /success:$s /failure:$f | Out-Null
  }
  & wevtutil.exe sl $Channel /ms:$ShippedBytes 2>&1 | Out-Null
  Write-Output ('{0} audit subcategories back to Windows'' defaults; the PowerShell/Operational channel at {1} MB' -f $Shipped.Count, [int]((Get-ChannelSize) / 1MB))
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
  'Clear' { Clear-DramUnit }
}
