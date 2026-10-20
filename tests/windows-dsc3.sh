#!/usr/bin/env bash
# usage: windows-dsc3.sh [HOST] [--dir DIR]
#
# A Windows host's documents in DSC 3's form (windows.schema "0.3", windows/render-dsc3.nix),
# proven on the Mac before the host switches (decisions/0020,
# docs/platforms/windows/renderer.md#dsc-v3). By hand, with Colima running (or Nix, on Arch):
# the render's seconds (minutes when the container fetches nixpkgs again), then about one; ruby
# and python3 with no package beyond them. Three steps:
#   1. bin/render-windows.sh --schema 0.3 --out <temp dir> HOST (default cabin-win): the v3
#      render beside the committed build, which stays as it is
#   2. bin/winget-diff.rb --build HOST --v3 <temp dir>/HOST: the same units, ids, registry keys
#      and values, script calls and package ids as the committed 0.2 build, each in the
#      document of the same name - 0 differences
#   3. tests/schemas/dsc/ checked against its schemas.pin; then every document ASCII and YAML
#      (ruby's psych), valid against DSC's configuration document schema there, each unit's
#      properties against its resource's schema, winget's metadata (the dscv3 processor, a
#      securityContext winget knows), every name unique, every dependsOn inside its document,
#      and each document's units those manifest.json lists for it. A name or dependsOn that
#      is a unit id with dashes is outside the schema's instanceName pattern (letters, digits
#      and spaces) and is counted in a note, not failed: winget's processor takes it (winget's
#      own export writes winget_glzr-io.zebar), and dram doctor reads the unit by it.
#
#   --dir DIR   no render: DIR/HOST holds one already (bin/render-windows.sh --schema 0.3 --out DIR)
#   -h, --help  this text
#
# exit: 0 proven · 1 a failed render, a difference or an invalid document · 2 bad usage
# see: windows/render-dsc3.nix, tests/schemas/dsc/schemas.pin, tests/README.md

usage() {
  sed -n '2s/^# \{0,1\}//p' "$0" >&2
  exit 2
}
HOST="" DIR=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dir)
      [ $# -ge 2 ] && [ -n "$2" ] || usage
      DIR="$2"
      shift
      ;;
    -h | --help)
      sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    -* | "") usage ;;
    *)
      [ -z "$HOST" ] || usage
      HOST="$1"
      ;;
  esac
  shift
