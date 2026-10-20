# windows-sandbox (windows/roles/dev.nix): Windows Sandbox on, the optional feature
# Containers-DisposableClientVM: a throwaway desktop to try an installer in before it gets a
# packages/register.tsv row. It needs virtualization, which VirtualMachinePlatform (WSL's) has
# already, and it runs beside Memory Integrity. A restart finishes the enable: until then the
# feature reads EnablePending, which Get reports as "restart pending" and Test accepts, so the
# converge does not queue the same enable again at every run.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7, elevated.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

$feature = 'Containers-DisposableClientVM'
$Dism = Join-Path $env:windir 'System32\dism.exe'

# dism.exe, never the DISM cmdlets: in winget configure's PowerShell 7 host those throw "Class
# not registered" (0x80040154). /English keeps the parse independent of the display language.
function Get-FeatureState([string]$name) {
  $out = @(& $Dism /English /Online /Get-FeatureInfo "/FeatureName:$name" 2>$null)
  if ($LASTEXITCODE -ne 0) { return 'Absent' }
  foreach ($l in $out) { if ([string]$l -match '^\s*State\s*:\s*(.+?)\s*$') { return ($Matches[1] -replace '\s', '') } }
  return 'Unknown'
}

# 0 is done, 3010 is done with a restart pending; anything else fails the unit
function Invoke-Dism([string[]]$dismArgs) {
  $null = & $Dism /English /Online @dismArgs /NoRestart 2>&1
  $rc = $LASTEXITCODE
  if ($rc -ne 0 -and $rc -ne 3010) { throw ('dism.exe {0} exited {1}' -f ($dismArgs -join ' '), $rc) }
}

function Get-DramUnit {
  $s = Get-FeatureState $feature
  if ($s -eq 'EnablePending') { $s = 'EnablePending (restart pending)' }
  @{ Result = $s }
}

function Test-DramUnit {
  $s = Get-FeatureState $feature
  return [bool]($s -eq 'Enabled' -or $s -eq 'EnablePending')
}

function Set-DramUnit {
  Invoke-Dism @('/Enable-Feature', "/FeatureName:$feature", '/All')
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
