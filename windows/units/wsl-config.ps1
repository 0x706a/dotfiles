# wsl-config (windows/roles/wsl.nix): %UserProfile%\.wslconfig is the render's wsl\wslconfig
# (install/windows/wslconfig's [wsl2] body filled from this PC's row: mirrored networking, the
# firewall, memory, swap, the disk cap, no nested virtualisation or WSLg; decisions/0021). The
# two are compared with comment and blank lines dropped: a changed comment is no reason to
# restart WSL. WSL reads the file when its VM next starts, and the VM stops by itself once no
# distribution has run for a minute, so Set never shuts WSL down: a failed or slow `wsl --list`
# must never read as "nothing runs" and stop a clone under a VSCodium session or a kind cluster.
# Get says when a running distribution keeps the old settings until it stops.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

$Want = 'C:\ProgramData\dram\wsl\wslconfig'
$Cfg = Join-Path $env:USERPROFILE '.wslconfig'
$Wsl = Join-Path $env:windir 'System32\wsl.exe'

function Get-Settings([string]$path) {
  # the lines that matter: trimmed, no comments, no blank lines, no CR
  if (-not (Test-Path -LiteralPath $path)) { return $null }
  $t = [IO.File]::ReadAllText($path) -replace "`r", ''
  return (@($t -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -notmatch '^#' }) -join "`n")
}
function Get-Running {
  # the distributions running now, for Get's message only; wsl.exe writes UTF-16 to a pipe unless
  # WSL_UTF8 is set, and an error from it counts as "something runs"
  $env:WSL_UTF8 = '1'
  $ErrorActionPreference = 'Continue'
  if (-not (Test-Path -LiteralPath $Wsl)) { return @() }
  $out = @(& $Wsl --list --running --quiet 2>&1 | ForEach-Object { ([string]$_ -replace "`0", '').Trim() } | Where-Object { $_ })
  if ($LASTEXITCODE -ne 0 -and $out.Count -eq 0) { return @('(wsl.exe answered with an error)') }
  return $out
}

function Get-DramUnit {
  $want = Get-Settings $Want
  $have = Get-Settings $Cfg
  $state = 'absent'
  if ($null -ne $have) { if ($have -ceq $want) { $state = 'current' } else { $state = 'differs' } }
  if (@(Get-Running).Count -gt 0) { $state = "$state, restart pending (a distribution runs)" }
  @{ Result = $state }
}

function Test-DramUnit {
  $want = Get-Settings $Want
  $have = Get-Settings $Cfg
  return [bool](($null -ne $want) -and ($null -ne $have) -and ($have -ceq $want))
}

function Set-DramUnit {
  if (-not (Test-Path -LiteralPath $Want)) { throw "$Want is not staged (the render's wsl\wslconfig; the wsl role)" }
  $text = [IO.File]::ReadAllText($Want) -replace "`r", ''
  if ((Test-Path -LiteralPath $Cfg) -and -not (Test-Path -LiteralPath "$Cfg.before-dram")) { Copy-Item -LiteralPath $Cfg -Destination "$Cfg.before-dram" }
  [IO.File]::WriteAllText($Cfg, $text, (New-Object System.Text.UTF8Encoding($false)))
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
