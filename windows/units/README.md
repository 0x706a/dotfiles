# units

[Platforms](../../docs/platforms/README.md) › [Windows](../../docs/platforms/windows/README.md) › [Renderer](../../docs/platforms/windows/renderer.md)

The PowerShell of each Script unit, one file per unit, in Windows PowerShell 5.1 and ASCII only.
A role or host file declares the unit by its id, and the documents hold only data: each unit's code is its file here.

## Contents

Each `<id>.ps1` takes `-Mode Get`, `Test` or `Set`, and `Clear` when the unit has an inverse, which `dram forget` runs.
Its functions are `Get-DramUnit`, `Test-DramUnit` (one bool), `Set-DramUnit` and, with an inverse, `Clear-DramUnit`, then a `switch ($Mode)` that calls them.
What each unit does is in its header comment and in the page of its branch: `docs/map.tsv` places each file.

## How it is wired here

The file name is the unit's id everywhere: the id in the role or host file, the unit in the rendered documents, `C:\ProgramData\dram\units\<id>.ps1` on the PC, and the key that `dram rollback` and `dram forget` match units by.
An id never changes once a PC has applied it: to `dram rollback -Apply` and `dram forget`, a renamed file reads as one unit removed and another added.

| Reader | What it reads |
|---|---|
| `windows/lower.nix` | `units/<id>.ps1` for each Script unit a host plays; the render refuses a unit without its file |
| `tests/windows-units.sh` | every `*.ps1` here: ASCII, no PowerShell 7 syntax, the shape above, and a role or host file that names the id (`bin/check.sh` §19) |
| `bin/forget-host.sh --windows` | the ids only one host file names, which go with that host |

Every `*.ps1` here is a render input, so an edit to one makes each build stale until `bin/render-windows.sh` renders it again; this README is not one.
