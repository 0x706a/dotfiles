# System hooks

[Platforms](../../README.md) › [Arch Linux](../README.md) › System hooks

What `dram apply` changes on a host beside its packages, and the timers and pacman hooks that run between updates.
Read it when `dram doctor` names a file, unit or hook that drifted, or to know what a [hook](../../glossary.md) will do before `dram apply` asks.
`dram apply` installs a host's packages, then [converges](../../glossary.md) the rest of the system layer from three tables in `system/`.
`apply-hooks.tsv` lists the idempotent scripts each role runs, `files.tsv` the repo files copied verbatim into `/etc`, and `units.tsv` the system units each role needs enabled.
`system/maintenance.sh` is the hook every host runs: pacman's upkeep, its timers and its own pacman hooks.
Nothing on a host updates unattended; the timers only trim the cache, rank mirrors and scan for CVEs.

| | |
|---|---|
| Code | `system/apply-hooks.tsv`, `system/files.tsv`, `system/units.tsv`, `system/maintenance.sh`, `system/pacman-hooks/50-pkglist.hook`, `system/pacman-hooks/70-proton-pass-sandbox.hook`, `system/pacman-contrib.conf`, `system/reflector.conf`, `system/reflector-tolerant.conf` |
| Runs on | every Arch host |
| Needs | pacman-contrib, reflector, arch-audit, rebuild-detector, all in `packages/base.txt` |
| Decided in | [decision 0008](../../../decisions/0008-system-layer-converge.md) |

## How it works

### Role hooks

Each row of `system/apply-hooks.tsv` names a role, a script, a mode, when it runs, and a note `dram apply` prints.
Rows run from top to bottom, and `dram apply --dry-run` passes `--dry-run` to every script.

| Column | Values |
|---|---|
| role | a role, `base` (every host), or `a,b` for a row that needs both |
| mode | `auto` runs on every apply, unasked with `--yes`; `ask` runs only after a yes at the terminal, never with `--yes` alone |
| when | `pre` runs before the package install, `post` after it |

The `ask` rows are the ones where a mistake costs remote access or a boot: the firewall, the Secure Boot keys, the disk unlock, the boot chain, the builder.
The hooks these pages cover:

