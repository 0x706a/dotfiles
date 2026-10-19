# wsl-features (windows/roles/wsl.nix): Virtual Machine Platform on and the WSL 1 component
# (Microsoft-Windows-Subsystem-Linux) off. WSL 2 needs only the first (decisions/0021); the
# wsl-no-wsl1 policy forbids the second's distributions anyway, and the microsoft-wsl package
# unit installs WSL itself. Enabling the feature asks for a restart: until then its state reads
# EnablePending, which the Get string shows and Test counts as not yet.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

function Get-FeatureState([string]$name) {
  $f = Get-WindowsOptionalFeature -Online -FeatureName $name -ErrorAction SilentlyContinue
  if ($null -eq $f) { return 'unknown' }
  return [string]$f.State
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
    Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -All -NoRestart | Out-Null
  }
  if ((Get-FeatureState 'Microsoft-Windows-Subsystem-Linux') -eq 'Enabled') {
    Disable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -NoRestart | Out-Null
  }
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
