# 10. Teardown

[Docs](../../README.md) › [Handbook](README.md) › Teardown

How to reinstall a host under its own name, retire a host, a YubiKey, the whole set of machines or the Mac, and what each step destroys.
Use it before a disk is wiped or a machine leaves the house.
Read the warnings below before any command on this page: four things here cannot be undone by any script in this repo.

## What cannot be undone

- **Do not** wipe a host before the copy you keep is on the Mac.
  Host-to-host backups are paused until the NAS, so no host's data lives on another host.
  What survives a host is what you copied to the Mac (chapter 5 §3) and the commits the Mac pulled; on cabin also btrbk's backups on its SATA backup disk, which the installer is never given, but which sit in the same box.
- **Do not** delete a host's age key (`~/.config/sops/age/keys.txt`) before you have decided.
  It decrypts every commit of `secrets/pj.yaml` for that host.
  Either YubiKey decrypts the file too (chapter 8), so a lost host key costs nothing while a key is in hand; lose both YubiKeys and every host key, and the file is sealed.
- **Do not** let the `[dram]` signing key go with cabin's disk unless you mean to.
  The private half lives in `~/.gnupg` on the builder, in btrbk's backup of it on cabin's backup disk, and in the export you made, and nowhere else.
  Without it, the next builder makes a new key (`dram pkgs key --new`), and every package is rebuilt and signed again (chapter 7).
- **Never** run a wipe from the running system.
  No script on a running system wipes anything; `install/arch-install.sh`, from the ISO, wipes every disk it is given (chapter 1), and that is the step that destroys.

`--plan` is the default of both teardown scripts and changes nothing.
`--execute` asks for the hostname typed back and refuses without a terminal: never pipe into it, and never run it as `ssh host 'bash …'`.

## Before you start

- The Mac has a clean tree (`git status` prints nothing) and reaches the host (`ssh <user>@<address> true`).
  A host that is already dead skips its own steps; everything else on this page still applies.
- Proton Pass holds the YubiKeys' PINs and PUK, the LUKS recovery key on laptops, and the signing key's export if you keep one.
- A commit made on a host on channel `stable` sits on its detached checkout, not on its `master`: bring it to the Mac with `git pull <user>@<address>:git/dotfiles HEAD` rather than `master`.

## 1. Reinstall a host under its own name

Use it when the name, the host file and the roles stay, and the disk, its keys and its state are new, as cabin's in 2026-10.
It is not a retirement: skip the rest of this page.

1. On the Mac, while the old system still runs, make the copy you keep (chapter 5 §3), each path you keep the same way.
   ```sh
   mkdir -p ~/backups/<host>
   rsync -aHv --info=progress2 <user>@<address>:documents/ ~/backups/<host>/documents/
   ```
2. On the Mac, pull its commits the Mac does not have yet.
   ```sh
   git pull <user>@<address>:git/dotfiles master
   ```
3. On cabin only, decide the builder's signing key (§2 step 3): export it to keep the packages' signatures, or let it go and make a new one after the install (chapter 7, "`[dram]` from scratch").
4. Install from the ISO (chapter 1).
   When chapter 1 §7 asks, the Mac forgets the old host key with `ssh-keygen -R <address>`.

Nothing else is removed by hand: the installer wipes the disk, `dram harvest` writes `inventory/<host>/` again, and chapter 8 ("After the 2026-10 reinstall") makes a new age key when a secret is needed.
It worked when chapter 1's and chapter 2's checklists pass on the new install.

## 2. Retire a host

`HOST` is the host being retired, and `USER@ADDRESS` how the Mac reaches it (`modules/hosts/HOST.nix`: `user`, `address`).
Each step prints what it would do before anything is removed.

### 1. The copy you keep

On the Mac, each path you keep (chapter 5 §3), then this repo; `~/documents/vault` and `~/documents/finance` are pulled the same way.

```sh
mkdir -p ~/backups/HOST
rsync -aHv --info=progress2 USER@ADDRESS:documents/ ~/backups/HOST/documents/
git pull USER@ADDRESS:git/dotfiles master
```

### 2. Read both plans

```sh
# on HOST
bash ~/git/dotfiles/system/decommission.sh          # --plan is the default; ten numbered items and an order
# on the Mac
bin/forget-host.sh HOST                              # --plan is the default; nine items
```

