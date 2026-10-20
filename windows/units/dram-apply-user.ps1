# dram-apply-user (windows/roles/base.nix): the PC converges itself at sign-in when it needs to.
# The task \dram\apply-user starts two minutes after pj signs in (the network and the desktop
# are up by then), hidden (conhost --headless, as dram.ps1 starts apply-live.ps1), elevated as
# pj (Highest: an administrator's task elevates without a prompt), and runs
# `dram apply -Phase 10,20,30,40 -IfStale`. -IfStale ends at once on a current PC; it applies
# when the live release was never applied, a phase it names never ran for that release, Windows'
# build moved since the last apply (a Windows update brings defaults back), or the last apply
# failed and that was over an hour ago (a bad release never loops at every sign-in). Phase 00,
# debloat, stays a hand step: an uninstaller there can want clicks. Two hours at most, never two
# runs at once; autostart.ps1 keeps every \dram\ task. Never SYSTEM: dram apply converges pj's
# own settings and runs pj's winget.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
# -Mode Clear is its inverse: dram forget runs it as pj, elevated, and dram rollback -Apply
# for a unit the release before does not have.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set', 'Clear')][string]$Mode)

$Exe = Join-Path $env:windir 'System32\conhost.exe'
$Line = '--headless "' + (Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe') + '" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File C:\ProgramData\dram\dram.ps1 apply -Phase 10,20,30,40 -IfStale'

function Get-Task {
  $t = $null
  try { $t = Get-ScheduledTask -TaskPath '\dram\' -TaskName 'apply-user' -ErrorAction Stop } catch { }
  return $t
}

function Get-DramUnit {
  $t = Get-Task
  if ($null -eq $t) { return @{ Result = '\dram\apply-user absent' } }
  @{ Result = ('\dram\apply-user {0}, as {1} ({2}): {3}' -f $t.State, $t.Principal.UserId, $t.Principal.RunLevel, [string](@($t.Actions)[0].Arguments)) }
}

function Test-DramUnit {
  $t = Get-Task
  if ($null -eq $t) { return $false }
  $a = @($t.Actions)
  $tr = @($t.Triggers | Where-Object { $_ -and $_.CimClass.CimClassName -eq 'MSFT_TaskLogonTrigger' })
  if ($a.Count -ne 1 -or $tr.Count -ne 1) { return $false }
  $me = '(^|\\)' + [regex]::Escape($env:USERNAME) + '$'
  return [bool](([string]$t.State -ne 'Disabled') -and ([string]$a[0].Execute -eq $Exe) -and ([string]$a[0].Arguments -eq $Line) -and
    ([string]$t.Principal.RunLevel -eq 'Highest') -and ([string]$t.Principal.UserId -match $me) -and ([string]$tr[0].UserId -match $me))
}

function Set-DramUnit {
  # the account as Windows names it (CABIN\pj): USERDOMAIN reads WORKGROUP in winget configure's host
  $who = [Security.Principal.WindowsIdentity]::GetCurrent().Name
  $a = New-ScheduledTaskAction -Execute $Exe -Argument $Line
  $p = New-ScheduledTaskPrincipal -UserId $who -LogonType Interactive -RunLevel Highest
  $tr = New-ScheduledTaskTrigger -AtLogOn -User $who
  $tr.Delay = 'PT2M'
  $st = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 2) -MultipleInstances IgnoreNew
  Register-ScheduledTask -TaskPath '\dram\' -TaskName 'apply-user' -Action $a -Principal $p -Trigger $tr -Settings $st -Force | Out-Null
}

function Clear-DramUnit {
  # the task goes: nothing converges this PC at sign-in any more
  Unregister-ScheduledTask -TaskPath '\dram\' -TaskName 'apply-user' -Confirm:$false -ErrorAction SilentlyContinue
  Write-Output 'the task \dram\apply-user is gone: nothing converges this PC at sign-in'
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
  'Clear' { Clear-DramUnit }
}