| Hook | Role | Mode | What it does |
|---|---|---|---|
| `system/maintenance.sh` | base | auto | the pacman upkeep below |
| `system/snapshots-setup.sh` | base | auto | snapper, the snapshot pacman hooks, a boot entry per snapshot ([Boot chain](boot-chain.md#snapshots)) |
| `system/uki-presets.sh` | base | auto | a UKI for every installed kernel |
| `system/disks-setup.sh` | base | auto | the SATA disks by label into fstab, `nofail`; with `local-backup`, btrbk's pool mounts and files ([Disks](disks.md)) |
| `system/boot-screens-setup.sh` | desktop | ask | rEFInd, the splash, the greeter, one Hyprland session ([Boot chain](boot-chain.md)) |

The firewall, Secure Boot, TPM2 and YubiKey rows are [Security](../../security/README.md)'s; the `[dram]` repo, Flatpak, builder and role setup rows are [Toolchain](../../toolchain/README.md)'s.

### Files in `/etc`

`system/files.tsv` maps each repo file to its target, the role that takes it, and the hook that writes it.
The hook writes a file only when its content differs and keeps the previous one once as `<file>.bak-<stamp>`.
`dram doctor` compares every target with its source and names the hook to run again.
Files a hook builds from a template (`reflector.conf`, the `pacman.conf` options, the ly and rEFInd configs) are not on the table: their hooks own the comparison.

### Units

`system/units.tsv` lists the system units a host must have enabled, by role.
`dram apply` enables the missing ones, timers with `--now`, and `dram doctor` reports drift.
Its role column also takes `!role` (every host without it) and several conditions joined by `,` that must all hold: `college,!desktop` is a host with college and without the desktop role.
Units whose state depends on something else stay with their script.
NetworkManager must stop networkd and iwd in the same step, iwd runs only with a Wi-Fi device, and Docker is a role a host opts into.
User units belong to Home Manager.

### `maintenance.sh`

| Piece | Where it goes | Effect |
|---|---|---|
| pacman-contrib, reflector, arch-audit, rebuild-detector | installed with `pacman -S --needed` when missing | the tools below |
| `system/pacman-hooks/50-pkglist.hook` | `/etc/pacman.d/hooks/` | after every transaction, `pacman -Qqe` and `-Qqm` into `/var/lib/pacman/pkglist.txt` and `aurlist.txt` |
| `system/pacman-hooks/70-proton-pass-sandbox.hook` | `/etc/pacman.d/hooks/` | after each `proton-pass-bin` install, removes the setuid bit from its `chrome-sandbox`: unprivileged user namespaces sandbox Electron on Arch |
| rebuild-detector's own hook | shipped by the package | `checkrebuild` after every transaction; checked, not copied |
| `system/pacman-contrib.conf` | `/etc/conf.d/pacman-contrib` | the weekly `paccache.timer` keeps two versions of each package, for an offline downgrade |
| `system/reflector.conf` | `/etc/xdg/reflector/reflector.conf` | the weekly `reflector.timer` writes the ten newest https mirrors in `MAINT_COUNTRY`, sorted by rate |
| `system/reflector-tolerant.conf` | a drop-in for `reflector.service` | a failed refresh keeps the current mirror list: archlinux.org, the mirror-status source, is unreachable from my LAN |
| `/etc/pacman.conf` | single options, by `sed` | `Color`, `VerbosePkgLists`, `ParallelDownloads = 10`, and the `NoExtract` line that keeps a second Hyprland session out of the greeter; a `.bak-<stamp>` before the first edit |
| timers | enabled `--now` | `paccache.timer`, `reflector.timer`, `arch-audit.timer`, and `smartd.service` on the stock `DEVICESCAN` config; `archlinux-keyring-wkd-sync.timer` is only checked |
| arch-audit's drop-in | `/etc/systemd/system/arch-audit.service.d/10-dram.conf` | `SuccessExitStatus=1`: arch-audit exits 1 whenever any installed package has an open CVE, which is a report, not a failure |
| `system/v4l2loopback.conf`, `v4l2loopback-load.conf` | `/etc/modprobe.d/`, `/etc/modules-load.d/` | only where `v4l2loopback-dkms` is installed: the OBS virtual camera's module options, loaded at boot |
| services | enabled | `iwd` only with a Wi-Fi device (`MAINT_IWD=1` forces it), `bluetooth` when bluez is installed; the WireGuard client config is reported, never created |
| `system/limits-hyprland.conf` | `/etc/security/limits.d/20-hyprland.conf` | `rtprio 99` and `nice -10` for the login user, so Hyprland gets the real-time scheduling it asks for at every start; it applies at the next login |

The script exits 1 when a step it attempted failed, and the other steps still run.
Reports about the host's state, such as no Wi-Fi device, no WireGuard config or a swapped-out package still installed, stay `[!]` lines and leave the exit status at 0.

### How an update flows

`dram update` is the only command that upgrades:

```text
plan (target, refusal over edits, record) ─ sudo once ─ keyring (only if behind) ─ paccache -rk2
  ─ pacman -Syu ─ flatpak update ─ pacdiff -o ─ orphans? ─ reboot?
  ─ checkout of the channel target ─ dram switch ─ dram doctor --brief
```

The checkout moves only after `pacman -Syu` has gone through, so a refused upgrade leaves the dotfiles and `dram` as they were; a run that stops at any step leaves `~/.local/state/dram/last-update-failed` ([chapter 11](../../records/handbook/11-troubleshooting.md#a-dram-update-that-stopped)).

Between updates the timers trim the cache, rank mirrors and write the CVE report to the journal, and the pacman hooks keep the package lists and the rebuild list current.
The Waybar badge shows the pending count from `checkupdates`, which covers `[dram]`, cached for 30 minutes.
What `dram update` and `dram doctor` do line by line is on [the dram page](../../operations/dram/README.md).

## Use it

```sh
dram apply --dry-run                                          # the plan: packages, files, units, hooks
dram apply                                                    # converge; ask hooks wait for a yes
sudo bash ~/git/dotfiles/system/maintenance.sh --dry-run      # one hook on its own: every change it would make
MAINT_COUNTRY="Germany" sudo -E bash system/maintenance.sh    # another mirror country (default United States)
dram doctor                                                   # drift: files, units, timers, hooks
```

## When it breaks

| Symptom | Check | Fix |
|---|---|---|
| `dram doctor` names a file under `/etc` that differs | the file's row in `system/files.tsv` names its hook | run that hook again, or `dram apply` |
| a unit is not enabled | its row in `system/units.tsv` | `dram apply` |
| `arch-audit.service` shows failed | `systemctl cat arch-audit.service` has no `10-dram.conf` drop-in | `sudo bash system/maintenance.sh` |
| bootstrap warns that `maintenance.sh` reported problems | the `[x]` lines in its output | run it again after the first `dram update` |
| two Hyprland sessions in the greeter | `grep NoExtract /etc/pacman.conf` | `sudo bash system/maintenance.sh`, or `system/boot-screens-setup.sh` |

## Limits

- `maintenance.sh` still writes its own files instead of reading them from `files.tsv`: it already converges, and rewriting it untested on a host was the larger risk.
- `dram apply` never upgrades and refuses to run on a half-synced system; `dram update` runs `pacman -Syu` first.
- Undeclared packages are reported, not removed, until `dram apply --prune` and a typed hostname.
