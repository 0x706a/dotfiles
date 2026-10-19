# wsl-receive-task (windows/roles/wsl.nix): the task dram-wsl-receive, run as the signed-in
# user at sign-in and daily at 12:00: `wsl.exe -d <distro> -u <user> -- bash -lc 'dram receive'`,
# which pulls the bundle bin/push-host.sh --wsl staged in C:\ProgramData\dram into the clone's
# ~/git/dotfiles (no sudo, nothing switched: dram update inside the clone stays the person's
# step, since it asks for the password). The clone starts for it and stops again when idle.
# The facts (distro, user) come from the render's wsl\facts.txt. A login shell (bash -l) so the
# clone's PATH holds dram.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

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
  $arg = [string](@($t.Actions)[0].Arguments)
  return [bool](($t.State -ne 'Disabled') -and ($arg -match 'dram receive') -and ($arg -match ('-d ' + [regex]::Escape($f.distro) + ' ')))
}

function Set-DramUnit {
  $f = Get-Facts
  if (-not $f.distro) { throw "$Facts is not staged (the render's wsl\facts.txt; the wsl role)" }
  $who = "$env:USERDOMAIN\$env:USERNAME"
  $a = New-ScheduledTaskAction -Execute (Join-Path $env:windir 'System32\wsl.exe') -Argument ("-d {0} -u {1} -- bash -lc 'dram receive'" -f $f.distro, $f.user)
  $p = New-ScheduledTaskPrincipal -UserId $who -LogonType Interactive
  $tr = @((New-ScheduledTaskTrigger -AtLogOn -User $who), (New-ScheduledTaskTrigger -Daily -At '12:00'))
  $st = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 10) -MultipleInstances IgnoreNew
  Register-ScheduledTask -TaskName $Task -Action $a -Principal $p -Settings $st -Trigger $tr -Force | Out-Null
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
