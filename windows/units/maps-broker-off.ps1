# maps-broker-off (windows/roles/base.nix): the Downloaded Maps Manager (MapsBroker) Disabled
# and stopped. It serves offline maps to the Maps app, which debloat.ps1 removes, yet Windows
# ships it Automatic (delayed start); the policies maps-no-download and maps-no-settings-traffic
# stop the downloads themselves. A build without the service passes as it is.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7, elevated.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

$Name = 'MapsBroker'

function Get-Broker {
  # the service as an object, or nothing on a build without it
  @(Get-Service -Name $Name -ErrorAction SilentlyContinue | Where-Object { $_ })
}

function Get-DramUnit {
  $s = @(Get-Broker)
  if ($s.Count -eq 0) { return @{ Result = "$Name is not on this build" } }
  @{ Result = ('{0} {1}/{2}' -f $Name, $s[0].StartType, $s[0].Status) }
}

function Test-DramUnit {
  $s = @(Get-Broker)
  if ($s.Count -eq 0) { return $true }
  return [bool](([string]$s[0].StartType -eq 'Disabled') -and ([string]$s[0].Status -ne 'Running'))
}

function Set-DramUnit {
  foreach ($s in @(Get-Broker)) {
    if ([string]$s.Status -eq 'Running') { Stop-Service -Name $s.Name -Force -ErrorAction SilentlyContinue }
    if ([string]$s.StartType -ne 'Disabled') { Set-Service -Name $s.Name -StartupType Disabled -ErrorAction Stop }
  }
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
