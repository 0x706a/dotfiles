# sshd-restart.ps1 - restarts Windows' OpenSSH once the converge that changed its config is
# over. The unit sshd-keys-only (windows/units/sshd-keys-only.ps1) writes sshd_config from an
# ssh connection and registers the one-shot SYSTEM task \dram\sshd-restart, 20 s out, to run this
# script: a restart from inside that connection would cut the converge under itself. The script
# waits until no converge or doctor has run (winget configure, dram.ps1, converge.ps1) for three
# polls in a row, restarts sshd, and removes its task. It never restarts sshd while one runs: after
# 12 hours of waiting it gives up and leaves the restart to the next boot, which reads the new file
# too. Log: sshd-restart.log beside this script.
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
$idle = 0
$limit = 12 * 3600
# three idle polls in a row: the gap between an apply and the doctor that follows it is no gap
while ($waited -lt $limit -and $idle -lt 3) {
  $b = @(Get-Busy)
  if ($b.Count -eq 0) { $idle++ } else {
    $idle = 0
    if ($waited % 60 -eq 0) { Say ('   busy: ' + ($b -join ', ')) }
  }
  Start-Sleep -Seconds 10
  $waited += 10
}
if ($idle -lt 3) {
  Say '[!] a converge ran for 12 hours: sshd is not restarted under it; the next boot reads the new sshd_config'
  Unregister-ScheduledTask -TaskPath '\dram\' -TaskName 'sshd-restart' -Confirm:$false -ErrorAction SilentlyContinue
  exit 1
}
try {
  Restart-Service -Name sshd -Force -ErrorAction Stop
  Say ('[ok] sshd restarted after {0} s: it takes the rules of sshd_config now' -f $waited)
} catch {
  Say ('[!] Restart-Service sshd: {0}' -f $_.Exception.Message)
}
Unregister-ScheduledTask -TaskPath '\dram\' -TaskName 'sshd-restart' -Confirm:$false -ErrorAction SilentlyContinue
Say '[ok] the task \dram\sshd-restart is removed'
