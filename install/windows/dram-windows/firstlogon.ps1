# install/windows/dram-windows/firstlogon.ps1 - cabin's Windows 11 (docs/platforms/windows/README.md).
#
# Run once by autounattend.xml at the first sign-in (FirstLogonCommands), from
# C:\Windows\Setup\Scripts\dram-windows. Safe to run again by hand, as administrator:
#   powershell -ExecutionPolicy Bypass -File C:\Windows\Setup\Scripts\dram-windows\firstlogon.ps1
#
#   1. machine: Fast Startup and hibernation off, the hardware clock read as UTC (Arch keeps
#      it so), no automatic device encryption (BitLocker is turned on by hand), diagnostic
#      data at "required" only, no widgets board. The answer file set the first three
#      already; they are set again here and read back.
#   2. this user: no advertising ID, no tailored experiences, no web results or suggestions
#      in Start and Search, no silently installed "suggested" apps, file extensions shown.
#   3. apps through winget: Steam, Proton Pass. Without a network they are skipped; run the
#      script again later. The NVIDIA App is not in winget's catalogue (VM test, 2026-10-11):
#      Windows Update brings the driver; the App is a download from nvidia.com.
#   4. the account: automatic sign-in off; on the first run, the blank password the answer
#      file gave pj must be replaced at the next sign-in.
#   5. the Mac's way in, when the stick carried the Mac's public key as
#      dram-windows\authorized_keys: Windows' OpenSSH server, sshd and ssh-agent started at
#      every boot, the key in administrators_authorized_keys (SYSTEM and Administrators only),
#      the network Private, and sshd taking keys only through the base role's own unit
#      sshd-keys-only, which the stick carries as dram-windows\units\sshd-keys-only.ps1. The
#      first push from the Mac follows once pj has set a password.
#
# Nothing waits for a key at the end: under FirstLogonCommands nobody may be there to press
# one, and the log is the record: firstlogon.log beside this script. In the VM test (a file
# named vm-test beside it, put there by tests/windows-vm.sh) it also copies the log to the
# drive holding autounattend.xml and powers the VM off; a `password=<word>` line in vm-test
# (the test's --converge) sets that throwaway password on the first run instead of asking for
# one at the next sign-in, standing in for the owner's sign-out and in.

$ErrorActionPreference = 'Stop'
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$Log = Join-Path $Here 'firstlogon.log'
$VmTest = Test-Path (Join-Path $Here 'vm-test')
$VmPassword = $null
if ($VmTest) {
  foreach ($l in @(Get-Content -LiteralPath (Join-Path $Here 'vm-test') -ErrorAction SilentlyContinue)) {
    if ($l -match '^password=(\S+)\s*$') { $VmPassword = $Matches[1] }
  }
}
$FirstRun = -not (Test-Path (Join-Path $Here 'firstlogon.done'))
$script:Warnings = 0

function Say([string]$m) {
  $l = '{0:HH:mm:ss} {1}' -f (Get-Date), $m
  Add-Content -Path $Log -Value $l -Encoding UTF8
  Write-Host $l
}
function Step([string]$name, [scriptblock]$body) {
  try { & $body; Say "[ok] $name" }
  catch { $script:Warnings++; Say "[!] $name : $($_.Exception.Message)" }
}
function Set-Reg([string]$path, [string]$name, $value, [string]$type = 'DWord') {
  if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
  New-ItemProperty -Path $path -Name $name -Value $value -PropertyType $type -Force | Out-Null
}
function Get-Reg([string]$path, [string]$name) {
  try { (Get-ItemProperty -Path $path -Name $name -ErrorAction Stop).$name } catch { '<unset>' }
}

Say "== dram-windows first logon: $env:COMPUTERNAME, user $env:USERNAME, PowerShell $($PSVersionTable.PSVersion), first run: $FirstRun, VM test: $VmTest"
$os = Get-CimInstance Win32_OperatingSystem
Say "   $($os.Caption) $($os.Version) build $($os.BuildNumber)"

