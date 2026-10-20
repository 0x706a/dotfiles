# wsl-distro-present (windows/roles/wsl.nix): the Arch clone is registered for this user at
# <location>\<distro> (WSL's per-user key under HKCU\...\Lxss), its default user is the clone's
# login (DefaultUid 1000, so a lost /etc/wsl.conf cannot make every session root). Whether its
# VHDX is sparse is reported, not set: WSL 2.5.6 put `wsl --manage --set-sparse` behind an
# --allow-unsafe flag, which a converge does not pass. The facts come from the render's wsl\facts.txt
# (distro, user, location, pc). Nothing here starts the distro: what lives in its /etc is the
# clone's own dram apply (system/wsl-setup.sh), and Test stays cheap.
# Set: an unregistered clone is wsl.ps1's to build (it asks for the password, which this cannot
# type), so it throws with that command. A registered one is terminated, then
# `wsl --manage --set-default-user` fixes the default user - only while no distribution runs,
# since --terminate would cut a VSCodium session or a kind cluster: with one running, or when
# wsl.exe cannot say, it throws "pending", and dram apply says so.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

$Facts = 'C:\ProgramData\dram\wsl\facts.txt'
$Wsl = Join-Path $env:windir 'System32\wsl.exe'
$Lxss = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss'

function Get-Facts {
  $f = @{ distro = ''; user = ''; location = 'C:\WSL'; pc = '' }
  if (Test-Path -LiteralPath $Facts) {
    foreach ($l in [IO.File]::ReadAllLines($Facts)) {
      if ($l -match '^([a-z]+)=(.*)$') { $f[$Matches[1]] = $Matches[2].Trim() }
    }
  }
  return $f
}
function Get-Prop($o, [string]$name) {
  # a value of a registry key read as an object, or $null when the key lacks it (strict mode
  # throws on a missing property)
  if ($null -eq $o) { return $null }
  $q = $o.PSObject.Properties[$name]
  if ($null -eq $q) { return $null }
  return $q.Value
}
function Get-Distro([string]$name) {
  # the registration: the key under Lxss whose DistributionName is the clone's; other keys
  # under Lxss (an installer's cache) have no DistributionName
  foreach ($k in @(Get-ChildItem -Path $Lxss -ErrorAction SilentlyContinue)) {
    $p = Get-ItemProperty -Path $k.PSPath -ErrorAction SilentlyContinue
    if ($p -and (([string](Get-Prop $p 'DistributionName')) -eq $name)) { return $p }
  }
  return $null
}
function Get-Uid($p) {
  $u = Get-Prop $p 'DefaultUid'
  if ($null -eq $u) { return -1 }
  return [int]$u
}
function Get-BasePath($p) {
  # WSL writes some registrations as \\?\C:\...; the facts say C:\...
  return (([string](Get-Prop $p 'BasePath')) -replace '^\\\\\?\\', '')
}
function Test-Sparse([string]$vhdx) {
  if (-not (Test-Path -LiteralPath $vhdx)) { return $false }
  $a = (Get-Item -LiteralPath $vhdx -Force).Attributes
  return [bool](($a -band [IO.FileAttributes]::SparseFile) -ne 0)
}
function Invoke-Wsl([string[]]$a) {
  # wsl.exe's text (UTF-8 through WSL_UTF8, NULs dropped) and exit code; its stderr is a
  # terminating error in Windows PowerShell 5.1 under Stop, so this runs with Continue
  $env:WSL_UTF8 = '1'
  $ErrorActionPreference = 'Continue'
  $out = @(& $Wsl @a 2>&1 | ForEach-Object { ([string]$_ -replace "`0", '').Trim() } | Where-Object { $_ })
  return @{ Code = $LASTEXITCODE; Out = $out }
}
function Get-Running {
  # an error from wsl.exe counts as "something runs": the safe side of --terminate
  $r = Invoke-Wsl @('--list', '--running', '--quiet')
  if ($r.Code -ne 0 -and @($r.Out).Count -eq 0) { return @('(wsl.exe answered with an error)') }
  return @($r.Out)
}

function Get-DramUnit {
  $f = Get-Facts
  $p = Get-Distro $f.distro
  if ($null -eq $p) { return @{ Result = "$($f.distro) absent (wsl.ps1 builds it)" } }
  $base = Get-BasePath $p
  $s = ('{0} registered at {1}, DefaultUid {2}, sparse {3}' -f $f.distro, $base, (Get-Uid $p), (Test-Sparse (Join-Path $base 'ext4.vhdx')))
  $running = @(Get-Running)
  if ($running.Count -gt 0) { $s = $s + (', running: ' + ($running -join ' ')) }
  @{ Result = $s }
}

function Test-DramUnit {
  $f = Get-Facts
  if (-not $f.distro) { return $false }
  $p = Get-Distro $f.distro
  if ($null -eq $p) { return $false }
  $base = Get-BasePath $p
  if ($base -ne (Join-Path $f.location $f.distro)) { return $false }
  return [bool]((Get-Uid $p) -eq 1000)
}

function Set-DramUnit {
  $f = Get-Facts
  if (-not $f.distro) { throw "$Facts is not staged (the render's wsl\facts.txt; the wsl role)" }
  $p = Get-Distro $f.distro
  if ($null -eq $p) {
    throw ('the clone {0} is not registered: in Terminal (Admin), powershell -ExecutionPolicy Bypass -File C:\ProgramData\dram\wsl.ps1 -Machine {1} (it asks for the password; docs/platforms/wsl/README.md)' -f $f.distro, $f.pc)
  }
  $base = Get-BasePath $p
  if ($base -ne (Join-Path $f.location $f.distro)) {
    throw ('{0} is registered at {1}, not {2}: wsl --manage {0} --move {2} with the distro stopped, or set windows.wsl.location' -f $f.distro, $base, (Join-Path $f.location $f.distro))
  }
  $running = @(Get-Running)
  if ($running.Count -gt 0) {
    throw ('pending: a distribution is running ({0}); close its terminals and VSCodium, wsl --terminate {1}, then dram apply again' -f ($running -join ' '), $f.distro)
  }
  Invoke-Wsl @('--terminate', $f.distro) | Out-Null
  if ((Get-Uid $p) -ne 1000) {
    $r = Invoke-Wsl @('--manage', $f.distro, '--set-default-user', $f.user)
    if ($r.Code -ne 0) { throw ('wsl --manage {0} --set-default-user {1} failed ({2}): {3}' -f $f.distro, $f.user, $r.Code, ($r.Out -join ' ')) }
    Invoke-Wsl @('--terminate', $f.distro) | Out-Null
  }
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
