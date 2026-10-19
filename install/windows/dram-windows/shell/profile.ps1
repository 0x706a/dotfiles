# install/windows/dram-windows/shell/profile.ps1 - the shell on Windows, as modules/shell.nix sets
# bash on Arch (docs/design/shell-and-bars/terminal.md#windows, prompt.md#on-windows).
#
# Staged by the base role at C:\ProgramData\dram\shell\profile.ps1, byte for byte, and
# dot-sourced by the six-line stub look.ps1 writes to Documents\PowerShell\profile.ps1 and
# Documents\WindowsPowerShell\profile.ps1 (a console host only; profile.local.ps1 beside the stub
# is the user's own). Windows PowerShell 5.1 and PowerShell 7; ASCII only. Everything a tool
# needs is guarded, so a shell without eza or fzf still starts clean.
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
# the pinned PowerShell Gallery modules (install/windows/modules.pin), expanded by look.ps1
$env:PSModulePath = 'C:\ProgramData\dram\psmodules;' + $env:PSModulePath
# the theme's part: BAT_THEME, FZF_DEFAULT_OPTS, _ZO_FZF_OPTS (bin/gen-windows-look.py)
if (Test-Path -LiteralPath 'C:\ProgramData\dram\letterpress\shell.ps1') { . 'C:\ProgramData\dram\letterpress\shell.ps1' }
# fzf's lists and previews, as modules/shell.nix sets them
$env:FZF_DEFAULT_COMMAND = 'fd --type f --hidden --exclude .git'
$env:FZF_CTRL_T_COMMAND = $env:FZF_DEFAULT_COMMAND
$env:FZF_ALT_C_COMMAND = 'fd --type d --hidden --exclude .git'
$env:FZF_CTRL_T_OPTS = "--preview 'bat --color=always --style=numbers {}'"
$env:FZF_ALT_C_OPTS = "--preview 'eza --tree --color=always --level=2 {}'"
# vim on Arch; VSCodium here (on PATH since its installer), until an editor is picked for Windows
if (-not $env:EDITOR) { $env:EDITOR = 'codium --wait'; $env:VISUAL = $env:EDITOR }

# --- the prompt: starship, wrapped in Windows Terminal's shell integration ---------------------
# starship draws the prompt from C:\ProgramData\dram\starship.toml (Arch's own). Around it, the
# wrapper emits what the terminal reads for its marks and its duplicate splits: OSC 133 D with
# the last exit code, A before the prompt, B after it, and OSC 9;9 with the current directory
# (so ctrl+shift+enter opens a split where the shell is). starship itself has no such output.
if (Get-Command starship -ErrorAction SilentlyContinue) {
  if (-not $env:STARSHIP_CONFIG) { $env:STARSHIP_CONFIG = 'C:\ProgramData\dram\starship.toml' }
  Invoke-Expression (& starship init powershell)
  $global:__dramPrompt = $function:prompt
  $global:__dramLastId = -1
  function global:prompt {
    $ok = $?
    $e = [char]27
    $h = Get-History -Count 1
    $out = ''
    if ($global:__dramLastId -ne -1) {
      if ($h -and $h.Id -ne $global:__dramLastId) {
        $code = if ($ok) { 0 } elseif ($LASTEXITCODE) { $LASTEXITCODE } else { 1 }
        $out += "$e]133;D;$code`a"
      } else { $out += "$e]133;D`a" }
    }
    $out += "$e]133;A`a" + "$e]9;9;`"$($ExecutionContext.SessionState.Path.CurrentLocation.ProviderPath)`"`a"
    $out += & $global:__dramPrompt
    $out += "$e]133;B`a"
    if ($h) { $global:__dramLastId = $h.Id }
    $out
  }
}

# --- PSReadLine: bash's history rules and keys (modules/shell.nix); the inks (psreadline.ps1) ----
if (Test-Path -LiteralPath 'C:\ProgramData\dram\letterpress\psreadline.ps1') { . 'C:\ProgramData\dram\letterpress\psreadline.ps1' }
$m = Get-Module PSReadLine | Select-Object -First 1
if ($m) {
  # 50 000 lines, no duplicates, a line that starts with a space is not kept (bash ignorespace)
  $o = @{ HistoryNoDuplicates = $true; MaximumHistoryCount = 50000; HistorySearchCursorMovesToEnd = $true; BellStyle = 'None'
          AddToHistoryHandler = { param($line) -not ($line -match '^\s') } }
  # the history list under the line (atuin's 15 lines, near enough): PSReadLine 2.2 and later, so
  # PowerShell 7; Windows PowerShell 5.1 ships 2.0.0 and keeps plain history
  if ($m.Version -ge [version]'2.2.0') { $o.PredictionSource = 'History'; $o.PredictionViewStyle = 'ListView' }
  Set-PSReadLineOption @o
  Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward    # bash's Up: by prefix
  Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
  Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete                 # one list, as bash-completion
}

# --- the tools, as modules/shell.nix aliases them ---------------------------------------------
if (Get-Command eza -ErrorAction SilentlyContinue) {
  Remove-Item Alias:ls -Force -ErrorAction SilentlyContinue
  function global:ls { eza --group-directories-first @args }
  function global:ll { eza -l --git --group-directories-first @args }
  function global:la { eza -la --git --group-directories-first @args }
  function global:tree { eza --tree @args }
}
if (Get-Command bat -ErrorAction SilentlyContinue) {
  Remove-Item Alias:cat -Force -ErrorAction SilentlyContinue
  function global:cat { bat --paging=never @args }
}
function global:.. { Set-Location .. }
# z and zi (zoxide init writes a prompt hook of its own, which keeps the wrapper above in place)
if (Get-Command zoxide -ErrorAction SilentlyContinue) { Invoke-Expression (& { (zoxide init powershell | Out-String) }) }
# Ctrl-T, Alt-C and Ctrl-R over fzf (PSFzf, pinned in install/windows/modules.pin; Ctrl-R over
# PSReadLine's history, where Arch has atuin)
if ((Get-Command fzf -ErrorAction SilentlyContinue) -and (Get-Module -ListAvailable PSFzf)) {
  Import-Module PSFzf
  Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r' -PSReadlineChordSetLocation 'Alt+c'
}
Remove-Variable -Name m, o -ErrorAction SilentlyContinue
