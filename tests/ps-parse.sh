#!/usr/bin/env bash
# usage: ps-parse.sh <dir-or-file>...
#
# PowerShell's own parser where there is no pwsh (the Mac): every *.ps1 under each directory
# named (recursively, dot-directories aside) and every file named is read by
# [System.Management.Automation.Language.Parser]::ParseFile under PowerShell 7, in one throwaway
# nixos/nix container under Colima (DOCKER_CONTEXT, default colima), one pwsh for all the files.
# They go in as a tar on the container's stdin, so it only ever holds copies. PowerShell is the
# nixpkgs one at the revision flake.lock pins, its narHash checked: the first run builds it
# (about 110 MB from cache.nixos.org) and keeps its closure in the docker volume dram-nix-cache
# under ps-parse/, beside bin/render-windows.sh's downloads; a later run links that closure into
# the container's store and starts pwsh at once, with no Nix and no network. Per file, on stdout:
#
#   OK <file>                            it parses
#   FAIL <file>:<line>:<col>: <message>  one line per parse error
#   PS7-ONLY <file>:<line>: <what>       PowerShell 7 parses it, Windows PowerShell 5.1 does not
#
# PS7-ONLY is read off the AST and the tokens, so the text of a string, a here-string or a
# comment never trips it (the code in a "...$(...)..." string does): ?? and ??=, ?. and ?[, the
# ternary ? :, && and || between pipelines, a clean {} block, a trailing & (a background job);
# and, off the bytes, non-ASCII text in a file with no byte-order mark (5.1 reads such a file as
# the ANSI code page). A summary goes to stderr. A kept PowerShell unused for 30 days goes when
# another is built; all of them go with
#   docker --context colima run --rm -v dram-nix-cache:/root/.cache/nix nixos/nix:latest \
#     rm -rf /root/.cache/nix/ps-parse
#
#   -h, --help    this text
#
# needs:  python3; docker answering on Colima, with the image nixos/nix:latest; the network once
#         per nixpkgs revision
# alone:  yes, one directory below a flake.lock that pins nixpkgs from GitHub (../flake.lock)
# here:   tests/windows-units.sh runs it when pwsh is absent (bin/check.sh §19); by hand on the Mac
# exit:   0 every file parses, nothing PS7-only · 1 a FAIL or PS7-ONLY line · 2 bad usage ·
#         3 no verdict: docker, the container or PowerShell did not run
# see:    tests/windows-units.sh, tests/README.md, docs/platforms/windows/dram-ps1.md

# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT

[ $# -gt 0 ] || {
  sed -n '2s/^# \{0,1\}//p' "$0" >&2
  exit 2
}
for a in "$@"; do
  case "$a" in
    -h | --help)
      sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    -*)
      sed -n '2s/^# \{0,1\}//p' "$0" >&2
      exit 2
      ;;
  esac
done

set -uo pipefail
# the paths named are the caller's: no cd; the repo only for its flake.lock
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
die() {
  printf 'ps-parse: %s\n' "$*" >&2
  exit 3
}
# colour only on a terminal, and never under NO_COLOR
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  paint() {
    sed -e $'s/^OK /\033[1;32mOK\033[0m /' -e $'s/^FAIL /\033[1;31mFAIL\033[0m /' \
      -e $'s/^PS7-ONLY /\033[1;33mPS7-ONLY\033[0m /'
  }
else
  paint() { cat; }
fi

