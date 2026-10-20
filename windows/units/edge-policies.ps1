# edge-policies (windows/roles/base.nix): Edge is not preloaded or left running, asks nothing
# at first run, shows no rewards, shopping, sidebar, widgets or suggestions, and its new tab page
# no Microsoft content, default top sites or Bing chat; it offers no tab-organization service,
# Acrobat or wallet-checkout upsell or Drop, has no AI history search and downloads no local AI
# model, runs no experiments from Microsoft's configuration service, shares no browsing data
# (with Windows Search either) and blocks the Copilot extension; SmartScreen stays on for sites
# and downloads, with potentially unwanted apps blocked and no way past a warning; Edge never
# asks the network for a proxy (ProxyMode direct: the other half of WPAD off); Edge Update makes
# no desktop shortcut. Not set, since Microsoft documents them as doing nothing for a local
# profile on Windows: NTPContentSuggestionsEnabled (iOS only), CopilotPageContext,
# Microsoft365CopilotChatIconEnabled and ComposeInlineEnabled (Entra ID profiles only) and
# M365LinksAutoOpenCopilotEnabled (an Entra tenant's Outlook links).
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set; the three bodies are what its document ran inline before. Windows PowerShell 5.1 and 7.
# -Mode Clear is its inverse: dram forget runs it as pj, elevated, and dram rollback -Apply
# for a unit the release before does not have.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set', 'Clear')][string]$Mode)

$Policies = @{
  'HKLM:\SOFTWARE\Policies\Microsoft\Edge' = @{ StartupBoostEnabled = 0; BackgroundModeEnabled = 0; HideFirstRunExperience = 1; ShowRecommendationsEnabled = 0; PersonalizationReportingEnabled = 0; UserFeedbackAllowed = 0; DiagnosticData = 0; EdgeShoppingAssistantEnabled = 0; ShowMicrosoftRewards = 0; MicrosoftEdgeInsiderPromotionEnabled = 0; DefaultBrowserSettingsCampaignEnabled = 0; WalletDonationEnabled = 0; EdgeCollectionsEnabled = 0; WebWidgetAllowed = 0; AlternateErrorPagesEnabled = 0; HubsSidebarEnabled = 0; ConfigureDoNotTrack = 1; SmartScreenEnabled = 1; SmartScreenPuaEnabled = 1; PreventSmartScreenPromptOverride = 1; PreventSmartScreenPromptOverrideForFiles = 1; ProxyMode = 'direct'
    # the new tab page without Microsoft's content, the default top sites or Bing chat; no tips
    # for Microsoft's services, tab-organization service, Acrobat or wallet-checkout offer, or Drop
    NewTabPageContentEnabled = 0; NewTabPageHideDefaultTopSites = 1; NewTabPageBingChatEnabled = 0; SpotlightExperiencesAndRecommendationsEnabled = 0; TabServicesEnabled = 0; ShowAcrobatSubscriptionButton = 0; EdgeWalletCheckoutEnabled = 0; EdgeEDropEnabled = 0
    # no AI-enhanced history search and no local AI model (1: not downloaded, and deleted if it
    # was); Windows Search gets no Edge browsing data; no experiments or configurations from
    # Microsoft's service (0, RestrictedMode, which Microsoft advises against because the
    # configurations carry site fixes: Edge is a system part here, LibreWolf is the browser)
    EdgeHistoryAISearchEnabled = 0; GenAILocalFoundationalModelSettings = 1; LocalBrowserDataShareEnabled = 0; ExperimentationAndConfigurationServiceControl = 0 }
  'HKLM:\SOFTWARE\Policies\Microsoft\Edge\ExtensionInstallBlocklist' = @{ '1' = 'ofefcgjbeghpigppfmkologfjadafddi' }
  'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate' = @{ CreateDesktopShortcutDefault = 0 }
}

function Get-DramUnit {
  @{ Result = "edge" }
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
    foreach ($n in $v[$k].Keys) { $x = $v[$k][$n]; New-ItemProperty -Path $k -Name $n -Value $x -PropertyType $(if ($x -is [string]) { 'String' } else { 'DWord' }) -Force | Out-Null }
  }
}

function Clear-DramUnit {
  # every value Set wrote goes: Edge's policies back to not configured (Edge stops saying it is
  # managed once none is left)
  foreach ($k in $Policies.Keys) { foreach ($n in $Policies[$k].Keys) { Remove-ItemProperty -Path $k -Name $n -ErrorAction SilentlyContinue } }
  Write-Output 'Edge''s policies back to not configured'
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
  'Clear' { Clear-DramUnit }
}
