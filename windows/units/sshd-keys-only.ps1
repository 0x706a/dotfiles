# sshd-keys-only (windows/roles/base.nix): Windows' OpenSSH takes keys only, as Arch's
# harden.sh makes sshd. The whole of C:\ProgramData\ssh\sshd_config is declared below and
# written as one piece: no password or empty-password login, three tries, a short grace time,
# no agent forwarding, and the Match block Windows ships, which sends an administrator's login to
# administrators_authorized_keys (the Mac's key lives there). No AllowUsers line: the Match
# block admits administrators by their keys and a standard user by .ssh\authorized_keys, and
# the file is the same on every PC of the repo.
# Set refuses to write while administrators_authorized_keys holds no key, or holds keys sshd
# would ignore (a file others may read, or one written as UTF-16 or with a byte-order mark): a
# PC cannot lock its administrators out. It also keeps sshd starting with Windows. It checks the candidate with sshd.exe -t before it replaces the file, keeps the file
# readable by SYSTEM and Administrators only, and restarts sshd from a SYSTEM task
# (dram-windows/sshd-restart.ps1) that waits for the converge to end, so the ssh connection that
# runs this converge is not cut under it. Without that script, sshd restarts at once: so it does
# at a PC's first sign-in, where install/windows/dram-windows/firstlogon.ps1 runs this unit from
# the install stick (dram-windows\units\sshd-keys-only.ps1) before any push, and no ssh
# connection exists to cut.
# Keywords Windows' sshd does not know (KbdInteractiveAuthentication, StrictModes,
# PermitRootLogin, PidFile, PrintMotd, X11Forwarding) never go in: sshd would not start.
# Test compares the file's effective lines (no comments, no blank lines, one space between
# words) with the declared ones, the file's ACL, and sshd's start type (Automatic).
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
# -Mode Clear is its inverse: dram forget runs it as pj, elevated, and dram rollback -Apply
# for a unit the release before does not have.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set', 'Clear')][string]$Mode)

$SshDir = Join-Path $env:ProgramData 'ssh'
$Conf = Join-Path $SshDir 'sshd_config'
$Keys = Join-Path $SshDir 'administrators_authorized_keys'
# the file as it was before dram's first write, kept once by Set: dram forget puts it back
$Before = Join-Path $SshDir 'sshd_config.before-dram'
$Restart = 'C:\ProgramData\dram\sshd-restart.ps1'
$Declared = @(
  '# written by dram (windows/units/sshd-keys-only.ps1): keys only, as Arch''s harden.sh',
  'PubkeyAuthentication yes',
  'PasswordAuthentication no',
  'PermitEmptyPasswords no',
  'MaxAuthTries 3',
  'LoginGraceTime 30',
  'ClientAliveInterval 300',
  'ClientAliveCountMax 2',
  'AllowAgentForwarding no',
  'AuthorizedKeysFile .ssh/authorized_keys',
  'Subsystem sftp sftp-server.exe',
  'Match Group administrators',
  '       AuthorizedKeysFile __PROGRAMDATA__/ssh/administrators_authorized_keys'
)
# the identities the file may grant anything to: SYSTEM and Administrators
$Owners = @('S-1-5-18', 'S-1-5-32-544')

function Get-Effective([string[]]$lines) {
  # the lines sshd acts on: no comments, no blank lines, words one space apart
  @($lines | ForEach-Object { ($_ -replace '#.*$', '').Trim() -replace '\s+', ' ' } | Where-Object { $_ })
}
function Get-Sshd { [bool](Get-Service -Name sshd -ErrorAction SilentlyContinue) }
function Get-SshdExe {
  $svc = Get-CimInstance Win32_Service -Filter "Name='sshd'" -ErrorAction SilentlyContinue
  $p = $null
  if ($svc -and $svc.PathName) { $p = ([string]$svc.PathName).Trim('"') }
  if (-not $p -or -not (Test-Path -LiteralPath $p)) { $p = Join-Path $env:windir 'System32\OpenSSH\sshd.exe' }
  return $p
}
function Get-KeyCount {
  if (-not (Test-Path -LiteralPath $Keys)) { return 0 }
  @(Get-Content -LiteralPath $Keys -ErrorAction SilentlyContinue | Where-Object { $_ -match '^(ssh-|ecdsa-|sk-)' }).Count
}
function Test-Acl([string]$path) {
  try { $acl = Get-Acl -LiteralPath $path -ErrorAction Stop } catch { return $false }
  foreach ($a in @($acl.Access)) {
    $sid = $null
    try { $sid = $a.IdentityReference.Translate([Security.Principal.SecurityIdentifier]).Value } catch { return $false }
    if ($Owners -notcontains $sid) { return $false }
  }
  return $true
}
function Get-KeyFileProblem {
  # what sshd demands of administrators_authorized_keys before it reads it; a file it ignores
  # would leave every administrator with no way in once passwords are off
  if ((Get-KeyCount) -eq 0) { return 'holds no key' }
  if (-not (Test-Acl $Keys)) { return 'may be read by more than SYSTEM and Administrators (sshd ignores it then)' }
  $b = [IO.File]::ReadAllBytes($Keys)
  if ($b.Length -ge 2 -and (($b[0] -eq 0xFF -and $b[1] -eq 0xFE) -or ($b[0] -eq 0xFE -and $b[1] -eq 0xFF))) { return 'is UTF-16 (sshd reads ASCII or UTF-8 without a byte-order mark)' }
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return 'starts with a byte-order mark (sshd reads it as part of the first key)' }
  return ''
}
function Get-StartType {
  $s = Get-Service -Name sshd -ErrorAction SilentlyContinue
  if ($null -eq $s) { return '' }
  return [string]$s.StartType
}
function Protect-File([string]$path) {
  & icacls.exe $path /inheritance:r /grant '*S-1-5-32-544:F' /grant '*S-1-5-18:F' | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "sshd-keys-only: icacls on $path exited $LASTEXITCODE" }
}

