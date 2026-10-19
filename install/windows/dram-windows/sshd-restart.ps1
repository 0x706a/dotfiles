# sshd-restart.ps1 - restarts Windows' OpenSSH once the converge that changed its config is
# over. The unit sshd-keys-only (windows/units/sshd-keys-only.ps1) writes sshd_config from an
# ssh connection and registers the one-shot SYSTEM task \dram\sshd-restart, 20 s out, to run this
# script: a restart from inside that connection would cut the converge under itself. The script
# waits while a converge or a doctor runs (winget configure, dram.ps1, converge.ps1), up to an
# hour, restarts sshd, and removes its task. Log: sshd-restart.log beside this script.
# Windows PowerShell 5.1, ASCII.
param([switch]$DryRun)
$ErrorActionPreference = 'Continue'
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$Log = Join-Path $Here 'sshd-restart.log'
function Say([string]$m) { $l = '{0:yyyy-MM-dd HH:mm:ss} {1}' -f (Get-Date), $m; Add-Content -Path $Log -Value $l -Encoding UTF8; Write-Output $l }

function Get-Busy {
  # the processes of a converge or a doctor; this script's own command line matches none of them
  @(Get-CimInstance Win32_Process -Filter "Name='winget.exe' or Name='powershell.exe' or Name='pwsh.exe' or Name='ConfigurationRemotingServer.exe'" -ErrorAction SilentlyContinue |
    Where-Object { [string]$_.CommandLine -match 'winget(\.exe)?["'' ]+configure|dram\.ps1|converge\.ps1|ConfigurationRemotingServer' } |
    ForEach-Object { '{0} ({1})' -f $_.Name, $_.ProcessId })
}

if ($DryRun) {
  $b = @(Get-Busy)
  if ($b.Count -gt 0) { Write-Output ('would wait for: ' + ($b -join ', ')) }
  Write-Output 'would restart sshd and remove the task \dram\sshd-restart'
  exit 0
}

Say '== sshd-restart: waiting for the converge to end'
$waited = 0
while ($waited -lt 3600) {
  $b = @(Get-Busy)
  if ($b.Count -eq 0) { break }
  if ($waited % 60 -eq 0) { Say ('   busy: ' + ($b -join ', ')) }
  Start-Sleep -Seconds 10
  $waited += 10
}
if ($waited -ge 3600) { Say '[!] an hour passed with a converge still running: restarting sshd anyway' }
try {
  Restart-Service -Name sshd -Force -ErrorAction Stop
  Say ('[ok] sshd restarted after {0} s: it takes the rules of sshd_config now' -f $waited)
} catch {
  Say ('[!] Restart-Service sshd: {0}' -f $_.Exception.Message)
}
Unregister-ScheduledTask -TaskPath '\dram\' -TaskName 'sshd-restart' -Confirm:$false -ErrorAction SilentlyContinue
Say '[ok] the task \dram\sshd-restart is removed'
