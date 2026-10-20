# wsl-features (windows/roles/wsl.nix): Virtual Machine Platform on and the WSL 1 component
# (Microsoft-Windows-Subsystem-Linux) off. WSL 2 needs only the first (decisions/0021); the
# wsl-no-wsl1 policy forbids the second's distributions anyway, and the microsoft-wsl package
# unit installs WSL itself. Enabling the feature asks for a restart: until then its state reads
# EnablePending, which the Get string shows and Test counts as not yet.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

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
  @{ Result = ('VirtualMachinePlatform {0}, Microsoft-Windows-Subsystem-Linux {1}' -f (Get-FeatureState 'VirtualMachinePlatform'), (Get-FeatureState 'Microsoft-Windows-Subsystem-Linux')) }
}

function Test-DramUnit {
  $vmp = Get-FeatureState 'VirtualMachinePlatform'
  $wsl1 = Get-FeatureState 'Microsoft-Windows-Subsystem-Linux'
  return [bool](($vmp -eq 'Enabled') -and ($wsl1 -ne 'Enabled'))
}

function Set-DramUnit {
  if ((Get-FeatureState 'VirtualMachinePlatform') -ne 'Enabled') {
    Invoke-Dism @('/Enable-Feature', '/FeatureName:VirtualMachinePlatform', '/All')
  }
  if ((Get-FeatureState 'Microsoft-Windows-Subsystem-Linux') -eq 'Enabled') {
    Invoke-Dism @('/Disable-Feature', '/FeatureName:Microsoft-Windows-Subsystem-Linux')
  }
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
