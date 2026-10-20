# power-laptop (windows/hosts/thermos.nix): a laptop's power, as Arch's hypridle keeps one
# (dotfiles/.config/hypr/hypridle.conf): the screen locks at 30 min idle on either power; on
# battery the screen goes off and the laptop sleeps at 30 min idle, as hypridle suspends it, a
# hibernate timeout of 30 min takes it on from sleep to hibernation, and a closed lid hibernates
# it at once, so a laptop in a bag neither drains nor warms (Windows' sleep on this hardware is
# Modern Standby, not Arch's S3); on AC it never sleeps or hibernates by itself, the screen goes
# off at 45 min, and a closed lid sleeps, as logind suspends an undocked laptop. Hibernation is
# on for this (cabin-win keeps it off); Fast Startup stays off by the host's no-fast-startup.
# The Balanced scheme with these values set by powercfg (timeouts in seconds; the lid's action
# 0 nothing, 1 sleep, 2 hibernate, 3 shut down); Test reads each one back.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

$Want = @(
  @{ Sub = 'SUB_VIDEO'; Setting = 'VIDEOIDLE'; Ac = 2700; Dc = 1800 },
  @{ Sub = 'SUB_SLEEP'; Setting = 'STANDBYIDLE'; Ac = 0; Dc = 1800 },
  @{ Sub = 'SUB_SLEEP'; Setting = 'HIBERNATEIDLE'; Ac = 0; Dc = 1800 },
  @{ Sub = 'SUB_BUTTONS'; Setting = 'LIDACTION'; Ac = 1; Dc = 2 }
)
$LockSecs = 1800
$Policy = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
$Balanced = '381b4222-f694-41f0-9685-ff5bb260df2e'

function Get-Index([string]$sub, [string]$setting) {
  # the active scheme's AC and DC values of one setting; -1 where powercfg names none
  $r = @(-1, -1)
  foreach ($l in @(powercfg.exe /query SCHEME_CURRENT $sub $setting)) {
    if ([string]$l -match 'Current AC Power Setting Index:\s*0x([0-9a-fA-F]+)') { $r[0] = [Convert]::ToInt32($Matches[1], 16) }
    if ([string]$l -match 'Current DC Power Setting Index:\s*0x([0-9a-fA-F]+)') { $r[1] = [Convert]::ToInt32($Matches[1], 16) }
  }
  return , $r
}
function Get-Hibernate {
  $v = 0
  try { $v = Get-ItemPropertyValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -Name HibernateEnabled -ErrorAction Stop } catch { }
  return [bool]($v -eq 1)
}
function Get-Lock {
  $v = -1
  try { $v = Get-ItemPropertyValue -Path $Policy -Name InactivityTimeoutSecs -ErrorAction Stop } catch { }
  return $v
}

function Get-DramUnit {
  $parts = @(foreach ($w in $Want) { $i = Get-Index $w.Sub $w.Setting; '{0} {1}/{2}' -f $w.Setting, $i[0], $i[1] })
  @{ Result = ('hibernation {0}; lock {1} s; {2} (AC/DC)' -f (Get-Hibernate), (Get-Lock), ($parts -join ', ')) }
}

function Test-DramUnit {
  if (-not (Get-Hibernate)) { return $false }
  if ((Get-Lock) -ne $LockSecs) { return $false }
  foreach ($w in $Want) {
    $i = Get-Index $w.Sub $w.Setting
    if ($i[0] -ne $w.Ac -or $i[1] -ne $w.Dc) { return $false }
  }
  return $true
}

function Set-DramUnit {
  # hibernation first: the lid's hibernate action and the hibernate timeout need it
  powercfg.exe /hibernate on | Out-Null
  powercfg.exe /setactive $Balanced | Out-Null
  foreach ($w in $Want) {
    powercfg.exe /setacvalueindex SCHEME_CURRENT $w.Sub $w.Setting $w.Ac | Out-Null
    powercfg.exe /setdcvalueindex SCHEME_CURRENT $w.Sub $w.Setting $w.Dc | Out-Null
  }
  # values written into the active scheme apply once it is made active again
  powercfg.exe /setactive SCHEME_CURRENT | Out-Null
  if (-not (Test-Path $Policy)) { New-Item -Path $Policy -Force | Out-Null }
  New-ItemProperty -Path $Policy -Name InactivityTimeoutSecs -PropertyType DWord -Value $LockSecs -Force | Out-Null
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
