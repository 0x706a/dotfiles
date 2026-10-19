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

function Get-FeatureState {
  $f = Get-WindowsOptionalFeature -Online -FeatureName $feature -ErrorAction SilentlyContinue
  if ($null -eq $f) { return 'Absent' }
  return [string]$f.State
}

function Get-DramUnit {
  $s = Get-FeatureState
  if ($s -eq 'EnablePending') { $s = 'EnablePending (restart pending)' }
  @{ Result = $s }
}

function Test-DramUnit {
  $s = Get-FeatureState
  return [bool]($s -eq 'Enabled' -or $s -eq 'EnablePending')
}

function Set-DramUnit {
  Enable-WindowsOptionalFeature -Online -FeatureName $feature -All -NoRestart | Out-Null
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
