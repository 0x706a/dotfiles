# avatar

[Design](../../../../../docs/design/README.md) › [Iconography](../../../../../docs/design/iconography/README.md) › [The seal](../README.md)

The "pj" seal at 12 sizes, the account picture of each Windows PC with the desktop role.
`bin/gen-avatar.sh` writes every image here, and nothing is edited by hand.

## Contents

| File | What it holds |
|---|---|
| `pj-1080.png` | the master, which Windows keeps as its largest size |
| `pj-<size>.png` | the master's reductions: 32, 40, 48, 64, 96, 192, 208, 240, 424, 448 and 512 px |

## How it is wired here

`windows/roles/desktop.nix` stages the folder whole to `C:\ProgramData\dram\avatar\`, and `install/windows/dram-windows/account-picture.ps1` reads the 11 sizes Windows keeps by name.
`pj-512.png` is the size for `~/.face` on Arch; no module or script installs it.
A new or changed image makes each Windows build stale until `bin/render-windows.sh` renders it again; this README is never staged and is no render input.
How the seal is drawn, and how to render your own: [Account picture](../README.md).
