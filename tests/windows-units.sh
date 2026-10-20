#!/usr/bin/env bash
# usage: windows-units.sh
#
# Test tier T0 for the Windows PowerShell of this repo (decisions/0020), any machine with
# bash, grep, python3 and ruby; no Windows, no network, under five seconds. The rules the
# scripts hold are read off their text first, as dram receive would refuse them on the
# PC. Checked, for every install/windows/dram-windows/*.ps1, its shell/*.ps1 and
# windows/units/*.ps1: ASCII only, no byte-order mark, no CR (Windows PowerShell 5.1 reads a
# BOM-less file as the ANSI code page); no PowerShell 7 syntax - `??`, `?.`, `? :` and `&&` or
# `||` between commands - outside strings, comments and here-strings. For each unit: the
# `-Mode` parameter with its ValidateSet, ('Get', 'Test', 'Set') or ('Get', 'Test', 'Set',
# 'Clear') for a unit with an inverse (dram forget runs it), exactly one Get-, Test- and
# Set-DramUnit, exactly one Clear-DramUnit when Clear is in the set and none otherwise, the
# `switch ($Mode)` tail with its 'Clear' line when it has one, and a role or host file that names
# its id. Every script a build's
# manifest names with "dryRun": "-DryRun" declares [switch]$DryRun (dram.ps1's own rule, read
# here on the Mac). Every windows/build/*/*.winget and undo/*.winget is YAML (ruby's psych, as
# bin/winget-diff.rb reads them) and every windows/build/*/*.json and tests/fixtures/*/*.json is JSON.
# The debloat page's Package and Program tables name exactly debloat.ps1's $Appx and $Win32. Last,
# PowerShell's own parser reads every .ps1, as dram receive does: pwsh when it is installed,
# else tests/ps-parse.sh when docker answers on Colima - PowerShell 7 in a container, which
# also fails the syntax 5.1 lacks (read off the AST) and builds PowerShell from the network
# once per nixpkgs revision; with neither, that step is skipped with a note (brew install
# --cask powershell, or colima start). bin/check.sh §19 runs it.
#
#   -h, --help    this text
#
# exit: 0 every check passed · 1 a check failed · 2 bad usage
# see: docs/platforms/windows/dram-ps1.md, tests/README.md

case "${1:-}" in
  "") ;;
  -h | --help)
    sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  *)
    sed -n '2s/^# \{0,1\}//p' "$0" >&2
    exit 2
    ;;
esac

set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO" || exit 1
FAILS=0
ok() { echo "ok   $1"; }
bad() {
  echo "FAIL $1${2:+ — $2}"
  FAILS=$((FAILS + 1))
}