done
HOST="${HOST:-cabin-win}"
# a relative DIR is the caller's, read before the cd below
case "$DIR" in "" | /*) ;; *) DIR="$PWD/$DIR" ;; esac

set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO" || exit 1
FAILS=0
ok() { echo "ok   $1"; }
bad() {
  echo "FAIL $1${2:+ — $2}"
  FAILS=$((FAILS + 1))
}
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT

# --- 1. the render, beside the committed build ----------------------------------------------------
if [ -z "$DIR" ]; then
  if out="$(bash bin/render-windows.sh --schema 0.3 --out "$T/render" "$HOST" 2>&1)"; then
    ok "bin/render-windows.sh --schema 0.3: $HOST rendered beside windows/build/$HOST"
  else
    bad "bin/render-windows.sh --schema 0.3 --out <temp dir> $HOST" "$(tail -3 <<<"$out" | tr '\n' ' ')"
    exit 1
  fi
  DIR="$T/render"
fi
V3="$DIR/$HOST"
[ -f "$V3/manifest.json" ] || {
  bad "$V3 holds no manifest.json: no render of $HOST"
  exit 1
}

# --- 2. unit for unit against the committed 0.2 build ---------------------------------------------
if out="$(ruby bin/winget-diff.rb --build "$HOST" --v3 "$V3" 2>&1)"; then
  ok "bin/winget-diff.rb --build $HOST --v3: $(head -1 <<<"$out"); 0 differences"
else
  bad "bin/winget-diff.rb --build $HOST --v3 $V3" "$(grep -m5 '^DIFF\|winget-diff:\|difference' <<<"$out" | tr '\n' ' ')"
fi

# --- 3. the documents against DSC's schemas -------------------------------------------------------
mkdir -p "$T/json"
if ! out="$(ruby -ryaml -rjson -e '
  dir, json = ARGV
  JSON.parse(File.read(File.join(dir, "manifest.json")))["documents"].each do |d|
    File.write(File.join(json, d["file"] + ".json"), JSON.generate(YAML.safe_load(File.read(File.join(dir, d["file"])))))
  end' "$V3" "$T/json" 2>&1)"; then
  bad "a document is not YAML" "$(head -1 <<<"$out")"
  exit 1
fi
python3 - tests/schemas/dsc "$V3" "$T/json" <<'EOF' || FAILS=$((FAILS + 1))
import hashlib, json, os, re, sys
from urllib.parse import urljoin

SCHEMAS, V3, JSONS = sys.argv[1:4]
fails = 0


def ok(m):
    print("ok   " + m)


def bad(m, why=""):
    global fails
    print("FAIL " + m + (" — " + why if why else ""))
    fails += 1


# -- the vendored files, each the sha256 schemas.pin names, and nothing it does not name
pins = {}
for line in open(os.path.join(SCHEMAS, "schemas.pin"), encoding="ascii"):
    if line.strip() and not line.startswith("#"):
        path, _url, sha = line.split()
        pins[path] = sha
for d, _, fs in os.walk(SCHEMAS):
    for f in fs:
        p = os.path.relpath(os.path.join(d, f), SCHEMAS).replace(os.sep, "/")
        if p != "schemas.pin" and p not in pins:
            bad("tests/schemas/dsc/%s is not in schemas.pin" % p)
for p, sha in sorted(pins.items()):
    f = os.path.join(SCHEMAS, p)
    if not os.path.isfile(f):
        bad("tests/schemas/dsc/%s, in schemas.pin, is gone" % p)
    elif hashlib.sha256(open(f, "rb").read()).hexdigest() != sha:
        bad("tests/schemas/dsc/%s: its sha256 is not schemas.pin's" % p)
if fails:
    sys.exit(1)
ok("tests/schemas/dsc: %d files, each the sha256 schemas.pin names" % len(pins))


def load(p):
    return json.load(open(os.path.join(SCHEMAS, p), encoding="utf-8"))


REG = {}
for p in pins:
    if p.startswith(("config/", "definitions/")):
        s = load(p)
        REG[s["$id"]] = s
DOC_ID = "https://raw.githubusercontent.com/PowerShell/DSC/main/schemas/2023/08/config/document.json"

# Microsoft.Windows/Registry 1.0.0 prints its schema only when run (`registry schema`); this is the
# shape of the Rust type it is made from, lib/dsc-lib-registry/src/config.rs at DSC v3.2.3:
# deny_unknown_fields, keyPath required, valueData one externally tagged value (DWord a u32,
# QWord a u64, Binary bytes), and the hives get_hive_from_path in lib.rs accepts
REGISTRY = {
    "type": "object",
    "required": ["keyPath"],
    "additionalProperties": False,
    "properties": {
        "keyPath": {"type": "string", "pattern": r"^(HKCC|HKEY_CURRENT_CONFIG|HKCU|HKEY_CURRENT_USER|HKCR|HKEY_CLASSES_ROOT|HKLM|HKEY_LOCAL_MACHINE|HKU|HKEY_USERS)(\\.*)?$"},
        "valueName": {"type": "string"},
        "valueData": {"oneOf": [
            {"type": "object", "required": [k], "additionalProperties": False, "properties": {k: v}}
            for k, v in [
                ("String", {"type": "string"}),
                ("ExpandString", {"type": "string"}),
                ("Binary", {"type": "array", "items": {"type": "integer", "minimum": 0, "maximum": 255}}),
                ("DWord", {"type": "integer", "minimum": 0, "maximum": 4294967295}),
                ("MultiString", {"type": "array", "items": {"type": "string"}}),
                ("QWord", {"type": "integer", "minimum": 0, "maximum": 18446744073709551615}),
            ]] + [{"type": "string", "enum": ["None"]}]},
        "_exist": {"type": "boolean"},
        "_metadata": {"type": "object"},
    },
}
RESOURCES = {
    "Microsoft.Windows/Registry": REGISTRY,
    "Microsoft.DSC.Transitional/WindowsPowerShellScript": load("resources/winpsscript.dsc.resource.json")["schema"]["embedded"],
    "Microsoft.WinGet/Package": load("resources/microsoft.winget.package.json"),
}

# -- a JSON Schema evaluator for the keywords these files use (draft 2020-12 and 07 agree on them);
# a keyword it does not know stops the test rather than pass unread
NOTES = {"$schema", "$id", "$comment", "title", "description", "default", "format", "examples", "readOnly", "writeOnly", "deprecated", "$defs", "definitions"}
READ = {"$ref", "type", "enum", "const", "required", "properties", "additionalProperties", "patternProperties", "items", "minItems", "maxItems",
        "uniqueItems", "pattern", "minLength", "maxLength", "minimum", "maximum", "allOf", "anyOf", "oneOf", "not", "if", "then", "else"}


def kind(x):
    if x is None:
        return "null"
    if isinstance(x, bool):
        return "boolean"
    if isinstance(x, int):
        return "integer"
    if isinstance(x, float):
        return "number"
    if isinstance(x, str):
        return "string"
    return "array" if isinstance(x, list) else "object" if isinstance(x, dict) else type(x).__name__


def same(a, b):
    ka, kb = kind(a), kind(b)
    if {ka, kb} <= {"integer", "number"}:
        return a == b
    if ka != kb:
        return False
    if ka == "array":
        return len(a) == len(b) and all(same(x, y) for x, y in zip(a, b))
    if ka == "object":
        return a.keys() == b.keys() and all(same(a[k], b[k]) for k in a)
    return a == b


def errors(x, s, base, path="", out=None):
    out = [] if out is None else out
    if s is True:
        return out
    if s is False:
        out.append((path, "false", "nothing may stand here", x))
        return out
    unread = set(s) - NOTES - READ
    if unread:
        sys.exit("FAIL schema keyword(s) %s in %s: not read by this test" % (", ".join(sorted(unread)), base))
    base = s.get("$id", base)
    if "$ref" in s:
        uri = urljoin(base, s["$ref"])
        if uri not in REG:
            sys.exit("FAIL $ref %s in %s: not in tests/schemas/dsc" % (s["$ref"], base))
        errors(x, REG[uri], uri, path, out)
    if "type" in s:
        ts = s["type"] if isinstance(s["type"], list) else [s["type"]]
        if not any(kind(x) == t or (t == "number" and kind(x) == "integer") for t in ts):
            out.append((path, "type", "%s %s, not %s" % ("an" if kind(x)[0] in "aeiou" else "a", kind(x), " or ".join(ts)), x))
            return out
    if "enum" in s and not any(same(x, e) for e in s["enum"]):
        out.append((path, "enum", "%s is none of %s" % (json.dumps(x), json.dumps(s["enum"])), x))
    if "const" in s and not same(x, s["const"]):
        out.append((path, "const", "%s is not %s" % (json.dumps(x), json.dumps(s["const"])), x))
    if isinstance(x, dict):
        for k in s.get("required", []):
            if k not in x:
                out.append((path, "required", "no %s" % k, x))
        for k, v in x.items():
            sub, seen = "%s/%s" % (path, k), False
            if k in s.get("properties", {}):
                errors(v, s["properties"][k], base, sub, out)
                seen = True
            for p, ps in s.get("patternProperties", {}).items():
                if re.search(p, k, re.A):
                    errors(v, ps, base, sub, out)
                    seen = True
            if not seen and "additionalProperties" in s:
                if s["additionalProperties"] is False:
                    out.append((sub, "additionalProperties", "%s is no property here" % k, v))
                else:
                    errors(v, s["additionalProperties"], base, sub, out)
    if isinstance(x, list):
        for i, v in enumerate(x):
            if "items" in s:
                errors(v, s["items"], base, "%s/%d" % (path, i), out)
        if len(x) < s.get("minItems", 0) or len(x) > s.get("maxItems", len(x)):
            out.append((path, "minItems", "%d items" % len(x), x))
        if s.get("uniqueItems") and any(same(x[i], x[j]) for i in range(len(x)) for j in range(i)):
            out.append((path, "uniqueItems", "an item twice", x))
    if isinstance(x, str):
        if "pattern" in s and not re.search(s["pattern"], x, re.A):
            out.append((path, "pattern", "%s does not match %s" % (json.dumps(x), s["pattern"]), x))
        if len(x) < s.get("minLength", 0) or len(x) > s.get("maxLength", len(x)):
            out.append((path, "minLength", "%s is too short or too long" % json.dumps(x), x))
    if kind(x) in ("integer", "number"):
        if ("minimum" in s and x < s["minimum"]) or ("maximum" in s and x > s["maximum"]):
            out.append((path, "minimum", "%s is out of range" % x, x))
    for sub in s.get("allOf", []):
        errors(x, sub, base, path, out)
    if "anyOf" in s and all(errors(x, sub, base, path) for sub in s["anyOf"]):
        out.append((path, "anyOf", "matches none of %d schemas" % len(s["anyOf"]), x))
    if "oneOf" in s:
        n = sum(1 for sub in s["oneOf"] if not errors(x, sub, base, path))
        if n != 1:
            out.append((path, "oneOf", "matches %d of %d schemas, not one" % (n, len(s["oneOf"])), x))
    if "not" in s and not errors(x, s["not"], base, path):
        out.append((path, "not", "matches the schema it must not", x))
    if "if" in s:
        branch = "then" if not errors(x, s["if"], base, path) else "else"
        if branch in s:
            errors(x, s[branch], base, path, out)
    return out


# -- the documents
manifest = json.load(open(os.path.join(V3, "manifest.json"), encoding="utf-8"))
UNIT_ID = re.compile(r"[a-z0-9]+(-[a-z0-9]+)*")
CONTEXTS = ("current", "elevated", "restricted")
names, units, dashed = {}, 0, 0
for d in manifest["documents"]:
    name = d["file"]
    raw = open(os.path.join(V3, name), "rb").read()
    if any(b > 127 for b in raw):
        bad("%s: a non-ASCII byte" % name)
    doc = json.load(open(os.path.join(JSONS, name + ".json"), encoding="utf-8"))
    errs = errors(doc, REG[DOC_ID], DOC_ID)
    # a unit id with dashes as a name, or as a dependsOn: outside instanceName's pattern, and
    # what winget's processor takes
    named = [e for e in errs if e[1] == "pattern" and isinstance(e[3], str) and UNIT_ID.fullmatch(e[3])
             and re.fullmatch(r"/resources/\d+/(name|dependsOn/\d+)", e[0])]
    dashed += len(named)
    for e in errs:
        if e not in named:
            bad("%s%s: %s" % (name, e[0], e[2]))
    if (doc.get("metadata", {}).get("winget", {}).get("processor", {}) or {}).get("identifier") != "dscv3":
        bad("%s: metadata.winget.processor.identifier is not dscv3" % name)
    here = [r.get("name") for r in doc.get("resources", [])]
    if here != d["units"]:
        bad("%s: its units are not the ones manifest.json lists for it" % name)
    for i, r in enumerate(doc.get("resources", [])):
        at = "%s/resources/%d (%s)" % (name, i, r.get("name"))
        units += 1
        if r.get("name") in names:
            bad("%s: the name is %s's too" % (at, names[r.get("name")]))
        names[r.get("name")] = name
        schema = RESOURCES.get(r.get("type"))
        if schema is None:
            bad("%s: no schema here for %s" % (at, r.get("type")))
        else:
            for e in errors(r.get("properties", {}), schema, r.get("type"), "/properties"):
                bad("%s%s: %s" % (at, e[0], e[2]))
        meta = r.get("metadata", {})
        if not isinstance(meta.get("description", ""), str):
            bad("%s: metadata.description is not a string" % at)
        ctx = (meta.get("winget") or {}).get("securityContext", "current")
        if ctx not in CONTEXTS:
            bad("%s: securityContext %r is none of %s" % (at, ctx, ", ".join(CONTEXTS)))
        for dep in r.get("dependsOn", []):
            if dep not in here:
                bad("%s: dependsOn %s, which is not in %s" % (at, dep, name))
if not fails:
    ok("%d documents, %d units: DSC's document schema (2023/08), each unit's resource schema, winget's metadata, one name each"
       % (len(manifest["documents"]), units))
print("note %d names or dependsOn are unit ids with dashes, outside the schema's instanceName pattern (letters, digits, spaces):"
      " winget's processor takes them" % dashed)
sys.exit(1 if fails else 0)
EOF

if [ "$FAILS" -eq 0 ]; then
  echo "windows-dsc3.sh: $HOST's documents in DSC 3's form hold the committed build's units and are valid"
  exit 0
fi
echo "windows-dsc3.sh: $FAILS check(s) failed"
exit 1
