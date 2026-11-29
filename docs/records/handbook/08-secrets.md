# 8. Secrets

[Docs](../../README.md) › [Handbook](README.md) › Secrets

How secrets are kept in the repo, and how to add one, add or remove a host, and recover when a key is lost.
Use it before a host needs its first secret, and when a host key or a YubiKey is lost.
Nothing in this chapter prints a secret.

The repo carries secrets as ciphertext only.
`sops` encrypts `secrets/pj.yaml` with `age` for a list of recipients: one software key per host, plus the two YubiKeys ([YubiKeys](../../security/identity/yubikeys.md)).
The sops-nix Home Manager module decrypts it on the host at login and at each `dram switch`, into a tmpfs file that programs read by path.
The only secret it was made for is the Borg passphrase, and backups are paused (chapter 5), so each host built in the 2026-10 reinstall starts with `secrets.enable = false`, and the file is made again when the first secret is needed ([After the 2026-10 reinstall](#after-the-2026-10-reinstall)).

## Before you start

- A host past chapter 2.
  `sops`, `age` and `age-keygen` come from the flake (`modules/dev.nix`): `type -a sops age age-keygen` lists them under `~/.nix-profile/bin`.
- The Mac for the registration step; it runs the same script with bash 3.2.
- On a host that already works, `dram doctor` shows a `secrets` section with three `[ok]` lines; that is what each host converges to.
- The hosts have no git remote, so the Mac carries every commit: pull a commit made on a host to the Mac before the next push to that host, or the push moves the host's `master` past it (chapter 2 §4).
  A host on channel `stable` sits detached at its release, so a commit made there is on its `HEAD`, not its `master`: pull it with `git pull <user>@<address>:git/dotfiles HEAD`.

## The model

| Thing | Where | In git |
|---|---|---|
| age private key, one per host | `~/.config/sops/age/keys.txt` (0600, directory 0700) | never |
| age public keys | `.sops.yaml`: a `# host: <name>` marker, then `- &<name> age1…`; the anchors are repeated under `creation_rules`, `key_groups`, `age` | yes |
| the YubiKeys' recipients | `.sops.yaml`: `# yubikey: <label>`, `- &yk_<label> age1yubikey1…`, `*yk_<label>` in the rule; the identity stub `~/.config/sops/age/yubikey-<label>.txt` names the key and slot, and holds no secret | the recipients yes; the stubs stay on each machine |
| the secrets | `secrets/pj.yaml`, sops ciphertext for every recipient | yes; the flake only sees tracked files |
| decrypted copies | `$XDG_RUNTIME_DIR/secrets.d/<generation>/…` (tmpfs), written by the user unit `sops-nix.service`, with the stable link `~/.config/sops-nix/secrets/<name>`, mode 0400 | no: runtime |
| plaintext scratch | `secrets/*.plain`, `*.plain.yaml` | ignored, and refused by `bin/check.sh` §7 |

`modules/secrets.nix` is imported on every host and does nothing until `modules/hosts/<host>.nix` sets `dram.secrets.enable = true`; no host does after the 2026-10 reinstall, until a secret is needed.
With the flag on it sets `sops.age.keyFile` to the path above and `sops.defaultSopsFile = ../secrets/pj.yaml`, and declares `sops.secrets.borg_passphrase` with mode 0400.
sops-nix checks `secrets/pj.yaml` at evaluation time, so the file must exist and be committed before a host turns the flag on; a brand-new host can `dram switch` with the flag off and no key.

The YubiKeys are what make a lost host harmless: either key decrypts and encrypts `secrets/pj.yaml` again on any machine with age-plugin-yubikey (its PIV PIN once, a touch), so adding or replacing a host never needs a surviving host.
The hosts keep their own software key because the decrypt at login must never wait for a PIN or a touch.

```sh
SOPS_AGE_KEY_FILE=~/.config/sops/age/yubikey-primary.txt sops secrets/pj.yaml              # edit
SOPS_AGE_KEY_FILE=~/.config/sops/age/yubikey-primary.txt sops updatekeys secrets/pj.yaml   # encrypt again for .sops.yaml's recipients
```

## What a working host looks like

```sh
systemctl --user status sops-nix               # "inactive (dead)" with status=0/SUCCESS is the good state (oneshot, no RemainAfterExit)
ls -lL ~/.config/sops-nix/secrets/             # -r-------- borg_passphrase
ls -l ~/.config/sops/age/keys.txt              # -rw-------
age-keygen -y ~/.config/sops/age/keys.txt      # this host's PUBLIC key; must equal its line in .sops.yaml
bash ~/git/dotfiles/system/secrets-bootstrap.sh --verify   # prints: ==> match: secrets/pj.yaml#borg_passphrase == /home/pj/.config/borgmatic/passphrase
dram doctor                                    # secrets section:
```

```text
secrets
[ok] sops-nix.service last run succeeded
[ok] borg_passphrase secret present, 0400
[ok] age key is 0600
```

`--verify` decrypts `borg_passphrase` with this host's key and compares its sha256 with the plain fallback `~/.config/borgmatic/passphrase`.
It prints `==> match: …` or `MISMATCH`, and nothing else.
A host with the flag off prints `[i] sops not enabled (docs/security/identity/secrets.md)` instead of the three lines.

## Adding a secret

Use it on a host that decrypts the file; the Mac has no age key.

1. Edit the file with sops: it opens `$EDITOR` on the plaintext, encrypts for every recipient in `.sops.yaml` on save, and leaves nothing on disk.
   ```sh
   cd ~/git/dotfiles
   sops secrets/pj.yaml          # add a line:  name: value   (quote the value if it has YAML punctuation)
   git commit -am "secrets: <name>"
   ```
   `git diff` of the result shows only ciphertext and a changed `mac`.
2. Declare it for sops-nix in `modules/secrets.nix`, inside the existing `config = lib.mkIf config.dram.secrets.enable { … }` block.
   ```nix
   sops.secrets.<name> = { };          # 0400 by default; { mode = "0440"; } or { path = "…"; } when needed
   ```
3. Bring the commit to the Mac, then to the other hosts.
   ```sh
   git pull <user>@<address>:git/dotfiles master   # on the Mac, from the host the edit was made on
   bin/push-host.sh <user>@<address>               # to each of the others
   ```
4. On each host, apply it; `dram switch` restarts `sops-nix.service`.
   ```sh
   dram switch
   ls -lL ~/.config/sops-nix/secrets/<name>
   ```

It worked when step 4 shows a 0400 file.
To undo it, `sops secrets/pj.yaml`, delete the line, commit, and drop its declaration; the git history still holds the old ciphertext.

To read it:

- From a Home Manager module: the path, never the value, and only behind the flag, so evaluation does not touch `config.sops.*` on a host with it off.
  The pattern from `modules/backup.nix`:
  ```nix
  passphraseFile =
    if config.dram.secrets.enable then config.sops.secrets.<name>.path
    else "<fallback path>";
  ```
  The program is handed that path (`encryption_passcommand = "cat ${passphraseFile}"`).
  **Never** let a secret become a string in a Nix expression: that copies it into the world-readable Nix store.
- From a script on the host: `cat ~/.config/sops-nix/secrets/<name>`, 0400, owned by the user, present after login.
  To read straight from the ciphertext without the unit, from the repo root:
  ```sh
  sops --decrypt --extract '["<name>"]' secrets/pj.yaml
  ```
  sops finds the key in `~/.config/sops/age/keys.txt`, its default, and the rules in `.sops.yaml`.
  Pipe it into the consumer; do not echo it.

## Adding a host

Use it when a host needs secrets.
The order is: the key on the host, registered on the Mac and committed, the ciphertext encrypted again from a machine that already decrypts, then the flag.

1. On the new host, make its key; the script creates the directory (0700) and the file (0600) when missing and prints only the public half.
   ```sh
   bash ~/git/dotfiles/system/secrets-bootstrap.sh
   ```
   ```text
   ==> generating the age key for <host> -> /home/pj/.config/sops/age/keys.txt

   public key for <host>:
     age1…

   next, on the Mac:
     bash system/secrets-bootstrap.sh --register <host> age1…
   ```
2. In `.sops.yaml`, add the host's two anchors by hand, since the script only fills an existing marker.
   Under `keys:`:
   ```yaml
     # host: <host>
     - &<host> age1REPLACE
   ```
   and under `creation_rules`, `key_groups`, `age:`:
   ```yaml
             - *<host>
   ```
3. On the Mac, register the real key and commit.
   ```sh
   bash system/secrets-bootstrap.sh --register <host> age1…
   git add .sops.yaml && git commit -m "sops: register <host>"
   ```
   It prints `==> registered <host> in .sops.yaml` and, because `pj.yaml` exists, names the next step.
   It refuses a malformed key, and refuses to overwrite a real one (`already has a different real key`).
4. With a YubiKey, on any host that has its stub, encrypt again for the new set of recipients, then commit.
   The new host itself works once `dram yubikey enroll` or `age-plugin-yubikey --identity` made the stub there, after `bin/push-host.sh <user>@<address>` from the Mac brought the `.sops.yaml` commit.
   ```sh
   cd ~/git/dotfiles
   SOPS_AGE_KEY_FILE=~/.config/sops/age/yubikey-primary.txt sops updatekeys secrets/pj.yaml   # shows the added recipient, asks: y
   git commit -am "secrets: re-key for <host>"
   ```
   On the Mac, `git pull <user>@<address>:git/dotfiles master` from that host, then `bin/push-host.sh` to the others.
5. On the new host, set `secrets.enable = true;` inside the `dram = { … };` block of `modules/hosts/<host>.nix`, commit, and apply.
   ```sh
   dram switch
   dram doctor        # the three [ok] lines above
   ```

It worked when `dram doctor` prints the three `[ok]` lines.
`sops-nix.service` failing with a message about no matching key means step 4 was not committed or not pulled; `journalctl --user -u sops-nix` shows it.
To undo it, set the flag back to `false` and `dram switch`; removing the recipient is the section below.
`bash system/secrets-bootstrap.sh --dry-run`, with any mode, says what would change and changes nothing.

## Re-keying or removing a host

Re-key a host when its key may have leaked, or the host was rebuilt without restoring `~/.config`:

1. On the host, move the old key aside, since the script keeps an existing file, and make a new one; it prints the new public key.
   ```sh
   mv ~/.config/sops/age/keys.txt ~/.config/sops/age/keys.txt.old
   bash ~/git/dotfiles/system/secrets-bootstrap.sh
   ```
2. On the Mac, replace the `- &<host> age1…` line in `.sops.yaml` by hand, and commit; `--register` refuses to replace a real key on purpose.
3. With a YubiKey, as in step 4 of "Adding a host": `sops updatekeys secrets/pj.yaml`, commit, push to every host.
4. On the host, `dram switch` and `dram doctor`.
5. Delete `keys.txt.old` once the doctor's three lines are `[ok]`.

To remove a host: delete its `# host:` marker, its `&<host>` line and its `*<host>` line from `.sops.yaml`, then `sops updatekeys secrets/pj.yaml` with a YubiKey, and commit.
The git history still holds ciphertext the removed key can open, so if that key may be in someone else's hands, change the secrets themselves as well (for the Borg passphrase: [Backups](../../operations/backups/README.md)).

## If a key is lost

- The host is alive and only the file is gone, or the host is dead: re-key it (above); a YubiKey does the encryption, so nothing is locked.
- A YubiKey is lost: remove its three lines from `.sops.yaml`, and `sops updatekeys` with the other key ([YubiKeys](../../security/identity/yubikeys.md), "A key is lost").
- Every host key and both YubiKeys are gone: nobody can open `secrets/pj.yaml`.
  The passphrase itself survives in Proton Pass.
  1. Rebuild a host (chapter 1), make a key, register it, and set the flag.
  2. Make the ciphertext again rather than opening the old one: place the passphrase in `~/.config/borgmatic/passphrase` (0600, one line), and delete the old `secrets/pj.yaml`.
  3. Encrypt it.
     ```sh
     bash ~/git/dotfiles/system/secrets-bootstrap.sh --init-borg
     ```
     It encrypts that file as `borg_passphrase` for every real recipient in `.sops.yaml`, checks the result, and stages it; commit it.
     It never prints the value, and refuses while any recipient is still `age1REPLACE`.

## After the 2026-10 reinstall

`.sops.yaml` still names the old cabin and lantern keys, and `secrets/pj.yaml` is encrypted for them.
Both keys died with the old installs, which kept no keys, so nothing opens the file now, and nothing needs it while backups are paused.
When the first secret is needed again:

1. On each host, make a new key; its public half is printed.
   ```sh
   bash ~/git/dotfiles/system/secrets-bootstrap.sh
   ```
2. On the Mac, set each `- &<host> age1…` line back to `- &<host> age1REPLACE` by hand, then register each host; the YubiKeys are in already if `dram yubikey enroll` ran (chapter 2 §5).
   ```sh
   bash system/secrets-bootstrap.sh --register <host> age1…
   ```
3. On the Mac, remove the old file, commit, and push.
   ```sh
   git rm secrets/pj.yaml
   ```
4. On a host, put the secret in place and make the file: for the Borg passphrase `bash ~/git/dotfiles/system/secrets-bootstrap.sh --init-borg`, which encrypts for every recipient, the YubiKeys included; for anything else `sops secrets/pj.yaml`.
5. Commit, bring it to the Mac, and set `secrets.enable = true` in the hosts that need it.

It worked when `dram doctor` on those hosts prints the three `[ok]` lines.

## What must never be committed, and the guard

**Never** track `~/.config/sops/age/keys.txt` or any copy of it, `*.plain`, `*.plain.yaml`, `~/.config/borgmatic/passphrase`, `~/.ssh/id_*`, `~/.ssh/config.d/*.conf`, or anything under `~/.gnupg`.
The repo's `.gitignore` lists `secrets/**/*.plain` and `*.plain.yaml`; the `sops` edit flow leaves no plaintext behind, and `--init-borg` works in a 0700 temporary directory that is removed on exit.

`bash bin/check.sh` §7 is the guard, run on the Mac before each push and by chapter 3's cadence:

- it fails on any tracked path whose name looks like key material (`id_<anything>`, `*.key`, `*.pem`) or contains `passphrase`, `secret` or `token`, except the sops scaffold it knows (`modules/secrets.nix`, `docs/security/identity/secrets.md`, `secrets/README.md`, `.sops.yaml`, `system/secrets-bootstrap.sh`, `secrets/*.yaml`);
- it fails on any tracked file containing a `BEGIN … PRIVATE KEY` block.

A hit prints `[!] secret-looking tracked files: <paths>` or `[!] private key material in: <paths>`, and the run ends with `N failure(s)`.
Remove the file from the index (`git rm --cached <path>`), add an ignore rule, and if it was ever pushed, treat the secret as leaked and change it.

## Done when

- [ ] `dram doctor` on each host with `secrets.enable = true` prints the three `[ok]` lines of the `secrets` section, and the others print `[i] sops not enabled`
- [ ] `.sops.yaml` lists both YubiKeys (`# yubikey: primary`, `# yubikey: spare`)
- [ ] `age-keygen -y ~/.config/sops/age/keys.txt` on each host equals that host's line in `.sops.yaml`
- [ ] `git ls-files secrets/` lists only `README.md` and `pj.yaml`, and `bash bin/check.sh` passes §7
- [ ] Proton Pass holds each YubiKey's PIV PIN and PUK

## Background

[Secrets](../../security/identity/secrets.md) has the model and its runbook, `modules/secrets.nix` the sops-nix options, `.sops.yaml` the recipients, and [secrets/README.md](../../../secrets/README.md) and `system/secrets-bootstrap.sh --help` the rest.

Decided in [0019](../../../decisions/0019-yubikeys.md) (the YubiKeys as recipients) and [D147](../../../decisions/log.md#d147) (new keys for the fleet after the 2026-10 reinstall).
