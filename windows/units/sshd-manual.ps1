# sshd-manual (windows/hosts/thermos.nix): the laptop's sshd as decided for it
# (decisions/log.md#d60, #d189): it starts by hand, so after a restart it stays off until
# `Start-Service sshd` in Terminal (Admin) before a push from the Mac, and its firewall rule
# answers Private networks and the local subnet only; keys only is the base role's unit
# sshd-keys-only. The first sign-in (firstlogon.ps1) set sshd to start at every boot, so the
# Mac's first push needs nobody at the laptop; this turns it back to Manual. Set never stops
# a running sshd: the push that runs this rides on it.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

# the rule the OpenSSH Server capability brings (firstlogon.ps1 makes it by this name if not)
$Rule = 'OpenSSH-Server-In-TCP'

function Get-Remote($r) {
  # the rule's remote addresses, as strings ("LocalSubnet", "Any", ...)
  @(@($r | Get-NetFirewallAddressFilter -ErrorAction SilentlyContinue) | ForEach-Object { @($_.RemoteAddress) } | Where-Object { $_ } | ForEach-Object { [string]$_ })
}

function Get-DramUnit {
  $s = Get-Service -Name sshd -ErrorAction SilentlyContinue
  if (-not $s) { return @{ Result = 'no sshd service' } }
  $r = Get-NetFirewallRule -Name $Rule -ErrorAction SilentlyContinue
  $scope = 'no rule'
  if ($r) { $scope = ('{0}, from {1}' -f $r.Profile, ((Get-Remote $r) -join ',')) }
  @{ Result = ('sshd starts {0}, {1}; its rule {2}' -f $s.StartType, $s.Status, $scope) }
}

function Test-DramUnit {
  $s = Get-Service -Name sshd -ErrorAction SilentlyContinue
  if (-not $s) { return $true }   # no server: nothing to start by hand
  if ([string]$s.StartType -ne 'Manual') { return $false }
  $r = Get-NetFirewallRule -Name $Rule -ErrorAction SilentlyContinue
  if (-not $r) { return $true }   # no rule: nothing reaches sshd at all
  if ([string]$r.Profile -ne 'Private') { return $false }
  $a = @(Get-Remote $r)
  return [bool](($a.Count -eq 1) -and ($a[0] -eq 'LocalSubnet'))
}

function Set-DramUnit {
  if (-not (Get-Service -Name sshd -ErrorAction SilentlyContinue)) { return }
  Set-Service -Name sshd -StartupType Manual
  if (Get-NetFirewallRule -Name $Rule -ErrorAction SilentlyContinue) {
    Set-NetFirewallRule -Name $Rule -Profile Private -RemoteAddress LocalSubnet
  }
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
