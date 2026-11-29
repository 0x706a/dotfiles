# lib

[Platforms](../../docs/platforms/README.md) › [Arch Linux](../../docs/platforms/arch/README.md) › [Install](../../docs/platforms/arch/install.md)

The bash libraries the installer, `dram`, the system scripts and the Mac's tools share, so each question has one answer.
Each one is sourced, not run, and defines functions.

| | |
|---|---|
| Needs | bash 3.2 or later; `detect.sh` reads `/proc`, `/sys` and lspci; `luks.sh` needs cryptsetup and systemd-cryptenroll; `windows-stage.sh` needs python3, curl and bsdtar; tested 2026-10 |
| Copy alone | yes: each library on its own, except `windows-host.sh`, which sources `roles.sh` beside it |
| License | MIT |

## What it needs

- `detect.sh`: lspci (pciutils) for the GPUs, and the kernel's `/proc` and `/sys`.
- `roles.sh`: host files with a one-line `roles = [ "…" ];`, and a `packages/` tree laid out as this repo's.
- `luks.sh`: cryptsetup and systemd-cryptenroll, root, a LUKS2 volume.
- `windows-host.sh`: `roles.sh` in the same folder, and host files with one `address = "…"` line.
- `windows-stage.sh`: python3, curl, bsdtar, and `sha256sum` or `shasum`.
- `bundle.sh`: git.
- Not needed: Nix, Home Manager or `dram`.

## Copy it alone

1. Copy the library you want, and `roles.sh` with `windows-host.sh`.
2. Source it from your script: `. ./detect.sh`.
3. Call its functions: `bash -c '. install/lib/detect.sh && detect_report'` prints what this machine is.

## How it is wired here

`dram` sources `detect.sh` and `roles.sh` from the host's checkout, so their paths are part of every host's `dram`.

| File | What it answers | Sourced by |
|---|---|---|
| `detect.sh` | the CPU, the GPUs, metal or WSL, laptop or desktop, the boot mode, the root device | `install/arch-install.sh`, `install/bootstrap.sh`, `dram`, `system/maintenance.sh` and other system scripts |
| `roles.sh` | a host's roles, the package lists it reads, its form, its address, the hosts with a role; the only reader of a host's roles ([decision 0009](../../decisions/0009-roles-and-host-shape.md)) | `install/arch-install.sh`, `install/bootstrap.sh`, `dram`, `bin/check.sh`, and the Mac's tools that walk the hosts |
| `luks.sh` | the tokens a LUKS2 volume holds, the `rd.luks.options=` they call for, the TPM2 keyslot's priority | `system/tpm2-enroll.sh`, `system/fido2-enroll.sh`; `tests/yubikey-offline.sh` drives it with a saved header |
| `windows-stage.sh` | a Windows build's files, staged as `C:\ProgramData\dram` holds them, each with the manifest's sha256 | `bin/push-windows.sh`, `install/windows/apply-windows.sh`, `bin/render-windows.sh` (for `fonts.lock`) |
| `windows-host.sh` | a Windows PC's address and user | `bin/push-windows.sh`, `bin/win.sh`, `bin/forget-host.sh` |
| `bundle.sh` | the git bundle a push or an installer carries: one branch and the tags merged into it, every other ref refused | `bin/push-host.sh`, `bin/serve-clone.sh` |

`tests/windows-push.sh` and `tests/yubikey-offline.sh` cover the Windows and LUKS libraries in `bin/check.sh` §19 and §18, and `tests/push-bundle.sh` covers `bundle.sh` in §25.

## License

MIT, Patrick Jordan.