# --- 1. machine --------------------------------------------------------------------------
Step 'Fast Startup and hibernation off' {
  Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled' 0
  powercfg.exe /hibernate off
  if ($LASTEXITCODE) { throw "powercfg exit $LASTEXITCODE" }
}
Step 'hardware clock read as UTC (RealTimeIsUniversal = 1)' {
  Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\TimeZoneInformation' 'RealTimeIsUniversal' 1
}
Step 'no automatic device encryption (PreventDeviceEncryption = 1)' {
  Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\BitLocker' 'PreventDeviceEncryption' 1
}
Step 'diagnostic data: required only' {
  Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 1
}
Step 'no widgets board' {
  Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 0
}

# --- 2. this user ------------------------------------------------------------------------
Step 'no advertising ID, no tailored experiences' {
  Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0
  Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0
}
Step 'Start and Search: no web results, no suggestions, no suggested apps' {
  Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1
  $cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
  foreach ($n in 'SilentInstalledAppsEnabled', 'SystemPaneSuggestionsEnabled', 'SoftLandingEnabled',
    'SubscribedContent-310093Enabled', 'SubscribedContent-338388Enabled', 'SubscribedContent-338389Enabled',
    'SubscribedContent-353694Enabled', 'SubscribedContent-353696Enabled') { Set-Reg $cdm $n 0 }
  Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Start_IrisRecommendations' 0
}
Step 'Explorer shows file extensions' {
  Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'HideFileExt' 0
}

