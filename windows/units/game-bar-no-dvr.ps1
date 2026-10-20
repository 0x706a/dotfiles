# game-bar-no-dvr (windows/roles/gaming.nix): Game Bar's background recording off for this user:
# no game capture (AppCaptureEnabled) and no "record what happened" buffer
# (HistoricalCaptureEnabled), which costs frame time in every game while the NVIDIA App and OBS
# record when asked, and Game DVR off in the game config store (GameDVR_Enabled). Game Bar
# itself stays, with Win+G, its widgets and the Xbox sign-in games use. Not the AllowGameDVR
# policy, which turns recording off for every account and locks the switch in Settings.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7, pj's context.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

# key -> { value name = DWORD }
$Values = @{
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' = @{ AppCaptureEnabled = 0; HistoricalCaptureEnabled = 0 }
  'HKCU:\System\GameConfigStore' = @{ GameDVR_Enabled = 0 }
}

function Get-DramUnit {
  $s = @()
  foreach ($k in $Values.Keys) {
    foreach ($n in $Values[$k].Keys) {
      $cur = 'unset'
      try { $cur = [string](Get-ItemPropertyValue -Path $k -Name $n -ErrorAction Stop) } catch { }
      $s += ('{0}={1}' -f $n, $cur)
    }
  }
  @{ Result = ($s -join ', ') }
}

function Test-DramUnit {
  foreach ($k in $Values.Keys) { foreach ($n in $Values[$k].Keys) { try { if ((Get-ItemPropertyValue -Path $k -Name $n -ErrorAction Stop) -ne $Values[$k][$n]) { return $false } } catch { return $false } } }
  return $true
}

function Set-DramUnit {
  foreach ($k in $Values.Keys) {
    if (-not (Test-Path $k)) { New-Item -Path $k -Force | Out-Null }
    foreach ($n in $Values[$k].Keys) { New-ItemProperty -Path $k -Name $n -Value $Values[$k][$n] -PropertyType DWord -Force | Out-Null }
  }
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
