# build

[Platforms](../../docs/platforms/README.md) › [Windows](../../docs/platforms/windows/README.md) › [Renderer](../../docs/platforms/windows/renderer.md)

The committed render of each Windows PC, one folder per host file in `windows/hosts/`.
`bin/render-windows.sh <host>` writes `<host>/`, so neither the Mac nor the PC needs Nix to read a build.

## Contents

| Path | What it holds |
|---|---|
| `<host>/<phase>-<scope>.winget` | the winget configuration documents, one for each phase and scope (machine or user) that has units |
| `<host>/undo/` | the undo documents: each registry value of a phase put back as Windows ships it, for `dram forget` |
| `<host>/manifest.json` | what the converge runs, in order, and every file the PC stages, each with its source and sha256 |
| `<host>/inputs.json` | every repo file the render read, with its sha256, and the folders it read whole |
| `<host>/wsl/` | for a PC with the wsl role: the clone's files, rendered from its host file |

## How it is wired here

Never edit a file under `<host>/`: `bin/render-windows.sh` deletes each file it did not render, so a host's folder takes no README.
This page sits above the host folders, and each tool that lists this folder takes only its folders.
`bin/check.sh` §19 runs `bin/render-windows.sh --check`, which hashes each file of `inputs.json` again without Nix, and holds each file under `<host>/` to ASCII.
`nix flake check` compares each build with a fresh render, and `bin/push-windows.sh` stages a build for `dram.ps1` on the PC.
