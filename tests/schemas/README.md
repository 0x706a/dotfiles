# schemas

[Operations](../../docs/operations/README.md) › [Quality](../../docs/operations/quality/README.md) › [Tests](../README.md)

The JSON schemas `tests/windows-dsc3.sh` validates a Windows host's documents against, kept here so the test needs no network.
Each file in `dsc/` is Microsoft's, as published or as winget printed it, and `dsc/schemas.pin` names its source and its sha256.

## Contents

| Path | What it holds |
|---|---|
| `dsc/schemas.pin` | one line per file: its path under `dsc/`, the URL it came from, its sha256 |
| `dsc/config/`, `dsc/definitions/` | DSC's configuration document schema and the four definitions its `$ref`s need, from PowerShell/DSC at commit 45958c3 (2023-09-29), the last commit to touch `schemas/2023/08` |
| `dsc/resources/` | the resources' own schemas at the versions cabin-win runs: the WindowsPowerShellScript resource's manifest from DSC 3.2.3, and what `winget dscv3 package --schema` printed from winget 1.29.380 |

## How it is wired here

`tests/windows-dsc3.sh` refuses a file under `dsc/` that `schemas.pin` does not name, and a file whose sha256 is not the pinned one, so `dsc/` takes no other file, this README included.
The files are Microsoft's, under the MIT license (`REUSE.toml`); `schemas.pin` and this page are mine.

To bump the schemas:

1. Pick the new commit or version, and fetch each file with `curl -L <url>`.
2. Write each file's line in `dsc/schemas.pin` again with its new URL and the output of `shasum -a 256`.
3. Run `tests/windows-dsc3.sh` and read what it reports.
