# windows-features-trim (windows/roles/base.nix): the optional parts of Windows nothing here
# uses, removed. Capabilities: Windows Hello face (it needs an infrared camera; cabin's Razer
# Kiyo has none), Steps Recorder (deprecated by Microsoft), the Math Input Panel (pen only),
# the PowerShell ISE (deprecated; VSCodium is the editor), OneSync (the sync engine of the Mail,
# Calendar and People apps, all gone) and the Print Management console. Optional features: Work
# Folders (an enterprise file sync), the Internet Printing client (IPP over HTTP) and SMB Direct
# (SMB over RDMA, which no adapter here has). Kept, by not being listed: Virtual Machine
# Platform (WSL 2), Print to PDF, Media Playback, .NET 3.5, Windows Sandbox (the dev role's
# windows-sandbox), OpenSSH, the language and handwriting packs. A capability is matched by its
# name before the version (Hello.Face.20134~~~~0.0.1.0 is Hello.Face.20134), so a new version is
# caught too. A PC with an infrared camera that wants Windows Hello face drops this unit in its
# host file. Removing some of them takes a restart: until then they read Uninstall Pending or
# Disable Pending, which Get reports and Test accepts, and dram status shows Windows' pending
# restart. The DISM cmdlets (Get-WindowsCapability and the rest) do not load in winget
# configure's PowerShell 7 host (COMException 0x80040154, class not registered), so the unit
# runs dism.exe itself, in English so its State column parses whatever the display language;
# /Get-Capabilities takes 10 to 30 s, so each listing runs once per Test or Set.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7, elevated.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

$Capabilities = @('Hello.Face.20134', 'App.StepsRecorder', 'MathRecognizer', 'Microsoft.Windows.PowerShell.ISE', 'OneCoreUAP.OneSync', 'Print.Management.Console')
$Features = @('WorkFolders-Client', 'Printing-Foundation-InternetPrinting-Client', 'SmbDirect')
# the states that still count as there (dism /English's words)
$CapabilityOn = @('Installed', 'Install Pending', 'Partially Installed')
$FeatureOn = @('Enabled', 'Enable Pending')
# 64-bit dism.exe even from a 32-bit host (a 32-bit dism cannot service a running 64-bit Windows)
$Dism = Join-Path $env:windir $(if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) { 'Sysnative\dism.exe' } else { 'System32\dism.exe' })

function Invoke-Dism([string[]]$a) {
  # dism.exe /English /Online <a>: its output lines and exit code (0 done, 3010 done once Windows
  # restarts); a native command's stderr is a terminating error in 5.1 under Stop, hence Continue
  $ErrorActionPreference = 'Continue'
  $lines = @(& $Dism /English /Online @a 2>&1 | ForEach-Object { [string]$_ })
  return @{ Code = $LASTEXITCODE; Lines = $lines }
}

function Get-Table([string[]]$a) {
  # name -> state from a /Format:Table listing; throws when dism fails
  $r = Invoke-Dism $a
  if ($r.Code -ne 0) {
    $last = @($r.Lines | Where-Object { $_ -match '\S' } | Select-Object -Last 2) -join ' '
    throw ('dism {0} exited {1}: {2}' -f ($a -join ' '), $r.Code, $last)
  }
  $t = @{}
  foreach ($l in $r.Lines) {
    if ($l -match '^\s*([^\s|]+)\s*\|\s*(\S.*?)\s*$') {
      $name = $matches[1]
      $state = $matches[2]
      if ($name -notmatch '^-+$') { $t[$name] = $state }
    }
  }
  return $t
}

function Get-Listed {
  # the listed capabilities and features this PC has, with their states, from one listing each
  $found = @()
  $caps = Get-Table @('/Get-Capabilities', '/Format:Table')
  foreach ($k in @($caps.Keys)) {
    if ($Capabilities -contains (([string]$k) -split '~')[0]) { $found += [pscustomobject]@{ Kind = 'capability'; Name = [string]$k; State = [string]$caps[$k] } }
  }
  $feats = Get-Table @('/Get-Features', '/Format:Table')
  foreach ($k in @($feats.Keys)) {
    if ($Features -contains [string]$k) { $found += [pscustomobject]@{ Kind = 'feature'; Name = [string]$k; State = [string]$feats[$k] } }
  }
  return $found
}

function Test-On($x) {
  if ($x.Kind -eq 'capability') { return ($CapabilityOn -contains $x.State) }
  return ($FeatureOn -contains $x.State)
}

function Get-DramUnit {
  try {
    $all = @(Get-Listed)
    $on = @($all | Where-Object { Test-On $_ } | ForEach-Object { $_.Name })
    $pending = @($all | Where-Object { $_.State -like '*Pending' -and -not (Test-On $_) } | ForEach-Object { $_.Name })
    $s = $(if ($on.Count -eq 0) { 'none of the listed parts is on' } else { 'on: ' + ($on -join ', ') })
    if ($pending.Count -gt 0) { $s += '; restart pending: ' + ($pending -join ', ') }
  } catch { $s = $_.Exception.Message }
  @{ Result = $s }
}

function Test-DramUnit {
  try { $on = @(Get-Listed | Where-Object { Test-On $_ }) } catch { return $false }
  return [bool]($on.Count -eq 0)
}

function Set-DramUnit {
  $failed = @()
  $restart = $false
  foreach ($x in @(Get-Listed | Where-Object { Test-On $_ })) {
    if ($x.Kind -eq 'capability') { $r = Invoke-Dism @('/Remove-Capability', ('/CapabilityName:' + $x.Name), '/NoRestart') }
    else { $r = Invoke-Dism @('/Disable-Feature', ('/FeatureName:' + $x.Name), '/NoRestart') }
    if ($r.Code -eq 3010) { $restart = $true }
    elseif ($r.Code -ne 0) { $failed += ('{0} (dism exit {1})' -f $x.Name, $r.Code) }
  }
  if ($restart) { Write-Warning 'windows-features-trim: a restart finishes the removal' }
  if ($failed.Count -gt 0) { throw ('could not remove ' + ($failed -join ', ')) }
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
