# winget-settings (windows/roles/base.nix): winget's own settings for this user, merged into
# %LOCALAPPDATA%\Packages\Microsoft.DesktopAppInstaller_8wekyb3d8bbwe\LocalState\settings.json:
# no telemetry (telemetry.disable, Microsoft's documented switch: winget writes no event),
# machine-wide installers preferred where a package offers both (a preference, not a
# requirement: a package with only a per-user installer still installs, and an upgrade keeps the
# scope it finds), no install notes, the retro progress bar, and logs from warning up. These five
# keys are the unit's: every other key stays as it is, and Test reads only these. The file may
# hold comments and trailing commas, as `winget settings` writes it; they are read past, and the
# merged file is written back as plain JSON (the comments go), ASCII, UTF-8 without a BOM, with
# the schema line on a new file. A file that is not JSON even then is left alone and the unit
# fails, naming it.
# The Script unit runs this text as its script block, with -Mode Get, Test (exactly one bool)
# or Set. Windows PowerShell 5.1 and 7, pj's context.
param([Parameter(Mandatory = $true)][ValidateSet('Get', 'Test', 'Set')][string]$Mode)

$SettingsFile = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.DesktopAppInstaller_8wekyb3d8bbwe\LocalState\settings.json'
# dotted key path -> value
$Want = [ordered]@{
  'telemetry.disable'                   = $true
  'installBehavior.preferences.scope'   = 'machine'
  'installBehavior.disableInstallNotes' = $true
  'visual.progressBar'                  = 'retro'
  'logging.level'                       = 'warning'
}

