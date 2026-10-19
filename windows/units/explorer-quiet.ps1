# explorer-quiet (windows/roles/desktop.nix): Explorer compact, its pane open to the current
# folder, no Gallery and no Home node, no sync-provider ads, no recent or frequent items in Quick
# access; End task on the taskbar's menu (for a hung game); the Snap bar at the top edge and the
# maximize button's Snap flyout off (the masthead holds the top edge, FancyZones arranges);
# Alt+Tab shows windows only, never a browser's tabs; clipboard history on (Win+V, as cliphist
# on Arch; the cross-device sync is a policy elsewhere); Print opens the Snipping Tool (as Print
# opens satty on Arch); the drag tray off (UNVERIFIED on 26H2: the value is absent on cabin-win
# and community-documented; harmless if ignored). The Advanced values are the ones Settings
# writes; the two CLSID values are what Explorer's pane reads.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set; the three bodies are what its document ran inline before. Windows PowerShell 5.1 and 7.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

function Get-Wanted {
  $ex = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'
  $adv = "$ex\Advanced"
  return @{
    $adv = @{ UseCompactMode = 1; NavPaneExpandToCurrentFolder = 1; ShowSyncProviderNotifications = 0
              EnableSnapBar = 0; EnableSnapAssistFlyout = 0; MultiTaskingAltTabFilter = 3 }
    $ex = @{ ShowRecent = 0; ShowFrequent = 0 }
    "$adv\TaskbarDeveloperSettings" = @{ TaskbarEndTask = 1 }
    'HKCU:\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}' = @{ 'System.IsPinnedToNameSpaceTree' = 0 }   # Gallery
    'HKCU:\Software\Classes\CLSID\{f874310e-b6b7-47dc-bc84-b9e6b38f5903}' = @{ 'System.IsPinnedToNameSpaceTree' = 0 }   # Home
    'HKCU:\Software\Microsoft\Clipboard' = @{ EnableClipboardHistory = 1 }
    'HKCU:\Control Panel\Keyboard' = @{ PrintScreenKeyForSnippingEnabled = 1 }
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\CDP' = @{ DragTrayEnabled = 0 }
  }
}

function Get-DramUnit {
  @{ Result = "explorer" }
}

function Test-DramUnit {
  $v = Get-Wanted
  foreach ($k in $v.Keys) { foreach ($n in $v[$k].Keys) { try { if ((Get-ItemPropertyValue -LiteralPath $k -Name $n -ErrorAction Stop) -ne $v[$k][$n]) { return $false } } catch { return $false } } }
  return $true
}

function Set-DramUnit {
  $v = Get-Wanted
  foreach ($k in $v.Keys) {
    if (-not (Test-Path -LiteralPath $k)) { New-Item -Path $k -Force | Out-Null }
    foreach ($n in $v[$k].Keys) { New-ItemProperty -LiteralPath $k -Name $n -Value $v[$k][$n] -PropertyType DWord -Force | Out-Null }
  }
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
