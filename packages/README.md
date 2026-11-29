# packages

[Platforms](../docs/platforms/README.md) › [Arch Linux](../docs/platforms/README.md#arch-linux) › [Roles](../docs/platforms/arch/roles.md)

Every package list in the repo, one name per line: what each Arch [host](../docs/glossary.md#host) installs, and the Mac's Homebrew list.
Read it to add or remove a package, or to find which list gives a host a program.

| | |
|---|---|
| Needs | pacman; a reader such as `install/lib/roles.sh`; tested 2026-10 |
| Copy alone | yes: each list is plain text, one name per line, comments on their own lines |
| License | MIT |

A host's lists follow from its [roles](../docs/glossary.md#role) and its detected hardware, and `install/lib/roles.sh` is the only reader that decides which.
On a host, `dram apply` installs the Arch lists, and `dram update` never reads them.
Each name has a verdict in [the register](../docs/glossary.md#register), `packages/register.tsv`.

## What it needs

- pacman, to install a list: `grep -vE '^[[:space:]]*(#|$)' packages/base.txt | sudo pacman -S --needed -`.
- A row in `packages/register.tsv` for every name, which `bin/check.sh` §15 enforces ([decision 0013](../decisions/0013-software-rules-and-waivers.md)).
- Not needed: Nix, Home Manager or `dram` to read or install a list.

## Copy it alone

1. Copy the lists you want; keep one name per line, and comments on lines of their own: `bin/check.sh` §3 refuses an inline comment.
2. Replace `host-cabin.txt` with a list per machine of yours, named `host-<hostname>.txt`.
3. Install with the `pacman` line above, or source `install/lib/roles.sh` and call `host_package_files` to get the lists a host reads.

## How it is wired here

| List | Who reads it | What decides | Documented on |
|---|---|---|---|
| `base.txt` | `install/lib/roles.sh` | every host | [Roles](../docs/platforms/arch/roles.md) |
| `metal.txt` | `install/lib/roles.sh` | every host: the kernel, firmware and boot chain of its own hardware | [Roles](../docs/platforms/arch/roles.md) |
| `cpu-amd.txt`, `cpu-intel.txt` | `install/lib/roles.sh` | the detected CPU | [Roles](../docs/platforms/arch/roles.md#hardware-lists) |
| `gpu-amd.txt`, `gpu-intel.txt`, `gpu-nvidia.txt` | `install/lib/roles.sh`; bootstrap swaps in `nvidia-dkms` for a card older than Turing | the detected GPUs | [Roles](../docs/platforms/arch/roles.md#hardware-lists) |
| `laptop.txt` | `install/lib/roles.sh` | a battery | [Roles](../docs/platforms/arch/roles.md#hardware-lists) |
| `host-<host>.txt` | `install/lib/roles.sh` | the host's name | [Roles](../docs/platforms/arch/roles.md) |
| `roles/<role>.txt` | `install/lib/roles.sh`; `modules/options.nix` builds the allowed roles from the file names | the host's roles line | [roles/README.md](roles/README.md) |
| `flatpak/<role>.txt` | `system/flatpak-setup.sh` | the host's roles | [flatpak/README.md](flatpak/README.md) |
| [`uv/re-lab.txt`](uv/README.md), `ghidra-extensions.tsv` | `re-lab-tools`, per user | the re-lab role | [Toolchain](../docs/toolchain/README.md) |
| `register.tsv` | `bin/check-register.py`, `dram apply` | a verdict for every name in every list | [Register](../docs/security/software-supply/register.md) |
| `brew/Brewfile` | `bin/mac-brew.sh` and `brew bundle` on the Mac, `bin/check-register.py` | lodge, the Mac | [brew/README.md](brew/README.md) |

`bin/check.sh` §3 lints the Arch lists: no inline comments, no duplicates, no AUR name in a repo list.
It warns when a declared name is installed on no host, or when a host's explicit package is in no list it reads, using the host's last harvest in `inventory/<host>/packages/`.
With `CHECK_PKGDB=1` every name must also resolve in core, extra, multilib or `[dram]`.

## License

MIT, Patrick Jordan.