# --- in the container, under PowerShell 7 --------------------------------------------------------
parser_ps1() {
  cat <<'PS1'
using namespace System.Management.Automation.Language
# The half of tests/ps-parse.sh that runs in the container: for each row of <root>/manifest.tsv
# (<member> TAB <name to print>), ParseFile and its errors, then the Windows PowerShell 5.1 pass.
param([Parameter(Mandatory = $true)][string]$Root)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
$PSStyle.OutputRendering = 'PlainText'
trap {
  [Console]::Error.WriteLine("ps-parse: internal error: $_ $($_.InvocationInfo.PositionMessage)")
  exit 3
}

# the operator tokens PowerShell 7 added; Windows PowerShell 5.1's tokenizer makes none of them
$OperatorWhat = @{
  QuestionQuestion       = 'null-coalescing operator ??'
  QuestionQuestionEquals = 'null-coalescing assignment ??='
  QuestionDot            = 'null-conditional member access ?.'
  QuestionLBracket       = 'null-conditional index ?['
  QuestionMark           = 'ternary operator ? :'
  AndAnd                 = 'pipeline chain operator &&'
  OrOr                   = 'pipeline chain operator ||'
}

# every token, with those of the $(...) and $name inside "..." and @"..."@ strings (code, not
# text); the text of a string, a here-string or a comment is one token, never split up
function Expand-Token($Tokens) {
  foreach ($t in $Tokens) {
    $t
    if ($t -is [StringExpandableToken] -and $null -ne $t.NestedTokens) { Expand-Token $t.NestedTokens }
  }
}

function Format-Code([string]$Text) {
  $s = ($Text -replace '\s+', ' ').Trim()
  if ($s.Length -gt 60) { $s = $s.Substring(0, 57) + '...' }
  '`' + $s + '`'
}

function New-Finding($Extent, [string]$What) {
  [pscustomobject]@{ Line = $Extent.StartLineNumber; Col = $Extent.StartColumnNumber; What = $What }
}

# the PowerShell 7 syntax: each construct from the AST, placed at its operator token; then any
# such token no construct claimed (a file that does not parse can leave gaps in its AST)
function Find-Ps7Syntax([Ast]$Ast, $Tokens) {
  $all = @(Expand-Token $Tokens)
  $claimed = [Collections.Generic.HashSet[int]]::new()
  $nodes = $Ast.FindAll({
      param($n)
      $n -is [TernaryExpressionAst] -or $n -is [PipelineChainAst] -or
      ($n -is [BinaryExpressionAst] -and $n.Operator -eq [TokenKind]::QuestionQuestion) -or
      ($n -is [AssignmentStatementAst] -and $n.Operator -eq [TokenKind]::QuestionQuestionEquals) -or
      ($n -is [MemberExpressionAst] -and $n.NullConditional) -or
      ($n -is [IndexExpressionAst] -and $n.NullConditional) -or
      ($n -is [ScriptBlockAst] -and $null -ne $n.CleanBlock) -or
      ($n -is [PipelineAst] -and $n.Background)
    }, $true)
  foreach ($n in $nodes) {
    # the operator: the first unclaimed token of its kind after the construct's left-hand part
    $kind, $from = $null, 0
    if ($n -is [TernaryExpressionAst]) { $kind, $from = 'QuestionMark', $n.Condition.Extent.EndOffset }
    elseif ($n -is [PipelineChainAst]) { $kind, $from = [string]$n.Operator, $n.LhsPipelineChain.Extent.EndOffset }
    elseif ($n -is [BinaryExpressionAst]) { $kind, $from = 'QuestionQuestion', $n.Left.Extent.EndOffset }
    elseif ($n -is [AssignmentStatementAst]) { $kind, $from = 'QuestionQuestionEquals', $n.Left.Extent.EndOffset }
    elseif ($n -is [IndexExpressionAst]) { $kind, $from = 'QuestionLBracket', $n.Target.Extent.EndOffset }
    elseif ($n -is [MemberExpressionAst]) { $kind, $from = 'QuestionDot', $n.Expression.Extent.EndOffset }
    if ($kind) {
      $at = $n.Extent
      foreach ($t in $all) {
        $o = $t.Extent.StartOffset
        if ($o -ge $from -and $o -lt $n.Extent.EndOffset -and [string]$t.Kind -eq $kind -and $claimed.Add($o)) { $at = $t.Extent; break }
      }
      New-Finding $at "$($OperatorWhat[$kind]) in $(Format-Code $n.Extent.Text)"
    }
    if ($n -is [ScriptBlockAst] -and $null -ne $n.CleanBlock) {
      New-Finding $n.CleanBlock.Extent "clean block (PowerShell 7.3) $(Format-Code $n.CleanBlock.Extent.Text)"
    }
    if (($n -is [PipelineAst] -or $n -is [PipelineChainAst]) -and $n.Background) {
      # the & follows the pipeline's own extent
      $at = $n.Extent
      foreach ($t in $all) {
        if ($t.Extent.StartOffset -ge $n.Extent.EndOffset) { if ($t.Kind -eq [TokenKind]::Ampersand) { $at = $t.Extent }; break }
      }
      New-Finding $at "background operator & (PowerShell 6) after $(Format-Code $n.Extent.Text)"
    }
  }
  foreach ($t in $all) {
    $k = [string]$t.Kind
    if ($OperatorWhat.ContainsKey($k) -and -not $claimed.Contains($t.Extent.StartOffset)) {
      New-Finding $t.Extent "$($OperatorWhat[$k]) (a token outside any parsed construct)"
    }
  }
}

# Windows PowerShell 5.1 reads a file with no byte-order mark as the ANSI code page: any
# non-ASCII byte reads differently there (and the 0x93 of a UTF-8 dash is a quote in 1252)
function Find-AnsiText([string]$Path) {
  $b = [IO.File]::ReadAllBytes($Path)
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return }
  if ($b.Length -ge 2 -and (($b[0] -eq 0xFF -and $b[1] -eq 0xFE) -or ($b[0] -eq 0xFE -and $b[1] -eq 0xFF))) { return }
  $lines = [Text.Encoding]::Latin1.GetString($b).Split([char]10)
  $hits = @(for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '[\x80-\xFF]') { $i + 1 } })
  if ($hits.Count) {
    $more = ''
    if ($hits.Count -gt 1) { $more = " (lines $(($hits | Select-Object -First 10) -join ', ')$(if ($hits.Count -gt 10) { ', ...' }))" }
    [pscustomobject]@{ Line = $hits[0]; Col = 1; What = "non-ASCII text and no byte-order mark: Windows PowerShell 5.1 reads the file as ANSI, not UTF-8$more" }
  }
}