function Remove-JsonNoise([string]$text) {
  # JSON with comments, as winget reads it, made plain: // and /* */ comments out, then each
  # comma before a } or ], both outside strings
  $sb = New-Object System.Text.StringBuilder
  $n = $text.Length
  $i = 0
  $inString = $false
  while ($i -lt $n) {
    $c = $text[$i]
    if ($inString) {
      [void]$sb.Append($c)
      if ($c -eq '\' -and $i + 1 -lt $n) { [void]$sb.Append($text[$i + 1]); $i += 2; continue }
      if ($c -eq '"') { $inString = $false }
      $i++
      continue
    }
    if ($c -eq '"') { $inString = $true; [void]$sb.Append($c); $i++; continue }
    if ($c -eq '/' -and $i + 1 -lt $n -and $text[$i + 1] -eq '/') {
      while ($i -lt $n -and $text[$i] -ne "`n") { $i++ }
      continue
    }
    if ($c -eq '/' -and $i + 1 -lt $n -and $text[$i + 1] -eq '*') {
      $end = $text.IndexOf('*/', $i + 2)
      if ($end -lt 0) { $i = $n } else { $i = $end + 2 }
      continue
    }
    [void]$sb.Append($c)
    $i++
  }
  $plain = $sb.ToString()
  $sb = New-Object System.Text.StringBuilder
  $n = $plain.Length
  $inString = $false
  for ($i = 0; $i -lt $n; $i++) {
    $c = $plain[$i]
    if ($inString) {
      [void]$sb.Append($c)
      if ($c -eq '\' -and $i + 1 -lt $n) { $i++; [void]$sb.Append($plain[$i]) }
      elseif ($c -eq '"') { $inString = $false }
      continue
    }
    if ($c -eq '"') { $inString = $true }
    elseif ($c -eq ',') {
      $j = $i + 1
      while ($j -lt $n -and [char]::IsWhiteSpace($plain[$j])) { $j++ }
      if ($j -lt $n -and ($plain[$j] -eq '}' -or $plain[$j] -eq ']')) { continue }
    }
    [void]$sb.Append($c)
  }
  return $sb.ToString()
}

function Read-Settings {
  # the settings as an object: an empty one when there is no file; throws when it is not JSON
  if (-not (Test-Path -LiteralPath $SettingsFile -PathType Leaf)) { return [pscustomobject]@{} }
  $plain = Remove-JsonNoise ([IO.File]::ReadAllText($SettingsFile))
  if ($plain.Trim().Length -eq 0) { return [pscustomobject]@{} }
  $o = ConvertFrom-Json -InputObject $plain -ErrorAction Stop
  if (-not ($o -is [System.Management.Automation.PSCustomObject])) { throw "$SettingsFile holds no JSON object" }
  return $o
}

function Get-At($obj, [string]$path) {
  # the value at a dotted key path, or $null
  $cur = $obj
  foreach ($k in $path.Split('.')) {
    if (-not ($cur -is [System.Management.Automation.PSCustomObject])) { return $null }
    $p = $cur.PSObject.Properties[$k]
    if ($null -eq $p) { return $null }
    $cur = $p.Value
  }
  return $cur
}

function Set-At($obj, [string]$path, $value) {
  # the value at a dotted key path, made or replaced in place; the other keys stay where they are
  $keys = $path.Split('.')
  $cur = $obj
  for ($i = 0; $i -lt $keys.Length - 1; $i++) {
    $p = $cur.PSObject.Properties[$keys[$i]]
    if ($null -ne $p -and $p.Value -is [System.Management.Automation.PSCustomObject]) { $cur = $p.Value; continue }
    $child = [pscustomobject]@{}
    if ($null -eq $p) { Add-Member -InputObject $cur -NotePropertyName $keys[$i] -NotePropertyValue $child }
    else { $p.Value = $child }
    $cur = $child
  }
  $last = $keys[$keys.Length - 1]
  $p = $cur.PSObject.Properties[$last]
  if ($null -eq $p) { Add-Member -InputObject $cur -NotePropertyName $last -NotePropertyValue $value }
  else { $p.Value = $value }
}

function ConvertTo-JsonString([string]$s) {
  # a JSON string literal in ASCII: quotes and backslashes escaped, anything below 0x20 or above
  # 0x7E as \uXXXX
  $sb = New-Object System.Text.StringBuilder
  [void]$sb.Append('"')
  foreach ($c in $s.ToCharArray()) {
    $code = [int]$c
    if ($c -eq '"') { [void]$sb.Append('\"') }
    elseif ($c -eq '\') { [void]$sb.Append('\\') }
    elseif ($code -lt 0x20 -or $code -gt 0x7E) { [void]$sb.Append(('\u{0:x4}' -f $code)) }
    else { [void]$sb.Append($c) }
  }
  [void]$sb.Append('"')
  return $sb.ToString()
}

function ConvertTo-PlainJson($v, [string]$indent) {
  # the settings as JSON, two spaces an indent, the same text from 5.1 and 7 (ConvertTo-Json
  # differs between them and leaves non-ASCII as it is)
  if ($null -eq $v) { return 'null' }
  if ($v -is [bool]) { if ($v) { return 'true' } else { return 'false' } }
  if ($v -is [string] -or $v -is [char]) { return (ConvertTo-JsonString ([string]$v)) }
  $inner = $indent + '  '
  if ($v -is [System.Management.Automation.PSCustomObject]) {
    $parts = New-Object System.Collections.ArrayList
    foreach ($p in $v.PSObject.Properties) { [void]$parts.Add($inner + (ConvertTo-JsonString $p.Name) + ': ' + (ConvertTo-PlainJson $p.Value $inner)) }
    if ($parts.Count -eq 0) { return '{}' }
    return "{`n" + ($parts -join ",`n") + "`n" + $indent + '}'
  }
  if ($v -is [System.Collections.IEnumerable]) {
    $parts = New-Object System.Collections.ArrayList
    foreach ($x in $v) { [void]$parts.Add($inner + (ConvertTo-PlainJson $x $inner)) }
    if ($parts.Count -eq 0) { return '[]' }
    return "[`n" + ($parts -join ",`n") + "`n" + $indent + ']'
  }
  if ($v -is [ValueType]) { return [Convert]::ToString($v, [Globalization.CultureInfo]::InvariantCulture) }
  return (ConvertTo-JsonString ([string]$v))
}

function Test-Same($have, $want) {
  if ($want -is [bool]) { return [bool](($have -is [bool]) -and ($have -eq $want)) }
  return [bool](($have -is [string]) -and ($have -ceq $want))
}

function Get-DramUnit {
  try {
    $o = Read-Settings
    $s = @($Want.Keys | ForEach-Object { '{0}={1}' -f $_, (Get-At $o $_) }) -join ', '
  } catch { $s = $_.Exception.Message }
  @{ Result = $s }
}

function Test-DramUnit {
  try { $o = Read-Settings } catch { return $false }
  foreach ($k in @($Want.Keys)) { if (-not (Test-Same (Get-At $o $k) $Want[$k])) { return $false } }
  return $true
}

function Set-DramUnit {
  try { $o = Read-Settings }
  catch { throw ('{0} is not JSON this unit can merge into, so it is left alone: {1}' -f $SettingsFile, $_.Exception.Message) }
  if (@($o.PSObject.Properties).Count -eq 0) { Add-Member -InputObject $o -NotePropertyName '$schema' -NotePropertyValue 'https://aka.ms/winget-settings.schema.json' }
  foreach ($k in @($Want.Keys)) { Set-At $o $k $Want[$k] }
  [void][IO.Directory]::CreateDirectory((Split-Path -Parent $SettingsFile))
  [IO.File]::WriteAllText($SettingsFile, (ConvertTo-PlainJson $o '') + "`n", (New-Object System.Text.UTF8Encoding($false)))
}

switch ($Mode) {
  'Get' { Get-DramUnit }
  'Test' { Test-DramUnit }
  'Set' { Set-DramUnit }
}
