# windows-ai-off (windows/roles/base.nix): Recall removed (at the next restart) and no
# snapshots, no Click to Do, no AI in Notepad or Paint.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set; the three bodies are what its document ran inline before. Windows PowerShell 5.1 and 7.
# -Mode Clear is its inverse: dram forget runs it as pj, elevated, and dram rollback -Apply
# for a unit the release before does not have.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set', 'Clear')][string]$Mode)

$Policies = @{
  'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' = @{ AllowRecallEnablement = 0; DisableAIDataAnalysis = 1; DisableClickToDo = 1 }
  'HKLM:\SOFTWARE\Policies\WindowsNotepad' = @{ DisableAIFeatures = 1 }
  'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint' = @{ DisableCocreator = 1; DisableGenerativeFill = 1; DisableImageCreator = 1 }
}

function Get-DramUnit {
  @{ Result = "windows-ai" }
}

function Test-DramUnit {
  $v = $Policies
  foreach ($k in $v.Keys) { foreach ($n in $v[$k].Keys) { try { if ((Get-ItemPropertyValue -Path $k -Name $n -ErrorAction Stop) -ne $v[$k][$n]) { return $false } } catch { return $false } } }
  return $true
}

function Set-DramUnit {
  $v = $Policies
  foreach ($k in $v.Keys) {
    if (-not (Test-Path $k)) { New-Item -Path $k -Force | Out-Null }
    foreach ($n in $v[$k].Keys) { New-ItemProperty -Path $k -Name $n -Value $v[$k][$n] -PropertyType DWord -Force | Out-Null }
  }
}

function Clear-DramUnit {
  # every value Set wrote goes: the policies back to not configured (Recall stays removed until
  # it is added again in Windows' optional features)
  foreach ($k in $Policies.Keys) { foreach ($n in $Policies[$k].Keys) { Remove-ItemProperty -Path $k -Name $n -ErrorAction SilentlyContinue } }
  Write-Output 'the Windows AI policies back to not configured'
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
  'Clear' { Clear-DramUnit }
}
