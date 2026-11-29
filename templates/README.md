# templates

[Toolchain](../docs/toolchain/README.md) › [Profiles](../docs/toolchain/README.md#profiles) › [Office](../docs/toolchain/profiles/office.md)

Starting points: files a command copies out of the repo once, after which the copy is the user's own and this repo never touches it again.
Read it to see what `office-init` creates on a [host](../docs/glossary.md#host) with the office [role](../docs/glossary.md#role), or to change what a new copy starts with.

## Contents

| Folder | Copied by | Into |
|---|---|---|
| [`office/`](office/README.md) | `office-init`, on a host with the office role | `~/documents/vault` and `~/documents/finance`, each its own git repo |

## How it is wired here

`office-init` copies each folder under `office/` whole with `cp -R`, so a file added there becomes a file of the user's new repo.
`office/vault/README.md` is part of the vault that is copied; `office/README.md` documents both folders and stays here.
