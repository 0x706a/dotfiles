# account-password-required (windows/roles/base.nix): pj's account requires a password
# (decisions/log.md#d152), and the local account policy (decisions/log.md#d164) is Arch's: passwords of 14 characters or
# more (for the next password change; the one set stays), and five wrong tries lock the account
# for 10 minutes, counted over a 10-minute window, as faillock does on Arch. The flag an OEM
# image leaves on the first account would let a blank password through at sign-in and over the
# network. A key login over ssh is not a password try, so the lockout never touches the Mac's
# access. net accounts prints its lines in English here (keyboard-us-ru keeps Windows in English).
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

# the net accounts line (its start) -> the value wanted
$Policy = [ordered]@{
  'Minimum password length'             = '14'
  'Lockout threshold'                   = '5'
  'Lockout duration (minutes)'          = '10'
  'Lockout observation window (minutes)' = '10'
}

function Get-Accounts {
  # net accounts -> @{ line head = value }
  $h = @{}
  foreach ($l in @(& net.exe accounts 2>$null | ForEach-Object { [string]$_ })) {
    if ($l -match '^(.+?):\s+(\S.*)$') { $h[$Matches[1].Trim()] = $Matches[2].Trim() }
  }
  return $h
}

function Get-DramUnit {
  $a = Get-Accounts
  @{ Result = ('pj password required: {0}; min length {1}, lockout {2} tries / {3} min' -f (Get-LocalUser -Name pj).PasswordRequired, $a['Minimum password length'], $a['Lockout threshold'], $a['Lockout duration (minutes)']) }
}

function Test-DramUnit {
  if (-not [bool](Get-LocalUser -Name pj).PasswordRequired) { return $false }
  $a = Get-Accounts
  if ($a.Count -eq 0) { return $false }
  foreach ($k in $Policy.Keys) { if ($a[$k] -ne $Policy[$k]) { return $false } }
  return $true
}

function Set-DramUnit {
  net.exe user pj /passwordreq:yes | Out-Null
  net.exe accounts /minpwlen:14 /lockoutthreshold:5 /lockoutduration:10 /lockoutwindow:10 | Out-Null
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
