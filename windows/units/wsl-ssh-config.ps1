# wsl-ssh-config (windows/roles/wsl.nix): the Host <clone> stanza in %UserProfile%\.ssh\config,
# from the render's wsl\ssh-config.txt: 127.0.0.1:2222 through a ProxyCommand that runs wsl.exe,
# so VSCodium's Open Remote - SSH starts the clone and keeps it up while connected
# (docs/platforms/wsl/README.md). The stanza sits between "# >>> dram wsl <clone>" and
# "# <<< dram wsl <clone>" marker lines and is replaced whole; the rest of the file is pj's.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

$Block = 'C:\ProgramData\dram\wsl\ssh-config.txt'
$Cfg = Join-Path $env:USERPROFILE '.ssh\config'

function Get-Block {
  # the stanza with its markers, LF, no trailing newline
  if (-not (Test-Path -LiteralPath $Block)) { return $null }
  return (([IO.File]::ReadAllText($Block) -replace "`r", '').TrimEnd("`n"))
}
function Get-Config {
  if (-not (Test-Path -LiteralPath $Cfg)) { return '' }
  return ([IO.File]::ReadAllText($Cfg) -replace "`r", '')
}
function Remove-Block([string]$text, [string]$block) {
  # an older stanza between the same markers, wherever it is, with its line ends
  $ls = @($block -split "`n")
  $re = '(?ms)^' + [regex]::Escape($ls[0]) + '\n.*?^' + [regex]::Escape($ls[$ls.Count - 1]) + '\n?'
  return [regex]::Replace($text, $re, '')
}

function Get-DramUnit {
  $block = Get-Block
  if ($null -eq $block) { return @{ Result = 'no stanza staged' } }
  $name = (@($block -split "`n")[0] -replace '^# >>> dram wsl ', '')
  if (-not (Test-Path -LiteralPath $Cfg)) { return @{ Result = "$Cfg absent" } }
  if ((Get-Config).Contains($block)) { return @{ Result = "Host $name present" } }
  @{ Result = "Host $name missing or differs" }
}

function Test-DramUnit {
  $block = Get-Block
  if ($null -eq $block) { return $false }
  return [bool]((Get-Config).Contains($block))
}

function Set-DramUnit {
  $block = Get-Block
  if ($null -eq $block) { throw "$Block is not staged (the render's wsl\ssh-config.txt; the wsl role)" }
  $text = (Remove-Block (Get-Config) $block).TrimEnd("`n")
  if ($text) { $text = $text + "`n`n" }
  $text = $text + $block + "`n"
  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Cfg) | Out-Null
  [IO.File]::WriteAllText($Cfg, $text, (New-Object System.Text.UTF8Encoding($false)))
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