# the engine's scripts and the shell profile it stages (shell/); a pattern that matches nothing adds nothing
SCRIPTS=()
for f in install/windows/dram-windows/*.ps1 install/windows/dram-windows/shell/*.ps1; do
  [ -f "$f" ] && SCRIPTS+=("$f")
done
UNITS=(windows/units/*.ps1)
ALL=("${SCRIPTS[@]}" "${UNITS[@]}")

# --- 1. ASCII, no BOM, no CR ----------------------------------------------------------------------
n=0
for f in "${ALL[@]}"; do
  if LC_ALL=C grep -q "$(printf '[\200-\377]')" "$f"; then bad "$f: non-ASCII byte(s)"; fi
  if [ "$(head -c3 "$f" | xxd -p)" = "efbbbf" ]; then bad "$f: a byte-order mark"; fi
  if grep -q $'\r' "$f"; then bad "$f: CR line endings"; fi
  n=$((n + 1))
done
ok "$n .ps1 files: ASCII, no BOM, no CR"

# --- 2. no PowerShell 7 syntax ------------------------------------------------------------------
# the code alone: here-strings (@'...'@ and @"..."@, bash and C# inside), the contents of
# single- and double-quoted strings (regexes live there) and comment lines are taken out first
code_of() {
  awk '
    /^[[:space:]]*#/ { next }
    /@'"'"'[[:space:]]*$/ || /@"[[:space:]]*$/ { skip = 1; next }
    skip && (/^'"'"'@/ || /^"@/) { skip = 0; next }
    skip { next }
    { print }' "$1" \
    | sed -E "s/'[^']*'/''/g" | sed -E 's/"[^"]*"/""/g' | sed -E 's/#.*$//'
}
hits=0
for f in "${ALL[@]}"; do
  c="$(code_of "$f")"
  if printf '%s\n' "$c" | grep -nE '\?\?|\?\.' | grep -q .; then
    bad "$f: PowerShell 7 syntax (?? or ?.)" "$(printf '%s\n' "$c" | grep -nE '\?\?|\?\.' | head -1)"
    hits=$((hits + 1))
  fi
  if printf '%s\n' "$c" | grep -nE '&&|\|\|' | grep -q .; then
    bad "$f: PowerShell 7 syntax (&& or || between commands; 5.1 has -and and -or, or two statements)" "$(printf '%s\n' "$c" | grep -nE '&&|\|\|' | head -1)"
    hits=$((hits + 1))
  fi
  # the ternary: a ? that is neither $? nor a wildcard, with a : after it on the line
  if printf '%s\n' "$c" | grep -nE '(^|[^$])\?[[:space:]]+[^:]+[[:space:]]:[[:space:]]' | grep -q .; then
    bad "$f: PowerShell 7 syntax (the ternary ? :)" "$(printf '%s\n' "$c" | grep -nE '(^|[^$])\?[[:space:]]+[^:]+[[:space:]]:[[:space:]]' | head -1)"
    hits=$((hits + 1))
  fi
done
[ "$hits" -eq 0 ] && ok "no PowerShell 7 syntax (??, ?., ? :, && or || between commands) in ${#ALL[@]} files"

# --- 3. the units' shape ------------------------------------------------------------------------
shape=0
clears=0
for u in "${UNITS[@]}"; do
  id="$(basename "$u" .ps1)"
  # the two exact param lines: Get, Test and Set, or those and Clear (a unit with an inverse)
  if grep -q "^param(\[Parameter(Mandatory = \$true)\]\[ValidateSet('Get', 'Test', 'Set', 'Clear')\]\[string\]\$Mode)" "$u"; then
    want_clear=1
    clears=$((clears + 1))
  elif grep -q "^param(\[Parameter(Mandatory = \$true)\]\[ValidateSet('Get', 'Test', 'Set')\]\[string\]\$Mode)" "$u"; then
    want_clear=0
  else
    bad "$id: the param line is not param([Parameter(Mandatory = \$true)][ValidateSet('Get', 'Test', 'Set')][string]\$Mode), nor that with 'Clear' after 'Set'"
    shape=$((shape + 1))
    want_clear=0
  fi
  for fn in Get Test Set; do
    c="$(grep -c "^function $fn-DramUnit {" "$u")"
    [ "$c" = 1 ] || {
      bad "$id: function $fn-DramUnit { at column 0 found $c time(s), not once"
      shape=$((shape + 1))
    }
  done
  # Clear-DramUnit exactly once when Clear is in the set, and never otherwise (it could not run)
  c="$(grep -c "^function Clear-DramUnit {" "$u")"
  [ "$c" = "$want_clear" ] || {
    bad "$id: function Clear-DramUnit { at column 0 found $c time(s), and the ValidateSet $([ "$want_clear" = 1 ] && echo has || echo lacks) Clear"
    shape=$((shape + 1))
  }
  grep -q '^switch (\$Mode)' "$u" || {
    bad "$id: no switch (\$Mode) tail"
    shape=$((shape + 1))
  }
  c="$(grep -c "^  'Clear' { Clear-DramUnit }$" "$u")"
  [ "$c" = "$want_clear" ] || {
    bad "$id: the switch tail's 'Clear' { Clear-DramUnit } line found $c time(s), wanted $want_clear"
    shape=$((shape + 1))
  }
  grep -rqE "^[[:space:]]+$id = \{" windows/roles windows/hosts || {
    bad "$id: no role or host file names it (windows/roles/*.nix, windows/hosts/*.nix)"
    shape=$((shape + 1))
  }
done
[ "$shape" -eq 0 ] && ok "${#UNITS[@]} units: -Mode with its ValidateSet, one Get-, Test- and Set-DramUnit each ($clears with a Clear-DramUnit and 'Clear' in the set), the switch tail, an id a role or host names"

# --- 4. a script a manifest runs with -DryRun declares [switch]$DryRun ---------------------------
dry=0
checked=0
while IFS=$'\t' read -r host file src; do
  [ -n "$file" ] || continue
  if [ ! -f "$src" ]; then
    bad "$host: $file is named with -DryRun and its source $src is not here"
    dry=$((dry + 1))
  elif ! grep -qE '^param\(.*\[switch\]\$DryRun' "$src"; then
    bad "$host: $file runs with -DryRun and does not declare [switch]\$DryRun in its param block"
    dry=$((dry + 1))
  fi
  checked=$((checked + 1))
done < <(
  python3 -I - windows/build/*/manifest.json <<'PY'
