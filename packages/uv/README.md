# uv

[Toolchain](../../docs/toolchain/README.md) › [Profiles](../../docs/toolchain/profiles/README.md) › [Re-lab](../../docs/toolchain/profiles/re-lab.md)

Python tools a role installs per user with `uv tool install`, each in its own environment, for the tools pacman does not carry.
One list per role, one `name==version` per line, with comments on lines of their own.

## Contents

| File | Role | Tools |
|---|---|---|
| `re-lab.txt` | re-lab | frida-tools, angr |

## How it is wired here

`re-lab-tools`, run as the user on a host with the re-lab role, reads `re-lab.txt` by name and installs each line that `uv tool list` does not already show at that version.
`bin/check-register.py` reads every `*.txt` here, so each name needs a verdict in `packages/register.tsv` (`bin/check.sh` §15).
A list for another role does nothing until a script reads it by name.
