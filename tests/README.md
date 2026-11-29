# tests

[Operations](../docs/operations/README.md) › [Quality](../docs/operations/quality/README.md) › Tests

The tests behind the tiers T0 to T4: static checks anywhere, real packages in a container, installs in a VM on the Mac, a rollback drill, and smoke tests on the machines.
`bin/check.sh` runs the T0 tests on each change, and the rest run by hand.

| | |
|---|---|
| Needs | bash and python3 for T0; Colima with an amd64 Arch container for T1; QEMU, edk2's OVMF and swtpm for T2 and T3; tested on the Mac in 2026-10 |
| Copy alone | no: each test drives this repo's scripts; the VM harness of `install-vm.sh` and `install-vm-auto.sh` is the part worth borrowing |
| License | MIT |

## The tiers

| Tier | Proves | Where |
|---|---|---|
| T0 | the static checks: `bin/check.sh` with shellcheck and shfmt, the T0 tests against stand-ins in a temp directory, and `nix flake check` for each host | any machine with bash; Nix in a container on the Mac |
| T1 | real packages: each Arch host's declared set resolves in one transaction against today's repos and a stand-in `[dram]`, and the hooks work against Arch's own files | a throwaway amd64 Arch container: under Colima on the Mac, and `archlinux:base` in the daily canary |
| T2 | a whole install: the pinned ISO, `install/arch-install.sh` unattended, the first boot with checks over ssh; T2-SB adds Secure Boot, and T2b runs `install/bootstrap.sh` on the result | QEMU on the Mac |
| T3 | the rollback drill: a package installed, its snapshot's boot entry booted, the system rolled back to it | the same VM |
| T4 | smoke tests on hardware: Gaming Mode on NVIDIA, a game, each emulator with an owned dump, OBS into the recorder, Windows booting with Secure Boot on | the machines themselves |

A VM cannot show Gaming Mode on NVIDIA or an emulator's speed, which is what T4 is for.

## What it needs

| Tier | Needs |
|---|---|
| T0 | bash, git and python3; bsdtar and curl for `windows-push.sh`; ruby for `windows-units.sh` (its YAML check, as `bin/winget-diff.rb`), and for its parse step PowerShell 7 if present, else docker answering on Colima for `ps-parse.sh` (the image `nixos/nix:latest`; the network once per nixpkgs revision, to build PowerShell into the volume `dram-nix-cache`); no network otherwise and no root |
| T1 | Colima and the docker CLI on the Mac, the image `archlinux:latest` (or `archlinux:base`) for `linux/amd64`; pacman's download sandbox does not run under Rosetta or in a CI container, so the T1 tests turn it off inside the container; the network, for the mirror |
| T2, T3 | Homebrew's QEMU (x86_64 under TCG on Apple silicon), the Secure Boot build of edk2's OVMF, swtpm, python3's `http.server`; the ISO that `install/get-iso.sh` fetches and checks against `install/iso.pin`; room under `~/vm-bench`, capped at 150 GB |
| `windows-vm.sh` | cabin's KVM, with qemu, edk2-ovmf, swtpm and mtools from the `sysadmin` role, openssh, and a Windows 11 ISO; `--converge` also needs a clean checkout with a current render, what the push needs (git, scp, curl, bsdtar), and 127.0.0.1:2222 free |
| `windows-dsc3.sh` | what `bin/render-windows.sh` needs (Colima and the `nixos/nix` image on the Mac, or Nix), ruby and python3; no Python package, no network beyond the render's |

## Copy it alone

The tests are not built to leave this repo: each one drives a script from it.
The VM harness is the part to borrow.
`install-vm.sh` boots the stock Arch ISO in QEMU with the kernel parameter `script=http://10.0.2.2:8000/vm-auto.sh`, and serves `install-vm-auto.sh` under that name and a tarball of the repo with python3's `http.server`.
The ISO runs it, and it runs the installer unattended and logs each line to the serial console.
To reuse it, copy both files, then replace the installer call in `install-vm-auto.sh` and the checks at the end of `install-vm.sh`.

## How it is wired here