import json, sys
for p in sys.argv[1:]:
    m = json.load(open(p))
    src = {f["path"]: f["source"].partition(":")[2] for f in m["files"] if f["source"].startswith("repo:")}
    for s in m["scripts"]:
        if s.get("dryRun") == "-DryRun":
            print("%s\t%s\t%s" % (m["host"], s["file"], src.get(s["file"], "")))
PY
)
[ "$dry" -eq 0 ] && ok "$checked script(s) the manifests run with -DryRun declare [switch]\$DryRun"

# --- 5. the documents are YAML, the manifests and fixtures JSON --------------------------------
DOCS=(windows/build/*/*.winget)
for d in windows/build/*/undo/*.winget; do [ -f "$d" ] && DOCS+=("$d"); done
if out="$(ruby -ryaml -e 'ARGV.each { |f| YAML.safe_load(File.read(f)) }' "${DOCS[@]}" 2>&1)"; then
  ok "${#DOCS[@]} .winget documents (the undo documents among them) are YAML (psych)"
else
  bad "a .winget document is not YAML" "$(head -1 <<<"$out")"
fi
jbad=0
jn=0
for j in windows/build/*/*.json tests/fixtures/*/*.json; do
  [ -f "$j" ] || continue
  python3 -I -m json.tool "$j" >/dev/null 2>&1 || {
    bad "$j: not JSON"
    jbad=$((jbad + 1))
  }
  jn=$((jn + 1))
done
[ "$jbad" -eq 0 ] && ok "$jn .json files (the builds', the fixtures') are JSON"

# --- 6. the debloat page's two tables are debloat.ps1's two lists -------------------------------
# docs/platforms/windows/debloat.md's table headed | Package | names exactly debloat.ps1's $Appx,
# the one headed | Program | exactly its $Win32: each name in backticks in the first column, the
# lists' comments not counted. The program is read into a variable first: bash 3.2 misreads a
# heredoc inside $(...) that holds an unpaired quote.
IFS= read -r -d '' TABLES_PY <<'PY' || true
import re, sys
ps1 = open(sys.argv[1], encoding="ascii").read()
md = open(sys.argv[2], encoding="utf-8").read()

def ps_list(var):
    m = re.search(r"^\$" + var + r" = @\(\n(.*?)^\)", ps1, re.M | re.S)
    if not m:
        print("FAIL debloat.ps1: no $%s = @( ... ) list" % var)
        sys.exit(1)
    code = "\n".join(line.split("#", 1)[0] for line in m.group(1).splitlines())
    return re.findall(r"'([^']*)'", code)

def md_table(head):
    lines = md.splitlines()
    for i, line in enumerate(lines):
        if re.match(r"^\|\s*" + re.escape(head) + r"\s*\|", line):
            names = []
            for row in lines[i + 2:]:
                if not row.startswith("|"):
                    break
                names += re.findall(r"`([^`]+)`", row.split("|")[1])
            return names
    print("FAIL debloat.md: no table headed | %s |" % head)
    sys.exit(1)

bad = 0
counts = []
for var, head in (("Appx", "Package"), ("Win32", "Program")):
    code, doc = ps_list(var), md_table(head)
    for n in sorted(set(code) - set(doc)):
        print("FAIL debloat.md's %s table lacks %s, which $%s in debloat.ps1 names" % (head, n, var))
        bad += 1
    for n in sorted(set(doc) - set(code)):
        print("FAIL debloat.md's %s table names %s, which $%s in debloat.ps1 lacks" % (head, n, var))
        bad += 1
    counts.append("%d in $%s" % (len(code), var))
if not bad:
    print("debloat.md's Package and Program tables name debloat.ps1's lists (%s)" % ", ".join(counts))
sys.exit(1 if bad else 0)
PY
if out="$(python3 -I -c "$TABLES_PY" install/windows/dram-windows/debloat.ps1 docs/platforms/windows/debloat.md 2>&1)"; then
  ok "$out"
else
  printf '%s\n' "$out" | grep '^FAIL'
  FAILS=$((FAILS + 1))
fi

# --- 7. PowerShell's own parser: pwsh here, else PowerShell 7 in a container under Colima -------
if command -v pwsh >/dev/null 2>&1; then
  if out="$(pwsh -NoProfile -NonInteractive -Command '
    $bad = 0
    foreach ($f in $args) {
      $t = $null; $e = $null
      [void][System.Management.Automation.Language.Parser]::ParseFile($f, [ref]$t, [ref]$e)
      if ($e.Count -gt 0) { Write-Output ("FAIL {0}: line {1}: {2}" -f $f, $e[0].Extent.StartLineNumber, $e[0].Message); $bad++ }
    }
    exit $bad' "${ALL[@]}" 2>&1)"; then
    ok "pwsh: every .ps1 parses (${#ALL[@]} files)"
  else
    printf '%s\n' "$out" | grep '^FAIL' | while IFS= read -r l; do echo "$l"; done
    FAILS=$((FAILS + 1))
  fi
elif command -v docker >/dev/null 2>&1 && docker --context "${DOCKER_CONTEXT:-colima}" info >/dev/null 2>&1; then
  # tests/ps-parse.sh: one container and one pwsh for every file; each parse error fails, and so
  # does each PS7-ONLY line - syntax PowerShell 7 parses and 5.1 does not, read off the AST
  out="$(bash tests/ps-parse.sh "${ALL[@]}" 2>&1)"
  rc=$?
  found=0
  while IFS= read -r l; do
    case "$l" in
      "FAIL "*) bad "${l#FAIL }" "a parse error (ps-parse.sh)" ;;
      "PS7-ONLY "*) bad "${l#PS7-ONLY }" "PowerShell 7 only (ps-parse.sh)" ;;
      *) continue ;;
    esac
    found=$((found + 1))
  done <<<"$out"
  if [ "$rc" -eq 0 ]; then
    ok "ps-parse.sh: every .ps1 parses, none needs PowerShell 7 (${#ALL[@]} files, PowerShell 7 under Colima)"
  elif [ "$rc" -ne 1 ] || [ "$found" -eq 0 ]; then
    bad "tests/ps-parse.sh gave no verdict (exit $rc)" "$(tail -1 <<<"$out")"
  fi
else
  echo "skip pwsh parse: PowerShell 7 is not installed (brew install --cask powershell) and docker does not answer on Colima (colima start, for tests/ps-parse.sh); dram receive parses every .ps1 on the PC"
fi

[ "$FAILS" -eq 0 ] || {
  echo "windows-units: $FAILS check(s) failed" >&2
  exit 1
}
echo "windows-units: all checks passed"