$files = 0; $failed = 0; $flagged = 0
foreach ($row in [IO.File]::ReadAllLines((Join-Path $Root 'manifest.tsv'))) {
  if (-not $row) { continue }
  $member, $name = $row.Split([char[]]@([char]9), 2)
  $path = Join-Path $Root $member
  $files++
  $tokens = $null
  $errors = $null
  $ast = [Parser]::ParseFile($path, [ref]$tokens, [ref]$errors)
  if ($errors.Count) { $failed++ } else { "OK $name" }
  foreach ($e in $errors) {
    'FAIL {0}:{1}:{2}: {3}' -f $name, $e.Extent.StartLineNumber, $e.Extent.StartColumnNumber, ($e.Message -replace '\s*\r?\n\s*', ' ')
  }
  foreach ($f in @(@(Find-Ps7Syntax $ast $tokens) + @(Find-AnsiText $path) | Sort-Object Line, Col)) {
    $flagged++
    'PS7-ONLY {0}:{1}: {2}' -f $name, $f.Line, $f.What
  }
}
[Console]::Error.WriteLine(("ps-parse: {0} file(s) through PowerShell {1}'s parser: {2} with parse errors, {3} PS7-only finding(s)" -f $files, $PSVersionTable.PSVersion, $failed, $flagged))
exit $(if ($failed -or $flagged) { 10 } else { 0 })
PS1
}

# --- the container: unpack, find pwsh (kept, or built once per nixpkgs revision), run it --------
# $1 the flake reference of nixpkgs' powershell, $2 its nixpkgs revision (the key it is kept by).
# exit 0 no finding · 10 a FAIL or PS7-ONLY line · 3 the setup or the parser broke; docker's own
# failures exit 1 or 125 and up, so only 0 and 10 are verdicts
container_sh() {
  cat <<'SH'
mkdir -p /w && tar -xf - -C /w || { echo "ps-parse: could not unpack the files in the container" >&2; exit 3; }
K=/root/.cache/nix/ps-parse
C="$K/$2"
if [ -s "$C/pwsh" ] && [ -s "$C/closure" ]; then
  # the closure a first run kept, linked into this container's store
  while IFS= read -r p; do
    [ -e "/nix/store/$p" ] || ln -s "$C/store/$p" "/nix/store/$p" || exit 3
  done <"$C/closure"
  touch "$C"
  read -r PWSH <"$C/pwsh"
else
  echo "ps-parse: building PowerShell from nixpkgs $2, once; it is kept in the volume dram-nix-cache" >&2
  P="$(nix --extra-experimental-features 'nix-command flakes' build --quiet --no-link --print-out-paths "$1")" ||
    { echo "ps-parse: nix could not build $1" >&2; exit 3; }
  # copied aside, then renamed into place whole: a failed copy leaves nothing (no sed or awk here)
  mkdir -p "$K" && N="$(mktemp -d "$C.new.XXXXXX")" || exit 3
  trap 'rm -rf "$N"' EXIT
  mkdir "$N/store" && nix-store -qR "$P" >"$N/paths" || exit 3
  while IFS= read -r p; do
    cp -a "$p" "$N/store/" && printf '%s\n' "${p#/nix/store/}" >>"$N/closure" || exit 3
  done <"$N/paths"
  printf '%s\n' "$P/bin/pwsh" >"$N/pwsh" && rm "$N/paths" || exit 3
  mv -T "$N" "$C" 2>/dev/null || rm -rf "$N" # a run beside this one kept it first
  trap - EXIT
  # a kept PowerShell unused for 30 days goes
  find "$K" -mindepth 1 -maxdepth 1 -type d ! -name "$2" -mtime +30 -exec rm -rf {} +
  PWSH="$P/bin/pwsh"
fi
exec "$PWSH" -NoLogo -NoProfile -NonInteractive -File /w/ps-parse.ps1 /w
SH
}

