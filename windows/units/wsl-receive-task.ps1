# wsl-receive-task (windows/roles/wsl.nix): the task dram-wsl-receive, run as the signed-in
# user two minutes after sign-in: `wsl.exe -d <distro> -u <user> -- bash -lc 'dram receive'`,
# which pulls the bundle bin/push-host.sh --wsl staged in C:\ProgramData\dram into the clone's
# ~/git/dotfiles (no sudo, nothing switched: dram update inside the clone stays the person's
# step, since it asks for the password). The clone starts for it and stops again when idle.
# The facts (distro, user) come from the render's wsl\facts.txt. A login shell (bash -l) so the
# clone's PATH holds dram. It runs through conhost --headless, as dram.ps1 starts apply-live:
# Windows Terminal hosts every console program here, and a window must never open over a game.
# No daily run either: the clone's VM would boot in the middle of one; a push reaches the clone at
# the next sign-in.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
# -Mode Clear is its inverse: dram forget runs it as pj, elevated, and dram rollback -Apply
# for a unit the release before does not have.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set', 'Clear')][string]$Mode)

$Task = 'dram-wsl-receive'
$Facts = 'C:\ProgramData\dram\wsl\facts.txt'

function Get-Facts {
  $f = @{ distro = ''; user = '' }
  if (Test-Path -LiteralPath $Facts) {
    foreach ($l in [IO.File]::ReadAllLines($Facts)) {
      if ($l -match '^([a-z]+)=(.*)$') { $f[$Matches[1]] = $Matches[2].Trim() }
    }
  }
  return $f
}
function Get-Task {
  $t = $null
  try { $t = Get-ScheduledTask -TaskName $Task -ErrorAction Stop } catch { }
  return $t
}

function Get-DramUnit {
  $t = Get-Task
  if ($null -eq $t) { return @{ Result = "$Task absent" } }
  @{ Result = ('{0} {1}: {2}' -f $Task, $t.State, [string](@($t.Actions)[0].Arguments)) }
}

function Test-DramUnit {
  $f = Get-Facts
  if (-not $f.distro) { return $false }
  $t = Get-Task
  if ($null -eq $t) { return $false }
  $act = @($t.Actions)[0]
  $arg = [string]$act.Arguments
  $exe = [string]$act.Execute
  $triggers = @($t.Triggers)
  return [bool](($t.State -ne 'Disabled') -and ($exe -match 'conhost\.exe$') -and ($arg -match '^--headless ') -and ($arg -match 'dram receive') -and ($arg -match ('-d ' + [regex]::Escape($f.distro) + ' ')) -and ($triggers.Count -eq 1))
}

function Set-DramUnit {
  $f = Get-Facts
  if (-not $f.distro) { throw "$Facts is not staged (the render's wsl\facts.txt; the wsl role)" }
  # the account as Windows names it (CABIN\pj): USERDOMAIN reads WORKGROUP in winget configure's host
  $who = [Security.Principal.WindowsIdentity]::GetCurrent().Name
  $wsl = Join-Path $env:windir 'System32\wsl.exe'
  $a = New-ScheduledTaskAction -Execute (Join-Path $env:windir 'System32\conhost.exe') -Argument ("--headless {0} -d {1} -u {2} -- bash -lc 'dram receive'" -f $wsl, $f.distro, $f.user)
  $p = New-ScheduledTaskPrincipal -UserId $who -LogonType Interactive
  $tr = New-ScheduledTaskTrigger -AtLogOn -User $who
  $tr.Delay = 'PT2M'
  $st = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 10) -MultipleInstances IgnoreNew
  Register-ScheduledTask -TaskName $Task -Action $a -Principal $p -Settings $st -Trigger $tr -Force | Out-Null
}

function Clear-DramUnit {
  # the task goes: the clone takes a staged bundle only when dram receive runs in it by hand
  Unregister-ScheduledTask -TaskName $Task -Confirm:$false -ErrorAction SilentlyContinue
  Write-Output "the task $Task is gone"
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
  'Clear' { Clear-DramUnit }
}
