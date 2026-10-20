# sudo-inbox (windows/roles/base.nix): the Sudo for Windows that 24H2 and later ship
# (C:\Windows\System32\sudo.exe, off as shipped) on, in its default forceNewWindow mode: `sudo
# <command>` runs the command elevated in a new window, as Arch's sudo is a word away. The
# other modes (disableInput, normal) run the elevated process inside the calling window, which
# Microsoft's own page names as an escalation path, so they stay off. A build without sudo.exe
# has nothing to set and tests true.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
# -Mode Clear is its inverse: dram forget runs it as pj, elevated, and dram rollback -Apply
# for a unit the release before does not have.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set', 'Clear')][string]$Mode)

$sudo = Join-Path $env:windir 'System32\sudo.exe'

function Get-SudoConfig {
  # the one line `sudo config` prints ("Sudo is disabled on this machine", or the mode it runs in)
  $ErrorActionPreference = 'Continue'
  return ((@(& $sudo config 2>&1 | ForEach-Object { [string]$_ }) -join ' ').Trim())
}

function Get-DramUnit {
  if (-not (Test-Path -LiteralPath $sudo)) { return @{ Result = 'no inbox sudo on this build' } }
  @{ Result = (Get-SudoConfig) }
}

function Test-DramUnit {
  if (-not (Test-Path -LiteralPath $sudo)) { return $true }
  # sudo config says "Sudo is currently in Force New Window mode on this machine"
  return [bool]((Get-SudoConfig) -match 'Force New Window|forceNewWindow')
}

function Set-DramUnit {
  if (-not (Test-Path -LiteralPath $sudo)) { return }
  $ErrorActionPreference = 'Continue'
  & $sudo config --enable forceNewWindow 2>&1 | Out-Null
}

function Clear-DramUnit {
  # off, as Windows ships it: sudo's own switch (sudo config --enable disable, which writes
  # Enabled 0 under HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Sudo); the value is written
  # directly when a build's sudo does not take the word
  if (-not (Test-Path -LiteralPath $sudo)) { Write-Output 'no inbox sudo on this build: nothing to turn off'; return }
  $ErrorActionPreference = 'Continue'
  & $sudo config --enable disable 2>&1 | Out-Null
  $k = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Sudo'
  $v = $null
  try { $v = Get-ItemPropertyValue -Path $k -Name Enabled -ErrorAction Stop } catch { }
  if ($null -ne $v -and [int]$v -ne 0) { New-ItemProperty -Path $k -Name Enabled -PropertyType DWord -Value 0 -Force | Out-Null }
  Write-Output 'the inbox sudo is off, as Windows ships it'
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
  'Clear' { Clear-DramUnit }
}
