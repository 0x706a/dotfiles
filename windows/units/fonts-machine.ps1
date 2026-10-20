# fonts-machine (windows/roles/desktop.nix): the house fonts for every account (Windows Fonts
# folder + HKLM), pinned by install/windows/fonts.pin; one removed from the pin is removed
# here.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set; the three bodies are what it ran inline before it moved to its own file. Windows
# PowerShell 5.1 and 7.
# -Mode Clear is its inverse: dram forget runs it as pj, elevated, and dram rollback -Apply
# for a unit the release before does not have.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set', 'Clear')][string]$Mode)

# the HKLM Fonts values whose data is the file <name>, through .NET: a value's name can hold [ and
# ] (EBGaramond[wght] (TrueType)), which Remove-ItemProperty -Name reads as a wildcard
function Remove-FontValue([string]$name) {
  $rk = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts', $true)
  if ($null -eq $rk) { return }
  foreach ($v in @($rk.GetValueNames())) { if ([string]$rk.GetValue($v) -eq $name) { $rk.DeleteValue($v, $false) } }
  $rk.Close()
}

function Get-DramUnit {
  @{ Result = "fonts" }
}

function Test-DramUnit {
  $src = 'C:\ProgramData\dram\fonts'
  $dst = Join-Path $env:windir 'Fonts'
  $reg = Get-Item -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'
  $have = @(Get-ChildItem -LiteralPath $src -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -match '^\.(otf|ttf)$' })
  if ($have.Count -eq 0) { return $false }
  foreach ($f in $have) {
    $t = Join-Path $dst $f.Name
    if (-not (Test-Path -LiteralPath $t)) { return $false }
    if ((Get-FileHash -LiteralPath $t).Hash -ne (Get-FileHash -LiteralPath $f.FullName).Hash) { return $false }
    $kind = if ($f.Extension -eq '.otf') { 'OpenType' } else { 'TrueType' }
    if ([string]$reg.GetValue("$($f.BaseName) ($kind)") -ne $f.Name) { return $false }
  }
  $list = 'C:\ProgramData\dram\fonts.installed'
  if (Test-Path -LiteralPath $list) {
    $names = @($have | ForEach-Object { $_.Name })
    foreach ($n in @(Get-Content -LiteralPath $list)) {
      if ($n -and ($names -notcontains $n) -and (Test-Path -LiteralPath (Join-Path $dst $n))) { return $false }
    }
  }
  return $true
}

function Set-DramUnit {
  $src = 'C:\ProgramData\dram\fonts'
  $dst = Join-Path $env:windir 'Fonts'
  $key = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'
  $list = 'C:\ProgramData\dram\fonts.installed'
  $have = @(Get-ChildItem -LiteralPath $src -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -match '^\.(otf|ttf)$' })
  if ($have.Count -eq 0) { throw "no fonts in $src (install/windows/apply-windows.sh stages them from fonts.pin)" }
  $busy = @()
  foreach ($f in $have) {
    $t = Join-Path $dst $f.Name
    if (-not ((Test-Path -LiteralPath $t) -and ((Get-FileHash -LiteralPath $t).Hash -eq (Get-FileHash -LiteralPath $f.FullName).Hash))) {
      try { Copy-Item -LiteralPath $f.FullName -Destination $t -Force -ErrorAction Stop } catch { $busy += $f.Name; continue }
    }
    $kind = if ($f.Extension -eq '.otf') { 'OpenType' } else { 'TrueType' }
    New-ItemProperty -Path $key -Name "$($f.BaseName) ($kind)" -Value $f.Name -PropertyType String -Force | Out-Null
  }
  # a font that left fonts.pin: its registry value and file go (a loaded file at the next run after a sign-out)
  $names = @($have | ForEach-Object { $_.Name })
  $keep = @()
  if (Test-Path -LiteralPath $list) {
    foreach ($n in @(Get-Content -LiteralPath $list)) {
      if (-not $n -or ($names -contains $n)) { continue }
      Remove-FontValue $n
      $t = Join-Path $dst $n
      if (Test-Path -LiteralPath $t) { Remove-Item -LiteralPath $t -Force -ErrorAction SilentlyContinue }
      if (Test-Path -LiteralPath $t) { $keep += $n }
    }
  }
  Set-Content -LiteralPath $list -Value (@($names) + @($keep)) -Encoding ASCII
  if ($busy.Count -gt 0) { throw "$($busy -join ', '): an older copy is loaded - sign out of Windows, then converge again" }
}

function Clear-DramUnit {
  # every font fonts.installed names (what Set put in, and any it could not take out yet): its
  # registry value and its file; a file an app holds open is deleted at the next restart instead
  $dst = Join-Path $env:windir 'Fonts'
  $list = 'C:\ProgramData\dram\fonts.installed'
  if (-not (Test-Path -LiteralPath $list)) { Write-Output "no $list`: no font of dram's is known here"; return }
  $names = @(Get-Content -LiteralPath $list | Where-Object { $_ })
  $later = @()
  foreach ($n in $names) {
    Remove-FontValue $n
    $t = Join-Path $dst $n
    if (-not (Test-Path -LiteralPath $t)) { continue }
    try { Remove-Item -LiteralPath $t -Force -ErrorAction Stop }
    catch {
      if (-not ('DramFonts.Native' -as [type])) {
        Add-Type -Namespace DramFonts -Name Native -MemberDefinition '[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] public static extern bool MoveFileEx(string existing, string replacement, int flags);'
      }
      # 4: MOVEFILE_DELAY_UNTIL_REBOOT, before anything can load it again
      if ([DramFonts.Native]::MoveFileEx($t, $null, 4)) { $later += $n } else { throw "fonts-machine: $t is in use and could not be queued for deletion at the restart" }
    }
  }
  Remove-Item -LiteralPath $list -Force -ErrorAction SilentlyContinue
  $note = ''
  if ($later.Count -gt 0) { $note = '; held open by an app, deleted at the next restart: ' + ($later -join ', ') }
  Write-Output ('{0} font(s) of dram''s gone from the Fonts folder and the registry{1}' -f $names.Count, $note)
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
  'Clear' { Clear-DramUnit }
}