- `bin/check.sh` runs the T0 tests: §12 `pkgdeps-offline.py`, §13 `dram-checkpoint.sh`, `dram-update.sh` and `dram-apply.sh`, §15 `register-waivers.sh`, §16 `gaming-switch.sh`, §17 `rec-websocket.py`, §18 `yubikey-offline.sh`, §19 `windows-push.sh` and `windows-units.sh` (with `ps-parse.sh` when `pwsh` is absent), §20 `case-display.py`, §25 `push-bundle.sh`.
- `.github/workflows/canary.yml` runs `host-packages-container.sh` every day in GitHub Actions, beside `bin/check-pkgdeps.py`, and opens an issue when either fails.
- The VM tests install with the preset `install/presets/vm-test.env`: one disk, no LUKS, a small system pool, a serial console, sshd on.
- [`fixtures/`](fixtures/README.md) holds a small render for `windows-push.sh`: a manifest in the renderer's shape and three winget documents; the test fills in the sha256 values.
- [`schemas/dsc/`](schemas/README.md) holds DSC's configuration document schema and the resources' schemas that `windows-dsc3.sh` validates against, each file's source and sha256 in `schemas.pin`.
  They are Microsoft's, MIT, as `REUSE.toml` records.
  `windows-dsc3.sh` renders, so it runs by hand, not from `bin/check.sh`, until a host's committed build is in DSC 3's form.
- The later tests leave the T2 disk unwritten: `bootstrap-vm.sh`, `rollback-vm.sh` and `gaming-vm.sh` work on a copy or an overlay.

## Files