The host's plan is the inventory: the copy you keep, its key on other machines, its sops recipient, its module and harvest, the Mac scripts that name it, the builder role (with the signing key's export command when HOST is the builder), the YubiKeys (nothing on them is per host), the UniFi and GitHub entries, and the local state.
Items tagged `[Mac]` are printed there and done from the Mac.
With a backup peer, after the NAS, both plans add the peer's Borg repository, the pinned key there and any host whose `backupPeer` is HOST.

### 3. If HOST is the builder: the signing key

Only when the plan's builder item shows a fingerprint.
To keep it, before the disk goes:

1. On HOST, export it.
   ```sh
   gpg --armor --export-secret-keys <fingerprint> > ~/dram-signing-key.private.asc
   ```
2. Move the file to Proton Pass as a note, or to the Mac.
3. On HOST, destroy the file.
   ```sh
   shred -u ~/dram-signing-key.private.asc
   ```

The next builder imports it (`gpg --import`, then the fingerprint into `~/.config/dram/gpgkey`) after `DRAM_BUILDER_HOST=<name> sudo bash system/dram-builder-setup.sh`, and `bin/sync-dram-repo.sh`'s `SRC=` then points at it.
Or let it go: the next builder runs `dram pkgs key --new`, which pins the new key in `system/pacman-dram-repo.sh` and `keys/dram-repo.asc`, rebuilds and publishes every package, and every host runs `sudo bash system/pacman-dram-repo.sh`, which trusts the new key and drops the old one (chapter 7, "`[dram]` from scratch").

### 4. The Mac: forget the host

1. On the Mac, forget it; it asks you to type the host name.
   ```sh
   bin/forget-host.sh HOST --execute
   ```
   It `git rm`s `modules/hosts/HOST.nix` and `inventory/HOST/`, drops the three `.sops.yaml` lines for HOST, prints the `bin/sync-dram-repo.sh` lines to edit by hand, and runs `bin/check.sh`.
   `check.sh` may fail on a follow-up, not an error: a page that cites a path under `inventory/HOST/`.
   Nothing is committed.
2. On the Mac, once the edits are complete, commit, and release so every remaining host gets the commit (chapter 4 §8).
   ```sh
   git commit -am "forget HOST"
   bin/release.sh -m "HOST is retired"
   ```
3. On a remaining host, at its keyboard with a YubiKey plugged in, update, then encrypt the secrets again without HOST's key, with the PIV PIN and a touch.
   ```sh
   cd ~/git/dotfiles && dram update
   SOPS_AGE_KEY_FILE=~/.config/sops/age/yubikey-primary.txt sops updatekeys -y secrets/pj.yaml
   git commit -am "sops: forget HOST"
   ```
4. On the Mac, bring that commit over (`HEAD`, since a stable host is detached), and forget the host's key.
   ```sh
   git pull <user>@<address>:git/dotfiles HEAD
   ssh-keygen -R ADDRESS
   ```

With `secrets/pj.yaml` not yet made again (chapter 8, "After the 2026-10 reinstall"), there is nothing to encrypt: the `.sops.yaml` edit is the whole step.

### 5. UniFi and GitHub, by hand

- UniFi, Settings, VPN, VPN Server, WireGuard: delete the client `HOST`.
  In Client Devices, release the reservation for its address, or keep it for the replacement ([VPN](../../security/network/vpn.md)).
- GitHub, Settings, SSH and GPG keys: if you added HOST's key, remove both entries with the fingerprint the plan's GitHub item printed, the authentication key and the signing key.

### 6. The host: local teardown

On HOST, at its own keyboard or in an interactive ssh login with a terminal:

1. See the commands, changing nothing.
   ```sh
   bash ~/git/dotfiles/system/decommission.sh --execute --dry-run
   ```
2. Run it: a warning block, then type the hostname.
   ```sh
   bash ~/git/dotfiles/system/decommission.sh --execute
   ```

