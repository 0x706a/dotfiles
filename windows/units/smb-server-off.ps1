# smb-server-off (windows/roles/base.nix): nothing on the LAN reaches this PC's files over SMB.
# The server component (ms_server) is unbound from every physical adapter, so ports 445 and 139
# stop listening on the Ethernet and Wi-Fi interfaces, and the administrative shares (C$, D$,
# ADMIN$ and the like) are not created at all (AutoShareWorkstation off) and removed where they
# exist. The Server service itself stays: WSL 2's and Hyper-V's virtual adapters keep their
# binding, and Enable-NetAdapterBinding puts an adapter back. IPC$ stays, as Windows needs it.
# A share made by hand is left alone; only the special (administrative) shares count.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
# -Mode Clear is its inverse: dram forget runs it as pj, elevated, and dram rollback -Apply
# for a unit the release before does not have.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set', 'Clear')][string]$Mode)

function Get-BoundAdapters {
  # physical adapters with the SMB server bound
  $names = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | ForEach-Object { [string]$_.Name })
  if ($names.Count -eq 0) { return @() }
  @(Get-NetAdapterBinding -Name $names -ComponentID ms_server -ErrorAction SilentlyContinue | Where-Object { $_.Enabled } | ForEach-Object { [string]$_.Name })
}
function Get-AdminShares {
  @(Get-SmbShare -ErrorAction SilentlyContinue | Where-Object { $_.Special -and [string]$_.Name -ne 'IPC$' } | ForEach-Object { [string]$_.Name })
}
function Get-AutoShare {
  try { return [bool](Get-SmbServerConfiguration -ErrorAction Stop).AutoShareWorkstation } catch { return $true }
}

function Get-DramUnit {
  @{ Result = ('smb server bound on: {0}; admin shares: {1}; auto shares {2}' -f (@(Get-BoundAdapters) -join ','), (@(Get-AdminShares) -join ','), (Get-AutoShare)) }
}

function Test-DramUnit {
  if (@(Get-BoundAdapters).Count -gt 0) { return $false }
  if (Get-AutoShare) { return $false }
  if (@(Get-AdminShares).Count -gt 0) { return $false }
  return $true
}

function Set-DramUnit {
  foreach ($n in @(Get-BoundAdapters)) { Disable-NetAdapterBinding -Name $n -ComponentID ms_server -ErrorAction SilentlyContinue }
  if (Get-AutoShare) { Set-SmbServerConfiguration -AutoShareWorkstation $false -Force -ErrorAction SilentlyContinue }
  # net.exe, not Remove-SmbShare: the cmdlet left them in place under winget configure's host
  foreach ($s in @(Get-AdminShares)) { & "$env:windir\System32\net.exe" share $s /delete /y 2>&1 | Out-Null }
}

function Clear-DramUnit {
  # the SMB server bound to every physical adapter again and the administrative shares allowed,
  # as Windows ships them; the shares come back when the Server service next starts (a restart)
  $names = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | ForEach-Object { [string]$_.Name })
  foreach ($n in $names) { Enable-NetAdapterBinding -Name $n -ComponentID ms_server -ErrorAction SilentlyContinue }
  if (-not (Get-AutoShare)) { Set-SmbServerConfiguration -AutoShareWorkstation $true -Force -ErrorAction SilentlyContinue }
  Write-Output ('the SMB server bound again on {0} adapter(s), administrative shares allowed (back after a restart)' -f $names.Count)
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
  'Clear' { Clear-DramUnit }
}
