# telemetry-tasks (windows/roles/base.nix): Microsoft's own telemetry, feedback and nag tasks
# Disabled - the Customer Experience Improvement Program's uploads, the feedback prompts,
# Windows Error Reporting's queue (wer-off stops the reports themselves), the disk and TPM
# usage reports, the Microsoft-account recovery toast, the performance feedback toasts, usage
# and sustainability telemetry, the tasks of apps that are gone (Maps' toasts, Family Safety,
# the Store's installs from the web, Windows Media sharing), the cloud experience host's object
# task and the education print provisioning - and the Spotlight task each account gets under
# \SoftLanding\<SID>\, outside \Microsoft\, so autostart.ps1 never sees it. Never listed:
# Defender's, Windows Update's, the Store's and WSL's tasks, the Compatibility Appraiser (the
# next feature update needs it) or the Xbox cloud saves. A task this build of Windows lacks is
# skipped, so Test holds on every build; a feature update that turns one back on is undone at
# the next converge. Not listed either: UsageAndQualityInsights' maintenance task, which Windows
# protects (Disable-ScheduledTask answers Access is denied, even elevated). Disabling deletes nothing: Enable-ScheduledTask brings a task back.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7, elevated.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

$Tasks = @(
  '\Microsoft\Windows\Customer Experience Improvement Program\Consolidator',
  '\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip',
  '\Microsoft\Windows\Feedback\Siuf\DmClient',
  '\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload',
  '\Microsoft\Windows\Windows Error Reporting\QueueReporting',
  '\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector',
  '\Microsoft\Windows\Autochk\Proxy',
  '\Microsoft\Windows\PI\Sqm-Tasks',
  '\Microsoft\Windows\AccountHealth\RecoverabilityToastTask',
  '\Microsoft\Windows\PerformanceTrace\ShowFeedbackToast',
  '\Microsoft\Windows\PerformanceTrace\WhesvcToast',
  '\Microsoft\Windows\Sustainability\SustainabilityTelemetry',
  '\Microsoft\Windows\Maps\MapsToastTask',
  '\Microsoft\Windows\Shell\FamilySafetyMonitor',
  '\Microsoft\Windows\Shell\FamilySafetyRefreshTask',
  '\Microsoft\Windows\PushToInstall\LoginCheck',
  '\Microsoft\Windows\PushToInstall\Registration',
  '\Microsoft\Windows\CloudExperienceHost\CreateObjectTask',
  '\Microsoft\Windows\Windows Media Sharing\UpdateLibrary',
  '\Microsoft\Windows\Printing\EduPrintProv'
)

function Get-Listed {
  # the listed tasks this PC has and every task under \SoftLanding\, from one pass over the
  # schedule (a task this build lacks is not there to find); an empty schedule means the
  # listing failed, not that the tasks are off
  $all = @(Get-ScheduledTask -ErrorAction SilentlyContinue)
  if ($all.Count -eq 0) { throw 'Get-ScheduledTask listed no task at all' }
  @($all | Where-Object { ($Tasks -contains ($_.TaskPath + $_.TaskName)) -or ($_.TaskPath -like '\SoftLanding\*') })
}

function Get-On {
  @(Get-Listed | Where-Object { [string]$_.State -ne 'Disabled' })
}

function Get-DramUnit {
  try {
    $all = @(Get-Listed)
    $on = @($all | Where-Object { [string]$_.State -ne 'Disabled' })
    $s = '{0} of {1} listed tasks here are disabled' -f ($all.Count - $on.Count), $all.Count
    if ($on.Count -gt 0) { $s += '; on: ' + (@($on | ForEach-Object { $_.TaskPath + $_.TaskName }) -join ', ') }
  } catch { $s = $_.Exception.Message }
  @{ Result = $s }
}

function Test-DramUnit {
  try { $on = @(Get-On) } catch { return $false }
  return [bool]($on.Count -eq 0)
}

function Set-DramUnit {
  $failed = @()
  foreach ($t in @(Get-On)) {
    try { Disable-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction Stop | Out-Null }
    catch { $failed += ('{0}{1}: {2}' -f $t.TaskPath, $t.TaskName, $_.Exception.Message) }
  }
  if ($failed.Count -gt 0) { throw ('could not disable ' + ($failed -join '; ')) }
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