# --- here: the files, as one tar of numbered members and a manifest of their names --------------
# exit 0 the tar is written · 10 written, but a file could not be read (its FAIL printed) · 11 no
# file could be read · 2 a path that is not there, or no .ps1 at all (python's own failure is 1)
collect_py() {
  cat <<'PY'
import io, os, sys, tarfile

tmp, args = sys.argv[1], sys.argv[2:]
files, seen = [], set()


def add(name):
    real = os.path.realpath(name)
    if real not in seen:
        seen.add(real)
        files.append(name)


for a in args:
    if os.path.isdir(a):
        before = len(files)
        for d, subs, names in os.walk(a):
            subs[:] = sorted(s for s in subs if not s.startswith("."))
            for n in sorted(names):
                if n.lower().endswith(".ps1"):
                    add(os.path.join(d, n))
        if len(files) == before:
            print("ps-parse: no .ps1 under " + a, file=sys.stderr)
    elif os.path.isfile(a):
        add(a)
    else:
        print("ps-parse: no such file or directory: " + a, file=sys.stderr)
        sys.exit(2)
if not files:
    print("ps-parse: no .ps1 to parse", file=sys.stderr)
    sys.exit(2)


def put(tf, name, data):
    ti = tarfile.TarInfo(name)
    ti.size, ti.mode, ti.mtime = len(data), 0o644, 0
    tf.addfile(ti, io.BytesIO(data))


rows, unreadable = [], 0
with tarfile.open(os.path.join(tmp, "in.tar"), "w") as tf:
    with open(os.path.join(tmp, "ps-parse.ps1"), "rb") as f:
        put(tf, "ps-parse.ps1", f.read())
    for i, name in enumerate(files, 1):
        try:
            with open(name, "rb") as f:
                data = f.read()
        except OSError as e:
            print("FAIL %s:0:0: cannot read the file: %s" % (name, e.strerror), flush=True)
            unreadable += 1
            continue
        member = "f/%05d.ps1" % i
        put(tf, member, data)
        rows.append(member + "\t" + "".join(c if c.isprintable() else "?" for c in name))
    put(tf, "manifest.tsv", ("\n".join(rows) + "\n").encode("utf-8", "surrogateescape"))
sys.exit(11 if not rows else 10 if unreadable else 0)
PY
}

# the nixpkgs revision flake.lock pins, and the flake reference of its powershell (narHash checked)
nixpkgs_ref() {
  python3 -I - "$1" <<'PY'
import json, sys, urllib.parse
try:
    lock = json.load(open(sys.argv[1]))
    node = lock["nodes"][lock["nodes"]["root"]["inputs"]["nixpkgs"]]["locked"]
    if node["type"] != "github":
        raise ValueError("a %s input, not github" % node["type"])
    print("%s github:%s/%s/%s?narHash=%s#powershell" % (node["rev"], node["owner"], node["repo"], node["rev"],
                                                        urllib.parse.quote(node["narHash"], safe="")))
except (OSError, KeyError, TypeError, ValueError) as e:
    sys.exit("ps-parse: no nixpkgs pin in %s (%s)" % (sys.argv[1], e))
PY
}

# --- main ----------------------------------------------------------------------------------------
command -v python3 >/dev/null 2>&1 || die "python3 is not here"
command -v docker >/dev/null 2>&1 || die "docker is not here: Colima's (brew install colima docker), or pwsh itself"
pin="$(nixpkgs_ref "$REPO/flake.lock")" || exit 3
REV="${pin%% *}" FLAKE="${pin#* }"
T="$(mktemp -d "${TMPDIR:-/tmp}/ps-parse.XXXXXX")" || die "no temp directory"
trap 'rm -rf "$T"' EXIT

parser_ps1 >"$T/ps-parse.ps1" || die "could not write $T/ps-parse.ps1"
python3 -I -c "$(collect_py)" "$T" "$@" | paint
collected=${PIPESTATUS[0]}
case $collected in
  0 | 10) ;;
  2) exit 2 ;;
  11) exit 1 ;;
  *) die "could not gather the files (exit $collected)" ;;
esac

docker --context "${DOCKER_CONTEXT:-colima}" run --rm -i \
  -e POWERSHELL_TELEMETRY_OPTOUT=1 -e POWERSHELL_UPDATECHECK=Off \
  -v dram-nix-cache:/root/.cache/nix \
  nixos/nix:latest sh -c "$(container_sh)" ps-parse "$FLAKE" "$REV" <"$T/in.tar" | paint
rc=${PIPESTATUS[0]}
case $rc in
  0) [ "$collected" -eq 0 ] || exit 1 ;;
  10) exit 1 ;;
  *) die "no verdict: docker or the container stopped short (exit $rc); is Colima up (colima start)? A broken kept PowerShell goes as --help says" ;;
esac
exit 0
