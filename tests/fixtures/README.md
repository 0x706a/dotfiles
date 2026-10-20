# fixtures

[Operations](../../docs/operations/README.md) › [Quality](../../docs/operations/quality/README.md) › [Tests](../README.md)

A small Windows render that `tests/windows-push.sh` stages and pushes to a stand-in PC.
It is written by hand in the renderer's shape, and it is not a copy of a committed build: the test copies it into a throwaway repo and fills in each sha256 there.

## Contents

| File | What it holds |
|---|---|
| `cabin-win/manifest.json` | a manifest for cabin-win with the desktop and gaming roles: three documents, the scripts with their flags, and the files they stage, each with its source and a sha256 the test fills in |
| `cabin-win/10-machine.winget`, `cabin-win/30-machine.winget`, `cabin-win/30-user.winget` | the three documents the manifest names |
| `cabin-win/undo/10-machine.winget` | one undo document, so the push carries `build\undo\` |

## How it is wired here

`tests/windows-push.sh` reads the manifest by name and copies `cabin-win/*.winget` and `cabin-win/undo/*.winget` into the throwaway repo's `windows/build/cabin-win/`.
`tests/windows-units.sh` parses every `*/*.json` here as JSON.
A source the manifest names must exist in this repo, because the test copies each one from here.
Both tests run in `bin/check.sh` §19.
