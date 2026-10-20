# sudo-inbox (windows/roles/base.nix): the Sudo for Windows that 24H2 and later ship
# (C:\Windows\System32\sudo.exe, off as shipped) on, in its default forceNewWindow mode: `sudo
# <command>` runs the command elevated in a new window, as Arch's sudo is a word away. The
# other modes (disableInput, normal) run the elevated process inside the calling window, which
# Microsoft's own page names as an escalation path, so they stay off. A build without sudo.exe
# has nothing to set and tests true.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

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

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