function Get-DramUnit {
  if (-not (Get-Sshd)) { return @{ Result = 'no sshd service' } }
  $pw = 'default (yes)'
  foreach ($l in @(Get-Effective @(Get-Content -LiteralPath $Conf -ErrorAction SilentlyContinue))) {
    if ($l -match '^Match ') { break }
    if ($l -match '^PasswordAuthentication (\S+)$') { $pw = $Matches[1] }
  }
  @{ Result = ('PasswordAuthentication {0}, keys in administrators_authorized_keys {1}, acl strict {2}, start {3}' -f $pw, (Get-KeyCount), (Test-Acl $Conf), (Get-StartType)) }
}

function Test-DramUnit {
  if (-not (Get-Sshd)) { return $true }   # no server: nothing to harden
  if (-not (Test-Path -LiteralPath $Conf)) { return $false }
  $have = @(Get-Effective @(Get-Content -LiteralPath $Conf -ErrorAction SilentlyContinue))
  $want = @(Get-Effective $Declared)
  if ($have.Count -ne $want.Count) { return $false }
  for ($i = 0; $i -lt $want.Count; $i++) { if ($have[$i] -cne $want[$i]) { return $false } }
  if ((Get-StartType) -ne 'Automatic') { return $false }
  return (Test-Acl $Conf)
}

function Set-DramUnit {
  if (-not (Get-Sshd)) { return }
  $problem = Get-KeyFileProblem
  if ($problem) {
    throw ("sshd-keys-only: {0} {1}, so passwords stay on: put the Mac's public key there as one ASCII line (ssh-ed25519 ...), readable by SYSTEM and Administrators only (icacls ... /inheritance:r /grant *S-1-5-32-544:F /grant *S-1-5-18:F), then converge again. Nothing was changed." -f $Keys, $problem)
  }
  # sshd starts with Windows: a restart must never leave the Mac without its way in
  if ((Get-StartType) -ne 'Automatic') { Set-Service -Name sshd -StartupType Automatic }
  $exe = Get-SshdExe
  if (-not (Test-Path -LiteralPath $exe)) { throw "sshd-keys-only: $exe is missing; the candidate cannot be checked. Nothing was changed." }
  $tmp = Join-Path $SshDir 'sshd_config.dram-candidate'
  [IO.File]::WriteAllText($tmp, (($Declared -join "`r`n") + "`r`n"), [Text.Encoding]::ASCII)
  Protect-File $tmp
  $check = @(& $exe -t -f $tmp 2>&1 | ForEach-Object { [string]$_ })
  if ($LASTEXITCODE -ne 0) {
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    throw ('sshd-keys-only: sshd.exe -t refused the declared sshd_config (exit {0}): {1}. Nothing was changed.' -f $LASTEXITCODE, ($check -join ' | '))
  }
  # one atomic swap; the first one keeps Windows' own file as sshd_config.before-dram
  $backup = $Conf + '.before-dram'
  if (-not (Test-Path -LiteralPath $Conf)) { Move-Item -LiteralPath $tmp -Destination $Conf -Force }
  elseif (Test-Path -LiteralPath $backup) { [IO.File]::Replace($tmp, $Conf, [NullString]::Value) }
  else { [IO.File]::Replace($tmp, $Conf, $backup) }
  Protect-File $Conf
  # the restart, detached: a SYSTEM task 20 s from now runs sshd-restart.ps1, which waits while a
  # converge or a doctor is running, restarts sshd, and removes the task; a login already open
  # keeps the rules it logged in with, the next login takes keys only
  if (Test-Path -LiteralPath $Restart) {
    $a = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File ' + $Restart)
    $p = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    $t = New-ScheduledTaskTrigger -Once -At (Get-Date).AddSeconds(20)
    $s = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 13) -MultipleInstances IgnoreNew
    Register-ScheduledTask -TaskPath '\dram\' -TaskName 'sshd-restart' -Action $a -Principal $p -Trigger $t -Settings $s -Force | Out-Null
  } else {
    # no script to wait with: the first sign-in (firstlogon.ps1, nothing connected yet) or a
    # build without it; restart now, and a connection running this one may be cut
    Restart-Service -Name sshd -Force -ErrorAction SilentlyContinue
  }
}

function Clear-DramUnit {
  # the file from before dram's first write, when Set kept one; otherwise the keys-only file
  # stays: a forget never turns passwords on unless the file before did. No restart here: it
  # would cut the ssh connection that runs this; sshd reads the file at its next start
  if (-not (Get-Sshd)) { Write-Output 'no sshd service: nothing to put back'; return }
  if (-not (Test-Path -LiteralPath $Before)) {
    Write-Output "sshd_config stays keys-only: there is no copy from before dram ($Before)"
    return
  }
  Copy-Item -LiteralPath $Before -Destination $Conf -Force
  Protect-File $Conf
  Remove-Item -LiteralPath $Before -Force
  $pw = 'yes (sshd''s default)'
  foreach ($l in @(Get-Effective @(Get-Content -LiteralPath $Conf -ErrorAction SilentlyContinue))) {
    if ($l -match '^Match ') { break }
    if ($l -match '^PasswordAuthentication (\S+)$') { $pw = $Matches[1] }
  }
  Write-Output ('[!] sshd_config is the file from before dram again, PasswordAuthentication {0}: sshd takes it at its next start (Restart-Service sshd, or a restart)' -f $pw)
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
  'Clear' { Clear-DramUnit }
}
