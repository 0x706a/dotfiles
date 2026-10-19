# privacy-user (windows/roles/base.nix): no advertising ID, tailored experiences, web search,
# suggestions or silently installed apps; no online speech recognition, inking and typing data,
# typing insights, feedback prompts or app-launch tracking; none of Settings' own nags: the
# suggested content, the account notifications, the "finish setting up your device" page, the
# Suggested and Windows Backup reminder toasts and the phone suggestions; websites don't get
# the language list (Microsoft's "Let websites show locally relevant content" switch); and no
# proxy auto-detection (WPAD) for this user's connections, the half that is not a documented
# policy: the flag byte of the Internet Settings connection blob (byte 8, bit 0x08) is cleared
# and its change counter (bytes 4 to 7) stepped, the way Internet Options writes it; a missing
# or short blob is written whole as the direct-connection one (version 70, flags 0x01). The
# machine's half is DisableWpad in base.nix; Edge's is ProxyMode direct. LibreWolf follows this
# setting as the system proxy. Every value is a DWORD the Settings switch itself writes; the
# machine policies beside them (no advertising ID, no online speech, no feedback prompts for
# any account) are base.nix's.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set; the three bodies are what its document ran inline before. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

$ConnKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings\Connections'
$ConnName = 'DefaultConnectionSettings'

# key -> { value name = DWORD }
$Values = @{
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' = @{ Enabled = 0 }
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' = @{ TailoredExperiencesWithDiagnosticDataEnabled = 0 }
  'HKCU:\Software\Policies\Microsoft\Windows\Explorer' = @{ DisableSearchBoxSuggestions = 1 }
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' = @{ BingSearchEnabled = 0; SearchboxTaskbarMode = 0 }
  # 310093 the welcome experience after updates, 338387 the lock screen's tips, 338388 Start's
  # suggestions, 338389 tips as Windows is used, 338393 and 353694/353696/353698 Settings'
  # suggested content
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' = @{ SilentInstalledAppsEnabled = 0; SystemPaneSuggestionsEnabled = 0; SoftLandingEnabled = 0; RotatingLockScreenEnabled = 0; RotatingLockScreenOverlayEnabled = 0; 'SubscribedContent-310093Enabled' = 0; 'SubscribedContent-338387Enabled' = 0; 'SubscribedContent-338388Enabled' = 0; 'SubscribedContent-338389Enabled' = 0; 'SubscribedContent-338393Enabled' = 0; 'SubscribedContent-353694Enabled' = 0; 'SubscribedContent-353696Enabled' = 0; 'SubscribedContent-353698Enabled' = 0 }
  'HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy' = @{ HasAccepted = 0 }
  'HKCU:\Software\Microsoft\InputPersonalization' = @{ RestrictImplicitInkCollection = 1; RestrictImplicitTextCollection = 1 }
  'HKCU:\Software\Microsoft\InputPersonalization\TrainedDataStore' = @{ HarvestContacts = 0 }
  'HKCU:\Software\Microsoft\Personalization\Settings' = @{ AcceptedPrivacyPolicy = 0 }
  'HKCU:\Software\Microsoft\Input\TIPC' = @{ Enabled = 0 }
  'HKCU:\Software\Microsoft\Input\Settings' = @{ InsightsEnabled = 0 }
  'HKCU:\Software\Microsoft\Siuf\Rules' = @{ NumberOfSIUFInPeriod = 0 }
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' = @{ Start_TrackProgs = 0 }
  # "Suggest ways to get the most out of Windows and finish setting up this device" (absent = on)
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement' = @{ ScoobeSystemSettingEnabled = 0 }
  # "Show me notifications in the Settings app"
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\SystemSettings\AccountNotifications' = @{ EnableAccountNotifications = 0 }
  # the "Suggested" toasts (offers of Microsoft's services) and Windows Backup's reminders
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested' = @{ Enabled = 0 }
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.BackupReminder' = @{ Enabled = 0 }
  # "Show me suggestions for using my mobile device with Windows"
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\Mobility' = @{ OptedIn = 0 }
  # "Let websites show me locally relevant content by accessing my language list"
  'HKCU:\Control Panel\International\User Profile' = @{ HttpAcceptLanguageOptOut = 1 }
}

function Get-Blob {
  # the connection blob as bytes, or an empty array when it is missing or not a REG_BINARY
  try { $v = (Get-ItemProperty -Path $ConnKey -Name $ConnName -ErrorAction Stop).$ConnName } catch { return @() }
  if ($v -is [byte[]]) { return @($v) }
  return @()
}
function Test-AutoDetectOff {
  $b = @(Get-Blob)
  if ($b.Count -lt 9) { return $false }   # missing or short: Windows' default, auto-detect on
  return (($b[8] -band 0x08) -eq 0)
}
function Set-AutoDetectOff {
  $b = @(Get-Blob)
  if ($b.Count -lt 12) {
    # version 70, counter 1, flags 0x01 (direct), three empty strings, 32 bytes of padding
    $b = @([byte[]](70, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0) + [byte[]](@(0) * 44))
  } else {
    $b = [byte[]]$b
    $b[8] = [byte]($b[8] -band (-bnot 0x08) -band 0xFF)
    $n = [BitConverter]::ToUInt32($b, 4)
    if ($n -ge [uint32]::MaxValue) { $n = [uint32]0 }
    $c = [BitConverter]::GetBytes([uint32]($n + 1))
    for ($i = 0; $i -lt 4; $i++) { $b[4 + $i] = $c[$i] }
  }
  if (-not (Test-Path $ConnKey)) { New-Item -Path $ConnKey -Force | Out-Null }
  Set-ItemProperty -Path $ConnKey -Name $ConnName -Value ([byte[]]$b) -Type Binary
}

function Get-DramUnit {
  @{ Result = ('privacy; proxy auto-detect off: {0}' -f (Test-AutoDetectOff)) }
}

function Test-DramUnit {
  if (-not (Test-AutoDetectOff)) { return $false }
  $v = $Values
  foreach ($k in $v.Keys) { foreach ($n in $v[$k].Keys) { try { if ((Get-ItemPropertyValue -Path $k -Name $n -ErrorAction Stop) -ne $v[$k][$n]) { return $false } } catch { return $false } } }
  return $true
}

function Set-DramUnit {
  $v = $Values
  foreach ($k in $v.Keys) {
    if (-not (Test-Path $k)) { New-Item -Path $k -Force | Out-Null }
    foreach ($n in $v[$k].Keys) { New-ItemProperty -Path $k -Name $n -Value $v[$k][$n] -PropertyType DWord -Force | Out-Null }
  }
  if (-not (Test-AutoDetectOff)) { Set-AutoDetectOff }
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
