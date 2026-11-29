# tests

[Operations](../docs/operations/README.md) › [Quality](../docs/operations/quality/README.md) › Tests

The tests behind the [tiers T0 to T4](../docs/glossary.md#tiers): static checks anywhere, real packages in a container, installs in a VM, a rollback drill, and smoke tests on the machines.
Read it before running a test by hand, or to borrow the VM harness.

| | |
|---|---|
| Needs | bash and python3 for T0; Colima with an amd64 Arch container for T1; QEMU, edk2's OVMF, swtpm and expect for T2 and T3, on the Mac or on cabin; for the upgrade rehearsal, cabin's KVM and `/srv/dram`; tested on the Mac in 2026-10, the KVM path and the rehearsal written on 2026-11-28 and not yet run |
| Copy alone | no: each test drives this repo's scripts; the VM harness of `install-vm.sh` and `install-vm-auto.sh` is the part worth borrowing |
| License | MIT |

`bin/check.sh` runs the T0 tests on each run, and the rest run by hand.
On cabin the VMs run under KVM, with hardware virtualization; on the Mac they run under TCG, QEMU's slower software emulation.
On cabin, [the rehearsal](../docs/glossary.md#rehearsal) runs an upgrade on a replica of a host before the host meets it.

## The tiers

| Tier | Proves | Where |
|---|---|---|
| T0 | the static checks: `bin/check.sh` with shellcheck and shfmt, the T0 tests against stand-ins in a temp directory, and `nix flake check` for each host | any machine with bash; Nix in a container on the Mac |
| T1 | real packages: each Arch host's declared set resolves in one transaction against today's repos and a stand-in `[dram]`, and the hooks work against Arch's own files | a throwaway amd64 Arch container: under Colima on the Mac, and `archlinux:base` in the daily canary |
| T2 | a whole install: the pinned ISO, `install/arch-install.sh` unattended, the first boot with checks over ssh; T2-SB adds Secure Boot, and T2b runs `install/bootstrap.sh` on the result | QEMU: under KVM on cabin, under TCG on the Mac (`lib/vm-host.sh` chooses) |
| T3 | the rollback drill: a package installed, its snapshot's boot entry booted, the system rolled back to it | the same VM |
| Rehearsal | today's upgrade before a host meets it: a replica of the host's record from the Arch Linux Archive and the real `[dram]` packages, then the keyring and `pacman -Syu` as `dram update` runs them, a boot, and checks against the boot before | KVM on cabin, before a risky update |
| T4 | smoke tests on hardware: Gaming Mode on NVIDIA, a game, each emulator with an owned dump, OBS into the recorder | the machines themselves |

A VM cannot show Gaming Mode on NVIDIA or an emulator's speed, which is what T4 is for.
The rehearsal proves packages and boot, not the desktop: its guest has no NVIDIA card, and neither gamescope nor Hyprland runs in it.

## What it needs

| Tier | Needs |
|---|---|
| T0 | bash, git and python3; no network and no root |
| T1 | Colima and the docker CLI on the Mac, the image `archlinux:latest` (or `archlinux:base`) for `linux/amd64`; pacman's download sandbox does not run under Rosetta or in a CI container, so the T1 tests turn it off inside the container; the network, for the mirror |
| T2, T3 | on the Mac, Homebrew's QEMU (x86_64 under TCG on Apple silicon), its edk2 firmware with the Secure Boot build, swtpm, and the expect macOS ships; on cabin, a `/dev/kvm` this user can open, the `sysadmin` role's qemu-base, edk2-ovmf and swtpm, and expect from the same role ; on both, python3's `http.server`, the ISO that `install/get-iso.sh` fetches and checks against `install/iso.pin`, and room under VM_DIR: `~/vm-bench` on the Mac, capped at 150 GB, and `/data/vm/bench` on cabin, which must be the user's (`sudo install -d -o pj /data/vm/bench`); `DRAM_VM_DIR` moves it |
| `upgrade-rehearsal.sh` | cabin: what T2 needs there but expect, plus openssh, curl, bsdtar, GNU tar and `timeout`, python3 3.14 (it reads `[dram]`'s zstd database), `/srv/dram` (`DRAM_REPO_DIR`), the Arch Linux Archive and the mirrors reachable from cabin, 127.0.0.1:2225 and 127.0.0.1:8003 free, and 50 GiB under `/data/vm/bench/rehearsal`; no root; `--dry-run` needs only python3 3.14 and the network, on the Mac too |

## Copy it alone

The tests are not built to leave this repo: each one drives a script from it.
The VM harness is the part to borrow.
`install-vm.sh` boots the stock Arch ISO in QEMU with the kernel parameter `script=http://10.0.2.2:8000/vm-auto.sh`, and serves `install-vm-auto.sh` under that name and a tarball of the repo with python3's `http.server`.
The ISO runs it, and it runs the installer unattended and logs each line to the serial console.
To reuse it, copy both files, then replace the installer call in `install-vm-auto.sh` and the checks at the end of `install-vm.sh`.

## How it is wired here

- `bin/check.sh` runs the T0 tests: §12 `pkgdeps-offline.py`, §13 `dram-checkpoint.sh`, `dram-update.sh`, `dram-apply.sh` and `sata-disks.sh`, §14 `theme-switch.sh`, §15 `register-waivers.sh`, §16 `gaming-switch.sh`, §17 `rec-websocket.py`, §18 `yubikey-offline.sh`, §20 `case-display.py`, §25 `push-bundle.sh`.
- `.github/workflows/canary.yml` runs `host-packages-container.sh` every day in GitHub Actions, beside `bin/check-pkgdeps.py`, and opens an issue when either fails.
- The VM tests install with the preset `install/presets/vm-test.env`: one disk, no LUKS, a small system pool, a serial console, sshd on.
- The later tests leave the T2 disk unwritten: `bootstrap-vm.sh`, `rollback-vm.sh` and `gaming-vm.sh` work on a copy or an overlay.
- `lib/vm-host.sh` is sourced by the VM tests, so they choose once: KVM with `-cpu host`, 8 vCPUs and twice the memory where `/dev/kvm` opens, TCG as before elsewhere; the firmware paths of Homebrew or of Arch's edk2-ovmf; VM_DIR.
  Each test takes `--accel tcg|kvm` and prints the choice on its first line.
- `upgrade-rehearsal.sh` keeps one replica per host under `VM_DIR/rehearsal/<host>-<day>`, made once for the record and the Archive day, and runs each rehearsal on an overlay of it.
  Its package side, what the record holds against an Archive day and against today's repos, is `lib/rehearsal-plan.py`, which reads the sync databases without pacman; inside the VM, `upgrade-rehearsal-guest.sh` runs each step as root.

## Files

| Test | Tier | Covers | Runs |
|---|---|---|---|
| `pkgdeps-offline.py` | T0 | `bin/check-pkgdeps.py`: alpm's version rules against pacman's own vercmp cases (and pacman's `vercmp` where it is installed), then the check on recipes and sync databases built in a temp directory, the Hyprland pin of 2026-10-28 and 10-29 among them; the stand-in PKGBUILDs of `--stubs` | `bin/check.sh` §12 |
| `dram-checkpoint.sh` | T0 | `dram update`'s checkpoint search: counted from the switched build, so a run that failed after its checkout still passes through the checkpoint (`dotfiles/.local/bin/dram`, sourced) | `bin/check.sh` §13 |
| `dram-update.sh` | T0 | `dram update` against stand-ins for sudo, pacman, home-manager and the rest: a refused `pacman -Syu` leaves the checkout, the build record and the switched build as they were and leaves `last-update-failed`; the next run checks out and switches after pacman and clears it; a failed switch and uncommitted edits are recorded; the doctor's view of the record; `--check`'s `blocked:` line; the running Hyprland's reload after a checkout that changed `dotfiles/.config/hypr/`, and none in performance mode or in a session not on the Lua config; the doctor's Hyprland plugin check | `bin/check.sh` §13 |
| `sata-disks.sh` | T0 | cabin's SATA disks against stand-ins: `system/disks-setup.sh` writes its marked fstab lines into a copy of cabin's harvested fstab and keeps every other line, changes nothing the second time, replaces its own stale line in place, keeps an absent disk's line, leaves a hand-written line and a doubled label alone, writes nothing `findmnt --verify` rejects, and installs btrbk's files only with the `local-backup` role; `system/sata-disk.sh`'s dry run and each of its refusals; the doctor's backup section on stale, missing and full backups | `bin/check.sh` §13 |
| `dram-apply.sh` | T0 | what `dram apply` plans from: no plan when `bin/pkgs.sh list --install` fails, `--prune` refused on an empty `[dram]` set, a missing `system/*.tsv` table stops the plan and the doctor warns; `bin/pkgs.sh list`'s exit for an empty set and a missing manifest | `bin/check.sh` §13 |
| `theme-switch.sh` | T0 | `dram-theme`'s terminal half in a throwaway home with stand-ins for the desktop's commands: `current`, bat, btop's keys and theme link, yazi's flavor lines, edits in place; on the Mac under Apple's bash 3.2 and BSD sed, with no GTK folder and the list for no name | `bin/check.sh` §14 |
| `register-waivers.sh` | T0 | the waiver dates of `bin/check-register.py` against a register of its own, with `--today`: a warning with the date from 30 days before, still in date on the day, a failure from the day after | `bin/check.sh` §15 |
| `gaming-switch.sh` | T0 | Gaming Mode's session names and one-shot autologin (`pkgbuilds/dram-gaming-mode`, `system/ly-setup.sh`) | `bin/check.sh` §16 |
| `rec-websocket.py` | T0 | `rec` against a mock obs-websocket server | `bin/check.sh` §17 |
| `yubikey-offline.sh` | T0 | `system/yubikey-setup.sh` on copies of the PAM files, `secrets-bootstrap.sh --register-yubikey`, `bin/yubikey.sh`'s refusals | `bin/check.sh` §18 |
| `case-display.py` | T0 | the case display's frame encoder, USB calls and loop against fakes (`pkgbuilds/dram-case-display`) | `bin/check.sh` §20 |
| `push-bundle.sh` | T0 | what a push and the installer's clone carry: `install/lib/bundle.sh`, `bin/push-host.sh` against a stand-in ssh and `bin/serve-clone.sh --out`, in a repo with tags `master` does not reach; only `master` and its own tags travel, and a `--tags` bundle is refused | `bin/check.sh` §25 |
| `host-packages-container.sh` | T1 | each Arch host's declared set (what `dram apply` declares there) through `pacman -Sp` in one transaction, from an empty package database, against today's mirror and a stand-in `[dram]` that `bin/check-pkgdeps.py --stubs` and makepkg make from the recipes; `--list` prints the sets anywhere | daily in `.github/workflows/canary.yml`; by hand in the container |
| `yubikey-container.sh` | T1 | the YubiKey PAM line with real packages, the self-test, the initramfs with libfido2, `install/lib/luks.sh`, `harden.sh`'s sshd drop-in | by hand, in the container |
| `install-vm.sh`, `install-vm-auto.sh` | T2 | `install/arch-install.sh` unattended, then a boot with checks; `--bench` for cabin's two-disk preset | by hand: 7.5 min under TCG on the Mac (2026-10-11), minutes under KVM on cabin |
| `bootstrap-vm.sh` | T2b | `install/bootstrap.sh` on a copy of the T2 disk, and what handbook chapter 1 promises after it | by hand: about 22 min under TCG on the Mac, less under KVM |
| `rollback-vm.sh` | T2-SB, T3 | Secure Boot enforcing with swtpm, snapshots with signed boot entries, a snapshot boot, the rollback | by hand: 9.6 min under TCG on the Mac, less under KVM |
| `gaming-vm.sh` | T2 | a real switch from the desktop into Gaming Mode through ly and polkit | by hand: 3.7 min under TCG on the Mac; on cabin with `/srv/dram` as its PKGDIR |
| `upgrade-rehearsal.sh`, `upgrade-rehearsal-guest.sh` | Rehearsal | a host's record (`inventory/<host>/packages/versions.lock`) replayed from the Archive day it matches, through `install/arch-install.sh`, then today's keyring step and `pacman -Syu` with the real `[dram]`, a reboot, and the checks: multi-user reached, linux's kernel booted, each kernel's UKI newer than the kernel, Secure Boot as before, `sbctl verify`, `pacman -Qk`, `pacman -Dk` and the failed units against the boot before; the verdict resolves, blocks or breaks boot | by hand on cabin, before a risky update: the replica once in 15 to 40 min, each rehearsal 10 to 20 min (estimates) |
| `lib/vm-host.sh` | none | the accelerator, firmware, VM_DIR and sizes the VM tests share | sourced by the VM tests |
| `lib/rehearsal-plan.py` | none | the Archive day a record matches, what the replica installs from where, what today's `pacman -Syu` would move, and what moved | `upgrade-rehearsal.sh` |

## Run them

```sh
bash bin/check.sh                                     # each T0 test, on the Mac or a host
tests/install-vm.sh                                   # T2: install, boot, check
tests/install-vm.sh --roles desktop --sys-gib 28      # the disk tests/bootstrap-vm.sh needs
tests/bootstrap-vm.sh                                 # T2b
tests/rollback-vm.sh                                  # T2-SB and T3, on a copy of the T2 disk
```

On cabin the same VM tests run under KVM, in `/data/vm/bench`, and the rehearsal runs there:

```sh
tests/install-vm.sh                                   # T2 under KVM; its first line names the accelerator
tests/rollback-vm.sh                                  # T2-SB and T3
tests/gaming-vm.sh /srv/dram                          # Gaming Mode, with the [dram] packages as built
tests/upgrade-rehearsal.sh --dry-run                  # cabin's record: the Archive day, the replica's plan, what would move
tests/upgrade-rehearsal.sh                            # the replica (once), today's upgrade on it, a boot, the verdict
tests/upgrade-rehearsal.sh --host lantern --keep      # lantern's record; its disk kept for a look
```

The rehearsal's last screen is its verdict, and its exit says the same: 0 the upgrade resolves and boots with every check clean, 3 it resolves and boots with a check or a pacman hook failed, 4 it blocks, with pacman's reason, 5 it breaks boot, 1 no verdict.
A replica stays until the record or the day changes; `rm -rf /data/vm/bench/rehearsal/<host>-<day>` makes the next run build it again.

Each T1 test's header holds its `docker run` line: the container mounts the repo read-only at `/repo` and runs the test as root.

## License

MIT, Patrick Jordan.