| Test | Tier | Covers | Runs |
|---|---|---|---|
| `pkgdeps-offline.py` | T0 | `bin/check-pkgdeps.py`: alpm's version rules against pacman's own vercmp cases (and pacman's `vercmp` where it is installed), then the check on recipes and sync databases built in a temp directory, the Hyprland pin of 2026-10-28 and 10-29 among them; the stand-in PKGBUILDs of `--stubs` | `bin/check.sh` §12 |
| `dram-checkpoint.sh` | T0 | `dram update`'s checkpoint search: counted from the switched build, so a run that failed after its checkout still passes through the checkpoint (`dotfiles/.local/bin/dram`, sourced) | `bin/check.sh` §13 |
| `dram-update.sh` | T0 | `dram update` against stand-ins for sudo, pacman, home-manager and the rest: a refused `pacman -Syu` leaves the checkout, the build record and the switched build as they were and leaves `last-update-failed`; the next run checks out and switches after pacman and clears it; a failed switch and uncommitted edits are recorded; the doctor's view of the record; `--check`'s `blocked:` line; the doctor's Hyprland plugin check | `bin/check.sh` §13 |
| `dram-apply.sh` | T0 | what `dram apply` plans from: no plan when `bin/pkgs.sh list --install` fails, `--prune` refused on an empty `[dram]` set, a missing `system/*.tsv` table stops the plan and the doctor warns; `bin/pkgs.sh list`'s exit for an empty set and a missing manifest | `bin/check.sh` §13 |
| `register-waivers.sh` | T0 | the waiver dates of `bin/check-register.py` against a register of its own, with `--today`: a warning with the date from 30 days before, still in date on the day, a failure from the day after | `bin/check.sh` §15 |
| `gaming-switch.sh` | T0 | Gaming Mode's session names and one-shot autologin (`pkgbuilds/dram-gaming-mode`, `system/ly-setup.sh`) | `bin/check.sh` §16 |
| `rec-websocket.py` | T0 | `rec` against a mock obs-websocket server | `bin/check.sh` §17 |
| `yubikey-offline.sh` | T0 | `system/yubikey-setup.sh` on copies of the PAM files, `secrets-bootstrap.sh --register-yubikey`, `bin/yubikey.sh`'s refusals | `bin/check.sh` §18 |
| `windows-push.sh` | T0 | `bin/push-windows.sh`, `bin/win.sh`, `install/windows/apply-windows.sh`, `install/lib/windows-stage.sh` and `install/lib/windows-host.sh` against a stand-in ssh, scp and Windows | `bin/check.sh` §19 |
| `windows-units.sh` | T0 | the Windows PowerShell read off its text: ASCII, no BOM or CR, no PowerShell 7 syntax, each unit's shape (`-Mode`, one Get/Test/Set, a Clear exactly when its ValidateSet has `'Clear'`, the switch tail, a role or host naming it), `[switch]$DryRun` where a manifest passes `-DryRun`, the documents and undo documents YAML and the manifests JSON, the debloat page's Package and Program tables against `debloat.ps1`'s `$Appx` and `$Win32`; PowerShell's own parser over every `.ps1`: `pwsh` when installed, else `ps-parse.sh` under Colima | `bin/check.sh` §19 |
| `ps-parse.sh` | T0 | PowerShell 7's parser over any `.ps1` where `pwsh` is absent, in a `nixos/nix` container under Colima: parse errors, the syntax Windows PowerShell 5.1 lacks read off the AST and tokens (`??`, `?.`, the ternary, `&&` and `\|\|`, `clean {}`), and non-ASCII text without a byte-order mark | `windows-units.sh` when `pwsh` is absent; by hand on the Mac |
| `windows-dsc3.sh` | none | a host's documents in DSC 3's form (`windows/render-dsc3.nix`): rendered beside the build, the same units as the committed 0.2 build by `bin/winget-diff.rb --v3`, valid against DSC's configuration document schema and each resource's schema (`schemas/dsc/`) | by hand on the Mac, before a host switches to DSC 3 |
| `case-display.py` | T0 | the case display's frame encoder, USB calls and loop against fakes (`pkgbuilds/dram-case-display`) | `bin/check.sh` §20 |
| `push-bundle.sh` | T0 | what a push and the installer's clone carry: `install/lib/bundle.sh`, `bin/push-host.sh` against a stand-in ssh and `bin/serve-clone.sh --out`, in a repo with tags `master` does not reach; only `master` and its own tags travel, and a `--tags` bundle is refused | `bin/check.sh` §25 |
| `host-packages-container.sh` | T1 | each Arch host's declared set (what `dram apply` declares there) through `pacman -Sp` in one transaction, from an empty package database, against today's mirror and a stand-in `[dram]` that `bin/check-pkgdeps.py --stubs` and makepkg make from the recipes; `--list` prints the sets anywhere | daily in `.github/workflows/canary.yml`; by hand in the container |
| `yubikey-container.sh` | T1 | the YubiKey PAM line with real packages, the self-test, the initramfs with libfido2, `install/lib/luks.sh`, `harden.sh`'s sshd drop-in | by hand, in the container |
| `install-vm.sh`, `install-vm-auto.sh` | T2 | `install/arch-install.sh` unattended, then a boot with checks; `--bench` for cabin's two-disk preset | by hand on the Mac, tens of minutes |
| `bootstrap-vm.sh` | T2b | `install/bootstrap.sh` on a copy of the T2 disk, and what handbook chapter 1 promises after it | by hand on the Mac, an hour or more |
| `rollback-vm.sh` | T2-SB, T3 | Secure Boot enforcing with swtpm, snapshots with signed boot entries, a snapshot boot, the rollback | by hand on the Mac |
| `gaming-vm.sh` | T2 | a real switch from the desktop into Gaming Mode through ly and polkit | by hand on the Mac |
| `windows-vm.sh` | none | Windows 11 installed from `install/windows/autounattend.xml`, through the first logon with the stick's key and OpenSSH keys only, in a VM; `--converge` goes on: cabin-win's release pushed over the forwarded sshd with `bin/push-windows.sh --apply`, a restart, a second apply, and `dram doctor -Json` with no drift but the boot guard's and that of the units no PC converges alone (the WSL clone, the Jagex installer) | by hand on cabin, again after every new ISO |

## Run them

```sh
bash bin/check.sh                                     # each T0 test, on the Mac or a host
tests/windows-dsc3.sh                                 # cabin-win's documents in DSC 3's form, rendered and proven
tests/install-vm.sh                                   # T2: install, boot, check
tests/install-vm.sh --roles desktop --sys-gib 28      # the disk tests/bootstrap-vm.sh needs
tests/bootstrap-vm.sh                                 # T2b
tests/rollback-vm.sh                                  # T2-SB and T3, on a copy of the T2 disk
```

Each T1 test's header holds its `docker run` line: the container mounts the repo read-only at `/repo` and runs the test as root.

## License

MIT, Patrick Jordan.
