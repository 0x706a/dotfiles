# 7. Packages and the `[dram]` repo

[Docs](../../README.md) › [Handbook](README.md) › Packages

How to add, update and remove a package without leaving a stray behind, and which of four sources it belongs to.
Use it to add an app to a role, to vendor or update a package in the `[dram]` repo ([glossary](../../glossary.md)), and to start that repo on a fresh builder.
The test at the end is mechanical: `dram doctor --supply` all `[ok]`, and `pacman -Qm` empty.

## Before you start

- A host past chapter 2 with `[dram]` enabled: `pacman -Sl dram | wc -l` prints the number of packages in `pkgbuilds/manifest.txt`.
  If it prints 0, see [Enabling `[dram]` on a host](#enabling-dram-on-a-host); on a fresh fleet, [`[dram]` from scratch](#dram-from-scratch).
- `dram pkgs --help` prints the `usage: pkgs.sh <check|update|build|publish|log|list|key>` block.
- For building: cabin, the host with the `builder` role, with `sudo bash system/dram-builder-setup.sh` done once and the signing key's fingerprint in `~/.config/dram/gpgkey`.
  Build at cabin's screen, or set `GPG_TTY` first: gpg asks for the key's passphrase in a window, and an unanswered one fails the build with `gpg: signing failed: Timeout`.
- For carrying packages to the other hosts: the Mac.

## The four sources and the rule

| Source | Owns | Declared in | Installed by |
|---|---|---|---|
| pacman, the official repos (`core`, `extra`, `multilib`) | anything that opens a window or touches GL, Vulkan or VA-API, daemons, kernel-adjacent tools, fonts packaged by Arch | `packages/*.txt` | `install/bootstrap.sh` phase 1, `dram apply` on the host, or `sudo pacman -S` by hand |
| `[dram]`, the repo this repo builds | each AUR-origin or vendor-binary package: VSCodium, Proton Pass, the Hyprland plugins, Gaming Mode's sessions, the emulators without an Arch or Flathub build, ImHex | `pkgbuilds/<name>/` plus one line in `pkgbuilds/manifest.txt`; a role file lists the ones only that role installs ([pkgbuilds](../../../pkgbuilds/README.md)) | `dram apply` the first time, `dram update` after; pacman sees `[dram]` as a normal signed repo, above `[core]` |
| Flatpak, Flathub only | vendor binaries that cannot be built and need no theming (Vesktop, LocalSend, Flatseal), and, for the emulation role, Flathub-verified emulators | `packages/flatpak/<role>.txt`, overrides in `dotfiles/.local/share/flatpak/overrides/<id>` | `sudo bash system/flatpak-setup.sh`; updated by `dram update` |
| Nix, the flake | CLI and TUI tools (`bat eza fd rg btop atuin starship …`, the homelab kit `kubectl talosctl sops age …`), the Letterpress fonts, and the dotfile wiring | `home.packages` in `modules/shell.nix`, `modules/dev.nix`, `modules/desktop.nix`, pinned by `flake.lock` | `dram switch` |

On Arch, a nixpkgs GUI program links against nixpkgs' own Mesa and cannot see the driver pacman installed.
**Never** put anything with a window or GL into `home.packages`: it cannot see the GPU driver.
A self-contained static CLI whose version is the same on both hosts goes to Nix; a daemon, a kernel-adjacent tool or anything with a window goes to pacman.
"AUR" means `[dram]`: no host builds from the AUR, and each package that came from it is vendored into `pkgbuilds/`.
Flatpak is the exception for a vendor binary nobody can build, from a Flathub-verified publisher, with the sandbox tightened in the override file.
`bash bin/check.sh` §3 warns about packages declared but installed nowhere, and about explicit packages no manifest declares; `inventory/<h>/packages/` is the evidence.

When in doubt, `type -a <cmd>` shows whether the binary on `$PATH` is `~/.nix-profile/bin/<cmd>` or `/usr/bin/<cmd>`, and `pacman -Qi <pkg>` shows `Packager : pj dram packages …` for a `[dram]` package and an Arch developer for an official one.

## `packages/*.txt`: which host reads which

One package name per line, own-line comments only (`# why`), no inline comments, one token per line.
`bash bin/check.sh` §3 fails on anything else, on a name in two repo lists, and on an AUR name in a repo list.

| File | Who installs it |
|---|---|
| `base.txt` | every host, headless or not: the userland |
| `metal.txt` | every host: the kernel and firmware, the boot chain, disks, power, Wi-Fi, disk health, snapshots, the firewall |
| `roles/<role>.txt` | each host whose `modules/hosts/<name>.nix` lists the [role](../../glossary.md) in `roles = [ … ]`, on one line; [packages/roles](../../../packages/roles/README.md) lists which host has which |
| `cpu-amd.txt`, `cpu-intel.txt` | cabin, lantern: the CPU microcode |
| `gpu-nvidia.txt`, `gpu-intel.txt`, `gpu-amd.txt` | cabin, lantern, no host today |
| `laptop.txt` | lantern: battery, lid, backlight |
| `host-<name>.txt` | the one host whose `/etc/hostname`, or `inventory/<name>/`, is `<name>`: what is about that box, not its vendors. Today `host-cabin.txt`: `linux-lts`, `linux-lts-headers` and `nvidia-open-lts` (cabin's second kernel, with its prebuilt NVIDIA module), and `dram-case-display` from `[dram]` (the temperature panel on its case, [its README](../../../pkgbuilds/dram-case-display/README.md)) |
| `roles/builder.txt` | the host with the builder role, cabin: `devtools`, `diffoscope`; `system/dram-builder-setup.sh` makes the chroot around them |

`install/lib/roles.sh` is the one reader for every caller.
`install/bootstrap.sh` detects CPU, GPU and form factor and picks the lists, then adds the host's roles from its host file, plus `host-<name>.txt` when one exists for `/etc/hostname`.
`dram apply` on the host does the same, adds the `[dram]` install set, shows the plan (missing packages, undeclared explicit ones, units to enable, `/etc` drift, register verdicts) and asks before installing.
`bash bin/check.sh` §3 derives the same per-host set when it compares the lists with `inventory/<host>/packages/explicit.txt`.
`dram update` upgrades what is installed and never reads the lists, so a new name needs `dram apply` or one explicit install.

## Adding or removing an official package

Use it to add an Arch package to a role, a hardware list or every host.
You need the Mac with a clean tree, and the hosts that read the list.

1. Add the name, with an own-line comment above it saying why.
   ```sh
   cd ~/git/dotfiles
   $EDITOR packages/roles/<role>.txt    # or base.txt (every host), or a hardware list
   ```
2. Give it a row in the register: `name<TAB>verdict<TAB>until<TAB>note`, its verdict on the three rules.
   ```sh
   $EDITOR packages/register.tsv
   ```
   A proprietary or Russia- or China-backed package needs a signed waiver first, and one of unknown origin an Origin ruling ([Register](../../security/software-supply/register.md)).
3. Check, including that the name exists in core, extra, multilib or `[dram]`.
   ```sh
   CHECK_PKGDB=1 bash bin/check.sh      # ends: all checks passed
   ```
   `bin/check-pkgnames.py` proves the name exists; it cannot tell a right name from a wrong package, such as extra's `cutter`.
4. Commit, and carry it to the hosts: a release (chapter 4 §8), or a push to a host on channel `main`.
   ```sh
   git commit -am "packages: <name>"
   bin/release.sh -m "<summary>"
   ```
5. On each host that reads the list, after `dram update` has checked the release out, install what is declared and missing.
   ```sh
   dram apply --dry-run
   dram apply
   ```
   Or install the one name: `sudo pacman -S --needed <name>`, where `--needed` makes a second run do nothing.

It worked when `dram apply --dry-run` prints `every declared package is installed`, and `dram harvest` shows the name in `inventory/<host>/packages/`.
To undo it, remove it the way below.

`dram apply` never runs `-Syu`, and it refuses when the sync databases are newer than the last full upgrade: run `dram update` first.
It also enables the declared units and runs the role hooks.
`dram apply --prune` also removes explicit packages no role declares, after you type the hostname; kernels, bootloaders and the GPU driver are protected.

To remove one: delete its line, `bash bin/check.sh`, commit, release or push, then on each host:

1. Remove the package and the dependencies only it needed.
   ```sh
   sudo pacman -Rns <name>
   ```
2. List the orphans left behind; empty is the goal.
   ```sh
   pacman -Qqdt
   ```
3. Remove them when the list is not empty.
   ```sh
   sudo pacman -Rns $(pacman -Qqdt)
   ```
4. Record what is installed now, and commit it.
   ```sh
   dram harvest
   ```

`dram doctor` warns about orphans (`N orphaned package(s)`), and `dram update` asks to remove them on each run.

## Adding an AUR package: vendor it into `[dram]`

Use it for a package that only the AUR or a vendor ships.
Nothing is installed from the AUR directly: its PKGBUILD is copied into this repo, read, pinned, built once on cabin in a clean chroot, signed, and served to every host.
The policy is in [pkgbuilds](../../../pkgbuilds/README.md), "How to add a package", and the runbook in [Packaging](../../toolchain/packaging/README.md) §7.

1. Fetch the recipe, on the Mac or a host, with every `.install`, hook and patch it lists.
   ```sh
   cd ~/git/dotfiles
   name=<aur-name>
   mkdir pkgbuilds/$name && cd pkgbuilds/$name
   curl -O "https://aur.archlinux.org/cgit/aur.git/plain/PKGBUILD?h=$name"
   ```
2. Read all of it, and pin every source: a release tarball with a sha256 computed from a download made here, `#commit=` or `#tag=` for git sources, or the hash the vendor publishes for a `-bin`.
   Remove anything that runs unread upstream shell at build time (`install.sh`, `curl`, `npm install`).
   Keep `pkgver` and `pkgrel` as upstream has them.
   No `-git` packages, no `pkgver()` functions, no md5.
3. Record what was read, in files beside the PKGBUILD:
   - `UPSTREAM`: one line, `aur:<pkgbase> <commit sha from the AUR cgit log> <date>`.
   - `REVIEW.md`: three bullets: what the package is, what runs at build and install time, and what was changed against the AUR; `dram pkgs check` refuses a directory without it.
   - `PIN`, when pinning again on a bump is not obvious.
   - `.SRCINFO`: `makepkg --printsrcinfo > .SRCINFO`, on cabin, since it needs Linux.
4. List it in the manifest; a package that exists only as a build dependency goes into `pkgbuilds/BUILD-ONLY` too.
   ```sh
   echo "$name=<pkgver>-<pkgrel>" >> pkgbuilds/manifest.txt && sort -o pkgbuilds/manifest.txt pkgbuilds/manifest.txt
   ```
5. Check it; this runs anywhere, the Mac included.
   ```sh
   dram pkgs check $name            # or: bash bin/pkgs.sh check <name>
   ```
   The good result is `[ok]` lines and exit 0.
   A `[!]` names the rule broken: a missing file, an unpinned source, a version that differs from `.SRCINFO`, or a name that shadows an official package.
6. Commit it, and bring it to cabin's checkout, since `dram pkgs build` reads the recipes from there.
   ```sh
   git commit -am "pkgbuilds: $name"
   bin/release.sh -m "<summary>"
   ```
   On cabin, `dram update` checks the release out; a push alone moves nothing on channel `stable`.
   When cabin's own `pacman -Syu` is blocked by the very package being rebuilt, the checkout cannot move with `dram update`: check the tag out by hand to build from it (`git -C ~/git/dotfiles checkout --detach <tag>`), and the next `dram update` goes on from there.
7. On cabin, at its screen, build and publish.
   ```sh
   cd ~/git/dotfiles
   dram pkgs build $name            # makechrootpkg -c -u; one sudo prompt; signs the package; appends to pkgbuilds/BUILDLOG
   dram pkgs publish                # repo-add -s into /srv/dram/dram.db, rsync to /var/lib/dram-repo here
   ```
   `build` prints the chroot steps and ends with the signed file's name and a `BUILDLOG` line.
   `publish` ends with the `rsync` summary, and it writes this host only: cabin's key on the other hosts is restricted to `borg serve`.
8. Carry the `BUILDLOG` lines to the Mac and commit them there, then drop them from cabin's checkout, or the next `dram update` on cabin refuses over them: [chapter 11, "A dirty checkout blocks an update"](11-troubleshooting.md#a-dirty-checkout-blocks-an-update).
9. On the Mac, carry the repo to the other hosts; it prints an rsync summary per leg and exits 0.
   ```sh
   bash bin/sync-dram-repo.sh       # cabin:/srv/dram -> ~/backups/dram/ -> each other host's /var/lib/dram-repo
   ```
10. On each host, after `dram update`, install it: `dram apply` installs the `[dram]` names every host takes and the ones its roles list; `sudo pacman -Syu --needed $name` installs the one name.

It worked when `pacman -Qi $name | grep Packager` prints `pj dram packages`, and `dram doctor --supply` shows no warning.
To undo it on a host, `sudo pacman -Rns $name`; an update of it rolls back from pacman's cache ([Removing cleanly](#removing-cleanly)).

`[dram]` sits above `[core]` in `pacman.conf`, so a vendored name replaces Arch's build on every host without a word.
That is why `dram pkgs check` refuses a name that shadows an official package, unless `pkgbuilds/OVERRIDES` lists it with the reason in `REVIEW.md`.

## Updating a vendored package

Use it when the AUR or the vendor has a newer version, and when Hyprland bumps (the plugins).
Do not upgrade a host's Hyprland before its plugins are rebuilt for the new version: Hyprland skips a plugin built for another one, with a note at each login, until the rebuilt package is installed ([Packaging](../../toolchain/packaging/README.md) §9).

1. On cabin, review and merge the upstream change.
   ```sh
   dram pkgs update <name>
   ```
   It clones the AUR history, shows the diff since the commit in `UPSTREAM` in `$PAGER`, and on `y` merges it on top of the vendored copy, shows `PIN`, runs `updpkgsums`, writes `.SRCINFO`, `UPSTREAM` and `manifest.txt` again, and commits.
   Read the diff: a new file in `source=`, any `.install` change, `sudo`, `/tmp`, `curl` or `npm install` in a build, or an unexpected maintainer is the reason this workflow exists.
2. Then steps 6 to 10 above: the commit to the Mac and a release, the build and publish, the `BUILDLOG` lines, the sync, and the update on each host.

It worked when `pacman -Q <name>` on each host prints the new version.
To undo it on a host, `sudo pacman -U` the older file from `/var/cache/pacman/pkg`, and add the name to `IgnorePkg` in `/etc/pacman.conf` until a fixed package is published.

## The signing key

One key, made on cabin as the builder user and never exported in private form except to the offline copy.
Its fingerprint is in `~/.config/dram/gpgkey`, outside the repo, and its public half is `keys/dram-repo.asc`, committed.
`system/pacman-dram-repo.sh` imports it and signs it locally into pacman's keyring on every host.
The hosts run `SigLevel = Required DatabaseRequired`, so an unsigned or re-signed file is refused.
Its copies are cabin's `~/.gnupg`, which btrbk's nightly backup of `@home` holds on cabin's backup disk, and the offline export; the passphrase is in Proton Pass.
It is not in the Borg set.

To extend it before it expires after two years:

1. On cabin, push the expiry out.
   ```sh
   gpg --quick-set-expire <fpr> 2y
   ```
2. Export `keys/dram-repo.asc` again, commit it, and bring the commit to the Mac.
3. On each host, after the release that carries it, import it again.
   ```sh
   sudo bash ~/git/dotfiles/system/pacman-dram-repo.sh
   ```

It worked when `dram doctor --supply` no longer warns about the key's expiry.

## `[dram]` from scratch

Use it on a fresh builder that starts with a new key: cabin after the reinstall of 2026-10, which kept no keys.
The key that signed everything until then stays on the old cabin and is not trusted again.
You need chapter 1 done on cabin, whose bootstrap ran `pacman-dram-repo.sh` with the old public key and reported the `[dram]` names it could not install yet, and chapter 2 §3, since git signs each commit and a fresh install has no key to sign with yet.

Do not run `dram update` on cabin between the key commit (step 3) and the release that carries it (step 9).
On channel `stable` it moves the checkout to the newest tag, which still pins the old key, and the next `dram apply` would trust the old key again and drop the new one from pacman's keyring.
If it happened anyway: the release, `dram update`, then `sudo bash ~/git/dotfiles/system/pacman-dram-repo.sh` once more.

1. On cabin, set up the builder: devtools, the clean chroot, `/srv/dram`; it prints the next step.
   ```sh
   sudo bash ~/git/dotfiles/system/dram-builder-setup.sh
   ```
2. As the builder user, never with sudo, make the key; gpg asks for its passphrase, which goes into Proton Pass.
   ```sh
   dram pkgs key --new
   # [ok] key <FPR>: ~/.config/dram/gpgkey, keys/dram-repo.asc, the pin in system/pacman-dram-repo.sh
   ```
3. Commit the key and its pin, in one commit.
   ```sh
   git -C ~/git/dotfiles commit -m "keys: a new dram signing key" keys/dram-repo.asc system/pacman-dram-repo.sh
   ```
4. Keep the private key offline as well as in Proton Pass.
   ```sh
   gpg --armor --export-secret-keys <FPR> > /run/media/<you>/<offline stick>/dram-signing.asc
   ```
5. Check every recipe, green before anything is built.
   ```sh
   dram pkgs check
   ```
6. Build everything in `pkgbuilds/manifest.txt`, dependencies first; it takes an hour or more, and asks for the key's passphrase.
   ```sh
   dram pkgs build
   ```
7. Publish: `repo-add -s` into `/srv/dram`, and rsync to `/var/lib/dram-repo` here.
   ```sh
   dram pkgs publish
   ```
8. Trust the new key, drop the old one, and add the `Include` above `[core]`.
   ```sh
   sudo bash ~/git/dotfiles/system/pacman-dram-repo.sh
   ```
   It prints `removed the rotated-out [dram] key 6F000C2F…` once.
9. On the Mac, take the key commit into a release, with `--no-push` while an old machine still answers at a host's address, then push to cabin.
   ```sh
   git pull pj@cabin:git/dotfiles master
   bin/release.sh -m "a new [dram] signing key" --no-push
   bin/push-host.sh pj@cabin
   ```
10. On cabin, update to that release, so `pacman -Syu` sees `[dram]`, then install the `[dram]` names the roles list (Gaming Mode, VSCodium, the emulators …).
    ```sh
    dram update
    dram apply
    ```
11. Commit the `BUILDLOG` lines step 6 appended, on the Mac ([chapter 11](11-troubleshooting.md#a-dirty-checkout-blocks-an-update)).

It worked when `dram pkgs key` (no flag) shows one fingerprint three times: the pinned one, `keys/dram-repo.asc`'s and the one this host signs with.
Every other host enables `[dram]` only after that release: `bash bin/sync-dram-repo.sh` on the Mac, then the steps below.

## Enabling `[dram]` on a host

Use it once per host, after `keys/dram-repo.asc` exists in its checkout.
The script refuses to add the `Include` while `/var/lib/dram-repo/dram.db` is missing, since a missing database would break every `pacman -Sy`, which is why it runs twice.

1. Read what it would do.
   ```sh
   sudo bash ~/git/dotfiles/system/pacman-dram-repo.sh --dry-run
   ```
2. Install the key, `/etc/pacman.d/dram.conf` and `/var/lib/dram-repo`.
   ```sh
   sudo bash ~/git/dotfiles/system/pacman-dram-repo.sh
   ```
3. Fill `/var/lib/dram-repo`: `dram pkgs publish` on cabin, or `bash bin/sync-dram-repo.sh` on the Mac for the others.
4. Run it again: now it adds the `Include` above `[core]`.
   ```sh
   sudo bash ~/git/dotfiles/system/pacman-dram-repo.sh
   ```
5. Update.
   ```sh
   dram update
   ```

It worked when `pacman -Sl dram | wc -l` equals `dram pkgs list | wc -l`.
To undo it, delete the `Include` line from `/etc/pacman.conf`: the installed packages stay, and nothing updates them any more.

## Adding a Flatpak

Use it only for a vendor binary that cannot be built, where theming does not matter, from Flathub, with the verified badge where there is one (`https://flathub.org/apps/<id>`).
The checklist is in [Flatpak](../../toolchain/packaging/flatpak.md), "Adding an app".

1. Read the manifest's `finish-args` (`github.com/flathub/<id>`) and decide what to take away: `host`, `home`, `device=all`, `system-bus` and `session-bus` are no by default.
2. Write `dotfiles/.local/share/flatpak/overrides/<id>` in `flatpak-metadata(5)` format, with a header listing what is kept, removed and never granted.
   Copy `dev.vencord.Vesktop` as the template: Wayland plus `fallback-x11`, `pulseaudio`, `dri` only, no tray names, Downloads read-write, Pictures read-only.
3. Add the id to `packages/flatpak/<role>.txt`, and a row to the tables in [Flatpak](../../toolchain/packaging/flatpak.md) and [Toolchain](../../toolchain/README.md); commit, and bring it to the host.
4. On the host, install the app and copy the override to `/var/lib/flatpak/overrides/`.
   ```sh
   sudo bash ~/git/dotfiles/system/flatpak-setup.sh
   ```
5. See what the sandbox has.
   ```sh
   flatpak info --show-permissions <id>
   ```
6. For a protocol handler, set the default in `xdg.mimeApps` (`modules/desktop.nix`), not with `xdg-mime` by hand (chapter 2).

It worked when `flatpak list --app --columns=application,origin` shows the id from `flathub`.
To undo it: `flatpak uninstall <id> && flatpak uninstall --unused`, then delete the override file, the `packages/flatpak/` entry and the doc rows, and commit.

The overrides directory is linked into the repo as a whole, so an edit made in Flatseal (`flatpak run com.github.tchx84.Flatseal`) or with `flatpak override --user` lands in `dotfiles/.local/share/flatpak/overrides/<id>` and shows in `git status`.
Commit it and run the setup script again so the system copy matches, or `git checkout` it.
Flatpak apps do not see the nix-profile fonts or the GTK colors; that is the accepted trade.

## Removing cleanly

After any removal, three questions, each with a command:

```sh
pacman -Qqdt                     # orphans: dependencies nothing needs any more -> sudo pacman -Rns $(pacman -Qqdt)
pacman -Qm                       # foreign packages: not from any configured repo; must be empty
dram doctor --supply             # every foreign name accounted for, [dram] signed and complete, Flathub only
```

An `unaccounted foreign package: <x>` line means `<x>` is installed but is not in `pkgbuilds/manifest.txt`: it got on the box outside the declared sources.
Either vendor it (above) or `sudo pacman -Rns <x>`.
The converse, `[i] listed but not installed here`, is information: a host-specific package this host does not have.

A `[dram]` package that misbehaves after an update rolls back from pacman's cache, where `paccache -rk2` keeps the last two versions:

```sh
ls /var/cache/pacman/pkg/<name>-*
sudo pacman -U /var/cache/pacman/pkg/<older file>
```

## The `[dram]` trust model

Each package in `[dram]` is a PKGBUILD someone read, with its sources pinned to a hash computed from a download made here or to a commit.
It is built once in a throwaway devtools chroot on cabin that never sees `[dram]` itself nor a sudo ticket, and signed with a key that exists only on cabin, its backup disk and its offline export.
It is served over `file://` from a directory the Mac fills with rsync over ssh; nothing listens on the network.
Every host refuses an unsigned package or database, and any key but the pinned one.

What the signature proves is "built on cabin from this PKGBUILD at this commit", and `pkgbuilds/BUILDLOG` records the hash of every build.
It does not prove that upstream is honest, which is why `dram pkgs update` puts the upstream diff on screen before anything is merged.
What each source guards and leaves open is in [Security](../../security/README.md), "Software supply", and what is still to do in [Open items](../../open.md).

## By hand: `manual:` rows

What no list declares still gets a register row, named `manual:<name>`: a launcher a script installs (`manual:battle.net`, `manual:hytale`), a game Steam installs (`manual:helldivers-2`), an editor extension (`manual:open-remote-ssh`), and the `fail` rows that forbid an install by any route (`manual:curseforge`).
Their verdicts and waiver dates count like any other row's, and `bin/check-register.py` (§15) wants no list to declare them; a row with any other prefix fails.

## Done when

- [ ] `dram doctor --supply` on each host prints only `[ok]` and `[i]` lines and ends without a `warning(s)` summary (exit 0)
- [ ] `pacman -Qm` on each host prints nothing
- [ ] `pacman -Sl dram | wc -l` equals the number of names in `pkgbuilds/manifest.txt` (`dram pkgs list | wc -l`) on each host
- [ ] `dram pkgs key` on cabin shows one fingerprint three times
- [ ] `bash bin/check.sh` on the Mac ends with `all checks passed` (§3 for the lists, §12 for `pkgbuilds/`)
- [ ] `git -C ~/git/dotfiles status --porcelain --untracked-files=no` on cabin prints nothing after a build: its `BUILDLOG` lines are committed on the Mac
- [ ] `flatpak list --app --columns=application,origin` shows only the three apps, all `flathub`

## Background

The `[dram]` runbook end to end is [Packaging](../../toolchain/packaging/README.md), the policy [pkgbuilds](../../../pkgbuilds/README.md), the supply channels and what each leaves open [Security](../../security/README.md), what every `dram doctor --supply` line means [Integrity](../../security/software-supply/integrity.md), and one app per job [Toolchain](../../toolchain/README.md).
The repo was called `[rice]` until 2026-10-06, and the old hosts carried a one-off cleanup list on 2026-10-07; both are history in git since the 2026-10 reinstall.
The hosts have had no AUR helper since 2026-10-10.
The Windows lists and their `winget:` and `msstore:` rows left with Windows on 2026-11-28.

Decided in [0003](../../../decisions/0003-gui-apps-from-pacman-over-nixpkgs.md) (GUI apps from pacman, not nixpkgs), [0005](../../../decisions/0005-own-package-repo.md) (the `[dram]` repo), [0008](../../../decisions/0008-system-layer-converge.md) (`dram apply`), [0009](../../../decisions/0009-roles-and-host-shape.md) (roles), [0013](../../../decisions/0013-software-rules-and-waivers.md) (the software rules), [D147](../../../decisions/log.md#d147) (new keys for the fleet after the 2026-10 reinstall) and [D225](../../../decisions/log.md#d225) (the register's `manual:` rows).