What it removes: the user timers (`dram-theme-auto`, and `borgmatic` while backups run), the Home Manager profiles and state (`~/.local/state/nix/profiles`, `~/.local/state/home-manager`, `~/.local/state/dram`, `~/.config/sops-nix`), a plaintext Borg passphrase if one exists, and on the builder `/srv/dram` and `/var/lib/archbuild/dram-x86_64` (with sudo).
What it leaves: `~/.ssh`, `~/.gnupg`, `/var/lib/dram-repo`, `/etc/wireguard`, and the age key, which goes only with `--delete-age-key`, after you have decided; step 4 already encrypted the secrets without it.
It worked when it prints `local steps done`.

### 7. Reinstall or wipe

The owner's step, from the ISO, never from the running system.
`install/arch-install.sh` for a reinstall (chapter 1; a new name means a new host file, chapter 1 §6); `blkdiscard /dev/<disk>` for an SSD that leaves the house, `dd if=/dev/zero of=/dev/<disk> bs=4M status=progress` for anything.
On a laptop the LUKS header goes with it: the TPM2, FIDO2 and recovery keyslots open nothing afterwards.
The host's private keys (`~/.ssh/id_ed25519`, `~/.gnupg`, `/etc/wireguard/home.conf`, `/etc/ssh/ssh_host_*`, the age key) die with the disk; every public counterpart went in steps 4 and 5.

## 3. Retire a YubiKey

A key that is lost: [YubiKeys](../../security/identity/yubikeys.md), "A key is lost": its public lines out of the repo, a release, `dram apply` on each host, and its LUKS slot wiped on lantern.
A key that is in hand and leaves the house, sold, given away or replaced: do the same, then wipe it, plugged in alone.

Do not reset a key before its lines are out of the repo and the release has reached the hosts: the other key keeps working throughout, and nothing on a host changes until the release.

1. Wipe every FIDO2 credential: the SSH keys, the pam-u2f credential, the LUKS slot's secret; it asks you to unplug, plug in and touch.
   ```sh
   ykman fido reset
   ```
2. Wipe the age identity (a retired PIV slot), the PIV PIN, the PUK and the management key.
   ```sh
   ykman piv reset
   ```
3. Check: no FIDO2 PIN set, and a warning about the default PIV PIN.
   ```sh
   ykman fido info
   ykman piv info
   ```

## 4. Retire the whole set of machines

Every host and the Mac's part.
The order protects the one thing worth keeping: a readable copy of each host's data.

1. Decide what survives: the irreplaceable set of each host on the Mac (chapter 5 §3), the git repos pulled to the Mac, and a second copy of both on an external disk.
2. The signing key: export it from the builder (§2 step 3), or let it die; nothing outside this repo's hosts uses it.
3. The hosts: for each, `decommission.sh --plan`, then `--execute`, with `--delete-age-key` when you will never read `secrets/pj.yaml` again.
4. The Mac's part: `bash bin/mac-launchd.sh --uninstall` if the pull job is still loaded (`--status` exits 1 when it is not).
   Then, only once step 1 is done, delete `~/backups/dram/` (the `[dram]` package mirror), `~/backups/<host>/`, and the older copies in `~/backups/` (the Borg mirrors, the 2026-10 one-offs).
5. Keys and accounts.
   GitHub: the hosts' authentication and signing keys.
   UniFi: the WireGuard clients, the reservations.
   The YubiKeys: §3's reset, or keep them for other accounts, since they hold nothing of these machines after the reset.
   Proton Pass: the PINs, the PUK, the recovery keys and the signing key's export go with the last thing they open, not before.
6. The repo: the hosts' clones go with their disks.
   GitHub holds a copy as of the Mac's last push; keep the Mac's clone, or push it somewhere, before the last wipe.
7. Wipe every host from the ISO (§2 step 7).

## 5. Retire only the Mac

The Mac holds four roles, and each moves to another machine before the Mac goes.