# --- 3. apps -----------------------------------------------------------------------------
function Get-Winget {
  $p = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
  # a new account's App Installer can take a while to register (first sign-in)
  for ($i = 0; $i -lt 60; $i++) {
    if (Test-Path $p) { return $p }
    if ($i -eq 0) {
      try { Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe } catch { }
    }
    Start-Sleep -Seconds 5
  }
  return $null
}
function Test-Online {
  for ($i = 0; $i -lt 24; $i++) {
    try {
      $r = Invoke-WebRequest -Uri 'https://cdn.winget.microsoft.com/cache/source.msix' -Method Head -UseBasicParsing -TimeoutSec 10
      if ($r.StatusCode -eq 200) { return $true }
    } catch { }
    Start-Sleep -Seconds 5
  }
  return $false
}
$winget = Get-Winget
if (-not $winget) {
  $script:Warnings++; Say '[!] winget did not appear (App Installer): apps skipped; run this script again later'
} elseif (-not (Test-Online)) {
  $script:Warnings++; Say '[!] no internet after 2 minutes: apps skipped; run this script again once online'
} else {
  # native commands with 2>&1 under 'Stop' throw on the first stderr line in PowerShell 5.1
  $ErrorActionPreference = 'Continue'
  Say "   winget $(& $winget --version)"
  $apps = @(
    @{ Name = 'Steam'; Args = @('--id', 'Valve.Steam') },
    @{ Name = 'Proton Pass'; Args = @('--id', 'Proton.ProtonPass') }
  )
  foreach ($a in $apps) {
    $out = & $winget install @($a.Args) --exact --source winget --silent --accept-package-agreements `
      --accept-source-agreements --disable-interactivity 2>&1 | Out-String
    $rc = $LASTEXITCODE
    Add-Content -Path $Log -Value ($out.Trim() -split "`r?`n" | Where-Object { $_ -match '\S' -and $_ -notmatch '^\s*[-\\|/]\s*$' -and $_ -notmatch '[\u2580-\u259F]' }) -Encoding UTF8
    # 0 installed; -1978335189 (0x8A15002B) already there, no newer version
    if ($rc -eq 0 -or $rc -eq -1978335189) { Say "[ok] $($a.Name) installed" }
    else { $script:Warnings++; Say "[!] $($a.Name): winget exit $rc (run this script again later)" }
  }
  $ErrorActionPreference = 'Stop'
}

# --- 4. the account ----------------------------------------------------------------------
Step 'automatic sign-in off' {
  $wl = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
  Set-ItemProperty -Path $wl -Name 'AutoAdminLogon' -Value '0'
  foreach ($n in 'DefaultPassword', 'AutoLogonCount') { Remove-ItemProperty -Path $wl -Name $n -ErrorAction SilentlyContinue }
}
if ($FirstRun -and $VmPassword) {
  # the owner sets a password at the sign-out and in before the first push; in the VM test's
  # converge nobody signs in, so this throwaway one stands in for it
  Step "$env:USERNAME's password: the VM test's throwaway one" {
    net.exe user $env:USERNAME $VmPassword | Out-Null
    if ($LASTEXITCODE) { throw "net user exit $LASTEXITCODE" }
  }
} elseif ($FirstRun) {
  Step "$env:USERNAME sets a password at the next sign-in" {
    net.exe user $env:USERNAME /logonpasswordchg:yes | Out-Null
    if ($LASTEXITCODE) { throw "net user exit $LASTEXITCODE" }
  }
}

# --- 5. the Mac's way in -----------------------------------------------------------------
# With the Mac's public key on the stick, the Mac reaches this PC as the first push needs it:
# Windows' OpenSSH server, the key where sshd reads an administrator's keys, a Private network
# (sshd's firewall rule answers Private networks only), and sshd taking keys only. That last part
# is the base role's unit sshd-keys-only itself, run from the stick as a converge runs it, so
# the first converge finds sshd_config in its state; the unit keeps its guards (no key in the
# keys file, no write; the new file checked with sshd.exe -t first) and restarts sshd at once
# here, since C:\ProgramData\dram\sshd-restart.ps1, which it leaves the restart to during a
# converge, arrives with the first push. ssh-agent runs too: the WSL clone signs through it.
$AuthKeys = Join-Path $Here 'authorized_keys'
$KeysOnly = Join-Path $Here 'units\sshd-keys-only.ps1'
$Capability = 'OpenSSH.Server~~~~0.0.1.0'
if (-not (Test-Path -LiteralPath $AuthKeys)) {
  Say '[skip] the Mac''s way in: no authorized_keys beside this script (OpenSSH by hand, docs/platforms/windows/README.md)'
} else {
  Step "OpenSSH Server ($Capability)" {
    if ([string](Get-WindowsCapability -Online -Name $Capability).State -ne 'Installed') {
      Add-WindowsCapability -Online -Name $Capability | Out-Null
    }
    if (-not (Get-Service -Name sshd -ErrorAction SilentlyContinue)) { throw 'no sshd service after the install (no network? run this script again once online)' }
  }
  if (Get-Service -Name sshd -ErrorAction SilentlyContinue) {
    Step 'sshd and ssh-agent start at every boot, and run now' {
      # the first start writes sshd_config and the host keys, which sshd.exe -t needs below
      foreach ($s in 'sshd', 'ssh-agent') {
        Set-Service -Name $s -StartupType Automatic
        Start-Service -Name $s
      }
    }
    Step 'the Mac''s key in administrators_authorized_keys, for SYSTEM and Administrators only' {
      $new = @(Get-Content -LiteralPath $AuthKeys | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -notmatch '^#' })
      if (@($new | Where-Object { $_ -match '(^|\s)(ssh-|ecdsa-|sk-)' }).Count -eq 0) { throw "$AuthKeys holds no public key" }
      $dst = Join-Path $env:ProgramData 'ssh\administrators_authorized_keys'
      $have = @()
      if (Test-Path -LiteralPath $dst) { $have = @(Get-Content -LiteralPath $dst | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
      # a run by hand adds what is missing and keeps every key already there
      $all = @($have) + @($new | Where-Object { $have -notcontains $_ })
      [IO.File]::WriteAllLines($dst, [string[]]$all, (New-Object System.Text.UTF8Encoding($false)))
      icacls.exe $dst /inheritance:r /grant '*S-1-5-18:F' /grant '*S-1-5-32-544:F' | Out-Null
      if ($LASTEXITCODE) { throw "icacls exit $LASTEXITCODE" }
    }
    Step 'the network is Private (sshd''s rule answers Private networks only)' {
      $profiles = @(Get-NetConnectionProfile -ErrorAction SilentlyContinue)
      if ($profiles.Count -eq 0) { throw 'no network connection to make Private (run this script again once online)' }
      foreach ($p in $profiles) {
        if ([string]$p.NetworkCategory -ne 'Private') { Set-NetConnectionProfile -InterfaceIndex $p.InterfaceIndex -NetworkCategory Private }
      }
      # the capability brings this rule; made here, by the same name, only if it did not
      if (-not (Get-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue)) {
        New-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -DisplayName 'OpenSSH SSH Server (sshd)' -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 -Profile Private | Out-Null
      }
    }
    Step 'sshd takes keys only (the unit sshd-keys-only, from the stick)' {
      if (-not (Test-Path -LiteralPath $KeysOnly)) { throw "$KeysOnly is not on the stick: sshd takes passwords until the first converge" }
      # as in a converge: native output on stderr (icacls, sshd.exe -t) does not throw under
      # Continue; the unit's own throws still do
      $ErrorActionPreference = 'Continue'
      $unit = [scriptblock]::Create([IO.File]::ReadAllText($KeysOnly))
      if (-not [bool](& $unit -Mode Test)) { & $unit -Mode Set | Out-Null }
      if ([string](Get-Service -Name sshd).Status -ne 'Running') { Start-Service -Name sshd }
      if (-not [bool](& $unit -Mode Test)) { throw 'sshd_config is not the one the unit declares' }
    }
  }
}

# --- read back ---------------------------------------------------------------------------
Say '== read back'
Say ("   HiberbootEnabled={0} RealTimeIsUniversal={1} PreventDeviceEncryption={2} AllowTelemetry={3}" -f
  (Get-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled'),
  (Get-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\TimeZoneInformation' 'RealTimeIsUniversal'),
  (Get-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\BitLocker' 'PreventDeviceEncryption'),
  (Get-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry'))
Say ("   hibernation file: {0}; time zone: {1}" -f (Test-Path 'C:\hiberfil.sys'), (Get-TimeZone).Id)
try {
  $bl = Get-BitLockerVolume -MountPoint 'C:' -ErrorAction Stop
  Say "   BitLocker on C: $($bl.VolumeStatus), protection $($bl.ProtectionStatus)"
} catch { Say '   BitLocker: no status (Home has no BitLocker)' }
try {
  $tpm = Get-Tpm
  Say "   TPM present $($tpm.TpmPresent), ready $($tpm.TpmReady); Secure Boot $(try { Confirm-SecureBootUEFI } catch { 'unknown' })"
} catch { Say '   TPM: no status' }
$sshd = Get-Service -Name sshd -ErrorAction SilentlyContinue
if ($sshd) {
  # the first uncommented value before a Match block is the one sshd takes (absent: yes)
  $pw = 'yes (the default)'
  foreach ($l in @(Get-Content -LiteralPath (Join-Path $env:ProgramData 'ssh\sshd_config') -ErrorAction SilentlyContinue)) {
    if ($l -match '^\s*Match\b') { break }
    if ($l -match '^\s*PasswordAuthentication\s+(\S+)') { $pw = $Matches[1]; break }
  }
  $nk = @(Get-Content -LiteralPath (Join-Path $env:ProgramData 'ssh\administrators_authorized_keys') -ErrorAction SilentlyContinue | Where-Object { $_ -match '(^|\s)(ssh-|ecdsa-|sk-)' }).Count
  Say ("   sshd {0}, starts {1}; PasswordAuthentication {2}; {3} key(s) in administrators_authorized_keys" -f $sshd.Status, $sshd.StartType, $pw, $nk)
} else { Say '   sshd: not installed' }

New-Item -Path (Join-Path $Here 'firstlogon.done') -ItemType File -Force | Out-Null
Say "== done: $script:Warnings warning(s)"

if ($VmTest) {
  # the test reads the log from the answer-file drive after the VM powers off
  $d = Get-PSDrive -PSProvider FileSystem | Where-Object { Test-Path (Join-Path $_.Root 'autounattend.xml') } | Select-Object -First 1
  if ($d) { Copy-Item -Path $Log -Destination (Join-Path $d.Root 'dram-windows\firstlogon.log') -Force }
  Stop-Computer -Force
} else {
  # no wait for a key: the first sign-in's window closes by itself, and a run by hand leaves
  # these lines in its own window
  Write-Host ''
  Write-Host 'Next (docs/platforms/windows/README.md): sign out and in to set your password; then, from'
  Write-Host 'the Mac, bin/push-windows.sh <host> --apply converges this PC. The GPU driver comes from'
  Write-Host 'Windows Update; BitLocker comes last, by hand, its recovery key in Proton Pass.'
}
