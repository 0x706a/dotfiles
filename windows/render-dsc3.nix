{ lib, w, docs, sortUnits, active, sources, phases, scopes, scope, depsIn }:

# A host's documents in DSC 3's form (windows.schema = "0.3"; decisions/0020,
# docs/platforms/windows/renderer.md#dsc-v3): the units windows/lower.nix made, in the documents
# windows/render.nix groups them into, written as DSC 3's configuration document for winget's
# dscv3 processor. Each 0.2 resource has its native counterpart:
#
#   PSDscResources/Registry             Microsoft.Windows/Registry: keyPath, valueName, valueData
#                                       typed by the value's type, _exist
#   PSDscResources/Script               Microsoft.DSC.Transitional/WindowsPowerShellScript: the
#                                       same three calls of units\<id>.ps1, in Windows PowerShell 5.1
#   Microsoft.WinGet.DSC/WinGetPackage  Microsoft.WinGet/Package: id, source, and version when
#                                       pinned; never useLatest, so present at any version, as before
#
# The unit id is the instance's name, so winget's output and dram doctor name a unit as before;
# dependsOn names a unit of the same document, by id, as winget's own export does. render.nix
# passes what it already computed and takes `texts` back. bin/render-windows.sh --schema 0.3
# --out <dir> renders a host this way beside its committed build, and tests/windows-dsc3.sh holds
# the two together unit by unit and validates this form against DSC's schema
# (tests/schemas/dsc/).
let
  # windows/render.nix's emitter, with integers: block YAML in which every string is a JSON
  # string; a map's keys in its _order, then by name
  keys = m: let o = lib.filter (k: m ? ${k}) (m._order or [ ]); in o ++ lib.subtractLists o (lib.attrNames (removeAttrs m [ "_order" ]));
  scalar = x:
    if builtins.isString x then builtins.toJSON x
    else if builtins.isBool x then lib.boolToString x
    else if builtins.isInt x then toString x
    else throw "windows/render-dsc3.nix: no YAML for ${builtins.toJSON x}";
  node = i: x: if builtins.isAttrs x then lib.concatMap (k: entry i k x.${k}) (keys x) else lib.concatMap (item i) x;
  entry = i: k: x: if builtins.isAttrs x || builtins.isList x then [ "${i}${k}:" ] ++ node "${i}  " x else [ "${i}${k}: ${scalar x}" ];
  item = i: x:
    if builtins.isAttrs x then let ls = node "${i}  " x; in [ "${i}- ${lib.removePrefix "${i}  " (lib.head ls)}" ] ++ lib.tail ls
    else [ "${i}- ${scalar x}" ];

  types = {
    "PSDscResources/Registry" = "Microsoft.Windows/Registry";
    "PSDscResources/Script" = "Microsoft.DSC.Transitional/WindowsPowerShellScript";
    "Microsoft.WinGet.DSC/WinGetPackage" = "Microsoft.WinGet/Package";
  };

  # a registry value's data as the resource types it: a Dword or Qword an unsigned integer in
  # decimal (the render stops on anything else; a Qword no larger than Nix's integers), a String
  # or ExpandString as declared. A MultiString or Binary value has no form here yet: its data is
  # one string, and no unit declares one.
  unsigned = u: digits: max:
    let d = u.settings.ValueData; in
    if builtins.match "0|[1-9][0-9]*" d != null && (lib.stringLength d < digits || (lib.stringLength d == digits && d <= max))
    then builtins.fromJSON d
    else throw "windows/render-dsc3.nix: ${u.id}: a ${u.settings.ValueType}'s data must be an unsigned integer up to ${max}, not ${builtins.toJSON d}";
  valueData = u:
    let t = u.settings.ValueType; in
    if t == "Dword" then { DWord = unsigned u 10 "4294967295"; }
    else if t == "Qword" then { QWord = unsigned u 19 "9223372036854775807"; }
    else if t == "String" || t == "ExpandString" then { ${t} = u.settings.ValueData; }
    else throw "windows/render-dsc3.nix: ${u.id}: no DSC v3 form for a ${t} value yet";

  properties = u:
    let s = u.settings; in
    if u.resource == "PSDscResources/Registry" then {
      _order = [ "keyPath" "valueName" "valueData" "_exist" ];
      keyPath = s.Key;
      valueName = s.ValueName;
      valueData = valueData u;
      _exist = true;
    }
    else if u.resource == "PSDscResources/Script" then {
      _order = [ "getScript" "testScript" "setScript" ];
      getScript = s.GetScript;
      testScript = s.TestScript;
      setScript = s.SetScript;
    }
    else if u.resource == "Microsoft.WinGet.DSC/WinGetPackage" then
      { _order = [ "id" "source" "version" ]; inherit (s) id source; } // lib.optionalAttrs (s ? version) { inherit (s) version; }
    else throw "windows/render-dsc3.nix: ${u.id}: no DSC v3 resource for ${u.resource}";

  unit = u: {
    _order = [ "type" "name" "dependsOn" "metadata" "properties" ];
    type = types.${u.resource};
    name = u.id;
    metadata = { _order = [ "description" "winget" ]; inherit (u) description; }
      // lib.optionalAttrs u.elevated { winget = { securityContext = "elevated"; }; };
    properties = properties u;
  } // lib.optionalAttrs (depsIn u != [ ]) { dependsOn = depsIn u; };

  docText = name:
    let
      us = sortUnits docs.${name};
      u0 = lib.head us;
    in
    lib.concatStringsSep "\n" ([
      "# yaml-language-server: $schema=https://aka.ms/configuration-dsc-schema/0.3"
      "#"
      "# windows/build/${w.host}/${name} - rendered by bin/render-windows.sh from"
      "# windows/hosts/${w.host}.nix and what it names; edit those, never this (decisions/0020)."
      "# Phase ${u0.phase}, ${phases.${u0.phase}}; scope ${scope u0}: ${scopes.${scope u0}}."
      "# Schema 0.3, DSC 3's document: winget's dscv3 processor runs it (windows/render-dsc3.nix)."
      "# dram.ps1 (or converge.ps1) applies the documents in manifest.json's order, from build\\:"
      "#   winget configure -f C:\\ProgramData\\dram\\build\\${name} --accept-configuration-agreements --disable-interactivity"
      "$schema: \"https://raw.githubusercontent.com/PowerShell/DSC/main/schemas/2023/08/config/document.json\""
      "metadata:"
      "  winget:"
      "    processor:"
      "      identifier: \"dscv3\""
      "resources:"
    ] ++ lib.concatMap
      (r: [ "  # --- ${r} (${sources r}) ---" ] ++ lib.concatMap (u: item "  " (unit u)) (lib.filter (u: u.role == r) us))
      (lib.filter (r: lib.any (u: u.role == r) us) active)) + "\n";
in
{
  texts = lib.genAttrs (lib.attrNames docs) docText;
}
