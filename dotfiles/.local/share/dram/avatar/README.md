# avatar

[Design](../../../../../docs/design/README.md) › [Iconography](../../../../../docs/design/iconography/README.md) › [The seal](../README.md)

The "pj" seal at 12 sizes, the account picture.
`bin/gen-avatar.sh` writes every image here, and nothing is edited by hand.

## Contents

| File | What it holds |
|---|---|
| `pj-1080.png` | the master |
| `pj-<size>.png` | the master's reductions: 32, 40, 48, 64, 96, 192, 208, 240, 424, 448 and 512 px |

## How it is wired here

`pj-512.png` is the size for `~/.face` on Arch; no module or script installs it.
The other sizes are the ones Windows kept for an account picture, while the seal was cabin-win's.
How the seal is drawn, and how to render your own: [Account picture](../README.md).