| Role | Lives in | Moves by |
|---|---|---|
| The repo and the release tooling | `~/git/dotfiles`, which pushes to GitHub; `bin/release.sh`, `bin/push-host.sh` (chapter 4 §8) | `git clone <user>@<address>:git/dotfiles` on the new box, since a host's clone is complete, or a clone from GitHub, as current as the last push |
| The way into the hosts | the Mac's software key in each host's `~/.ssh/authorized_keys`; the Mac's YubiKey route is paused ([macOS](../../platforms/macos/README.md), "The YubiKeys on the Mac") | a box with OpenSSH 8.2+ built with libfido2 needs no host change: `ssh-keygen -K` loads the YubiKeys' SSH handles, and every host's sshd already lists them (`/etc/ssh/authorized_keys.d`). Otherwise append the new box's `~/.ssh/id_ed25519.pub` to each host's `authorized_keys` from the Mac first. Then remove the Mac's line: `ssh <user>@<address> "sed -i '/ pj@Patricks-MacBook-Pro.local\$/d' ~/.ssh/authorized_keys"`, after checking the comment on your host |
| The `[dram]` carrier | `bin/sync-dram-repo.sh`, `~/backups/dram/` | the same clone; the mirror fetches again from the builder on the first run |
| The copies you keep | `~/backups/<host>/` (chapter 5 §3) | copy them over, and keep the external disk's copy current |

Then on the Mac: `bash bin/mac-launchd.sh --uninstall` if the pull job is still loaded, delete `~/backups` once the new box holds every copy, and the clone.
Nothing on the hosts changes except the `authorized_keys` lines.

## Undo

What each teardown step destroyed, and where a copy still is.

| Gone | Comes back from | How |
|---|---|---|
| `modules/hosts/HOST.nix`, `inventory/HOST/` | git history | `git log --diff-filter=D --name-only -- modules/hosts` finds the commit; `git checkout <commit>^ -- modules/hosts/HOST.nix inventory/HOST` |
| the `.sops.yaml` recipient | git history and the host's age key | restore the three lines (or `bash system/secrets-bootstrap.sh --register HOST <age1…>` after adding the marker again), then `sops updatekeys` with a YubiKey (chapter 8) |
| the host's Home Manager state | the flake | `dram switch` builds it again; the symlinks were never removed |
| the age key | only a copy you made | a new key: `bash system/secrets-bootstrap.sh`, `--register` on the Mac, `updatekeys` with a YubiKey (chapter 8, "Adding a host") |
| the signing key | an export you made, or on cabin btrbk's backup of `~/.gnupg` while that disk exists | `gpg --import`; else `dram pkgs key --new` and a full rebuild (chapter 7) |
| a YubiKey after `ykman fido reset` | nothing | enrol it again under a new label ([YubiKeys](../../security/identity/yubikeys.md)) |
| the data on a wiped disk | the copies on the Mac (chapter 5 §3), and on cabin btrbk's backups in `/backup/cabin` | `rsync` back, or chapter 5 §5 on cabin |
| UniFi client, GitHub keys | nothing | create again ([VPN](../../security/network/vpn.md); chapter 2) |

## Done when

- [ ] Reinstall: the copy you keep is on the Mac and dated in your notes; the builder's signing key is exported, or the new key is decided
- [ ] Retire a host: `bash bin/check.sh` on the Mac passes with the host gone (the `hosts:` line of §2 lists only the survivors), and `nix flake check` on a remaining host is green
- [ ] Retire a host: `grep -c HOST .sops.yaml` prints `0`; `sops --decrypt secrets/pj.yaml` with a YubiKey's stub still works, when the file exists
- [ ] Retire a host: `decommission.sh --execute` printed `local steps done` on the host; the disk was wiped or reinstalled from the ISO
- [ ] Retire a YubiKey: its lines are gone from `keys/ssh.pub`, `keys/pam-u2f.txt` and `.sops.yaml`; `dram yubikey status` on a host lists only the other key
- [ ] Retire the Mac: the new box runs `bin/check.sh` and reaches each host; no host's `authorized_keys` names the Mac

## Background

`system/decommission.sh --help` is the host side and `bin/forget-host.sh --help` the Mac side.
[YubiKeys](../../security/identity/yubikeys.md) ("A key is lost"), [Packaging](../../toolchain/packaging/README.md) §2 (the signing key), [pkgbuilds](../../../pkgbuilds/README.md) ("Key custody") and [VPN](../../security/network/vpn.md) have the rest.

Decided in [0014](../../../decisions/0014-backups-paused-until-nas.md) (host-to-host backups paused until the NAS) and [0029](../../../decisions/0029-cabin-four-disks.md) (cabin's backup disk).
