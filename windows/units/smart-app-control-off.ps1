# smart-app-control-off (windows/roles/base.nix): Smart App Control is off, not in evaluation
# (decisions/log.md#d152). A fresh Windows 11 ships it in evaluation (VerifiedAndReputable-
# PolicyState = 2), from which Windows may promote it to on by itself. On, it blocks every
# binary Microsoft's cloud does not know (this repo's own builds among them) and puts
# PowerShell into Constrained Language Mode whenever a user-mode code integrity policy is
# enforced, which breaks dram.ps1 (Add-Type, P/Invoke, the parser calls), every unit and
# debloat.ps1. Off is final without a reinstall; the decision took that.
# 0 off, 1 enforce, 2 evaluation (Microsoft's App Control for Business documentation); CiTool -r
# makes the code integrity engine reread its policies at once.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

$Key = 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy'
$Name = 'VerifiedAndReputablePolicyState'

function Get-State {
  # absent: a build without Smart App Control, which counts as off
  try { return [int](Get-ItemPropertyValue -Path $Key -Name $Name -ErrorAction Stop) } catch { return 0 }
}

function Get-DramUnit {
  @{ Result = ('smart app control state {0} (0 off, 1 on, 2 evaluation)' -f (Get-State)) }
}

function Test-DramUnit {
  (Get-State) -eq 0
}

function Set-DramUnit {
  if (-not (Test-Path $Key)) { New-Item -Path $Key -Force | Out-Null }
  Set-ItemProperty -Path $Key -Name $Name -Value 0 -Type DWord
  $ci = Join-Path $env:windir 'System32\CiTool.exe'
  if (Test-Path -LiteralPath $ci) { & $ci -r | Out-Null }
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
