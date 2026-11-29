# udev

[Toolchain](../../docs/toolchain/README.md) › [Profiles](../../docs/toolchain/README.md#profiles) › [Re-lab](../../docs/toolchain/profiles/re-lab.md)

The udev rules this repo installs into `/etc/udev/rules.d/`, one file per role that needs one.

## Contents

| File | Role | What it does |
|---|---|---|
| `70-dram-re-lab.rules` | re-lab | gives the user at the machine access to the USB flash programmers, with `uaccess`, while logged in |

## How it is wired here

`system/re-lab-setup.sh` copies `70-dram-re-lab.rules` by name, so this README is never installed.
`system/files.tsv` lists it with its target, and `dram doctor` compares the installed copy with this one.
