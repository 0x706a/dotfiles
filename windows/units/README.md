# units

[Platforms](../../docs/platforms/README.md) › [Windows](../../docs/platforms/windows/README.md) › [Renderer](../../docs/platforms/windows/renderer.md)

The PowerShell of each Script unit, one file per unit, in Windows PowerShell 5.1 and ASCII only.
A role or host file declares the unit by its id, and the documents hold only data: each unit's code is its file here.

## Contents

Each `<id>.ps1` takes `-Mode Get`, `Test` or `Set`, and `Clear` when the unit has an inverse, which `dram forget` runs.
Its functions are `Get-DramUnit`, `Test-DramUnit` (one bool), `Set-DramUnit` and, with an inverse, `Clear-DramUnit`, then a `switch ($Mode)` that calls them.
What each unit does is in its header comment and in the page of its branch: `docs/map.tsv` places each file, and `python3 bin/check-docs.py map --list` prints where each one lands.
The `windows/units/` row places a new unit with the units until a row of its own names its branch, so `bin/check.sh` §22 never finds one unmapped.

## How it is wired here

The file name is the unit's id everywhere: the id in the role or host file, the unit in the rendered documents, `C:\ProgramData\dram\units\<id>.ps1` on the PC, and the key that `dram rollback` and `dram forget` match units by.
An id never changes once a PC has applied it: to `dram rollback -Apply` and `dram forget`, a renamed file reads as one unit removed and another added.

| Reader | What it reads |
|---|---|
| `windows/lower.nix` | `units/<id>.ps1` for each Script unit a host plays; the render refuses a unit without its file |
| `tests/windows-units.sh` | every `*.ps1` here: ASCII, no PowerShell 7 syntax, the shape above, and a role or host file that names the id (`bin/check.sh` §19) |
| `bin/forget-host.sh --windows` | the ids only one host file names, which go with that host |

Every `*.ps1` here is a render input, so an edit to one makes each build stale until `bin/render-windows.sh` renders it again; this README is not one.

## Adding a unit

1. Write `<id>.ps1` from a neighbour of the same kind: the header comment, the `param` line with its ValidateSet, the functions and the `switch ($Mode)`, in Windows PowerShell 5.1 and ASCII only.
2. Declare the id in the role or host file that plays it: `script.<id> = { description = "..."; elevated = true; };` inside `windows.role.<role>` in `windows/roles/<role>.nix`, or inside `windows.role.host-<host>` in `windows/hosts/<host>.nix`.
   `windows.role.<name>.script` in `windows/options.nix` holds the fields: `elevated = true` puts the unit in a machine document, `false` in pj's.
3. `git add` the file: the render reads tracked files only.
4. Run `bin/render-windows.sh`, then `bash bin/check.sh`: §19 runs `tests/windows-units.sh`, which fails a unit that no role or host file names.
5. Commit the unit with the builds, and push it with `bin/push-windows.sh <host> --apply`.

`phase`, `package`, `dependsOn` and the inverse are on [the renderer's page](../../docs/platforms/windows/renderer.md#change-something-render-push).
