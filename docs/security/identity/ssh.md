# SSH

[Security](../README.md) › [Identity](../README.md#identity) › SSH

SSH is how I reach every [host](../../glossary.md), and a password typed over it all day was the most concrete exposure on 2026-10-05.
So sshd on every Arch host takes keys only, and a YubiKey's key needs a touch for every login.
The client offers the YubiKey first and falls back to the machine's own key.

| | |
|---|---|
| Code | `system/harden.sh` (its sshd step), `keys/ssh.pub` ([README](../../../keys/README.md)), `dotfiles/.ssh/config` and `dotfiles/.ssh/config.d/` ([README](../../../dotfiles/.ssh/README.md)) |
| Runs on | every Arch host |
| Needs | OpenSSH 8.2 or later with libfido2 for security keys (Arch's `openssh` and `libfido2`, tested 2026-10) |
| Decided in | [0019](../../../decisions/0019-yubikeys.md); resident YubiKey keys with a touch ([D36](../../../decisions/log.md#d36)); cabin-win's keys-only OpenSSH ([D60](../../../decisions/log.md#d60)) and the WSL clones' sshd on `127.0.0.1:2222` left with Windows on 2026-11-28 ([D222](../../../decisions/log.md#d222)), and the tag `windows-final` keeps both |

## The server

`system/harden.sh` writes this drop-in, `/etc/ssh/sshd_config.d/10-keys-only.conf`, and reloads sshd only after `sshd -t` accepts it:

```sshdconfig
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
PubkeyAuthentication yes
AuthorizedKeysFile .ssh/authorized_keys /etc/ssh/authorized_keys.d/%u
PubkeyAuthOptions touch-required
```

sshd reads two keys files.
The first is the host's own `~/.ssh/authorized_keys`: the Mac's software key and any one-off line.
The second, `/etc/ssh/authorized_keys.d/<login>`, is root-owned and holds the YubiKeys' lines of `keys/ssh.pub`.
`harden.sh` rewrites it on every run, so a key deleted from `keys/ssh.pub` is gone from the host at the next run.
`touch-required` makes a security key prove a touch on every login, whatever a key line says.

Two guards keep a host reachable:

- `harden.sh` refuses to switch password logins off while neither keys file holds a key.
  A fresh host cannot lock itself out; copy a key in from the Mac first (`ssh-copy-id`).
- After the reload it reads `sshd -T` and says so when the second keys file is not in effect.
  Arch reads `sshd_config.d/` at the top of `sshd_config`, where the first value wins, so another drop-in could take the setting first.

The firewall admits port 22 from `$LAN` only ([Firewall](../network/firewall.md)).
`dram doctor --supply` warns when `PasswordAuthentication no` is missing from the files; it reads the files, since `sshd -T` needs root.

## The client

`dotfiles/.ssh/config` is linked into `~/.ssh/config` by `modules/cli.nix` on every host:

- It includes `~/.ssh/config.d/*.conf` first, so private per-host settings override its defaults. That directory stays out of git, and only its README is tracked.
- It offers `~/.ssh/id_ed25519_sk` (the YubiKey handle `dram yubikey ssh` links) and then `~/.ssh/id_ed25519`, with `IdentitiesOnly yes`. An absent YubiKey fails at once and ssh moves on.
- It accepts a new host's key and fails hard on a changed one (`StrictHostKeyChecking accept-new`).
- It multiplexes connections (`ControlMaster auto`, sockets in `~/.ssh/sockets`) and never forwards the agent or X11. Nested hosts are reached with `ProxyJump`.

## When it breaks

| Symptom | Check | Fix |
|---|---|---|
| `Permission denied (publickey)` with the key plugged in | `ssh -v <host> 2>&1 \| grep -E 'Offering\|sk-'`; on the host, `dram doctor` | `dram yubikey ssh` restores the handles; on the host, `sudo bash system/harden.sh` when its keys file differs from `keys/ssh.pub` |
| locked out after `harden.sh` | at the console: `grep 'define LAN' system/nftables.conf` against `ip -4 route \| grep -w src` | fix `define LAN` in `system/nftables.conf`, then `sudo bash system/harden.sh` again |
| `Permission denied (publickey)` from a new machine | `dram doctor --supply` shows `PasswordAuthentication no` | a YubiKey needs no host change: `ssh-keygen -K` on the new machine loads the handles every host already accepts. Else append that machine's public key to `~/.ssh/authorized_keys` from a machine that has access |

More symptoms: [handbook chapter 11](../../records/handbook/11-troubleshooting.md).

## Limits

The host's own `~/.ssh/authorized_keys` is not managed: it is the place for the Mac's software key and for one-off lines, and nothing removes a line from it.
A software key there logs in without a touch, so a headless host's SSH takes a touch only while that file holds no software key.
