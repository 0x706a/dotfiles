# 2. First login

[Docs](../../README.md) › [Handbook](README.md) › First login

What the greeter and the desktop show on a freshly installed host, and the steps done once per machine because no installer can do them: a key of its own, its state committed back to the Mac, the YubiKeys, an account login, each GUI's first run.
Use it right after chapter 1, and on a host that was reinstalled.
Each step has a command that proves it.

## Before you start

- Chapter 1 is done: the host boots systemd-boot with Secure Boot on, ly logs you in to Hyprland, and `dram doctor` shows only chapter 1 §9's expected warnings.
- Both YubiKeys, the Proton account password, and a terminal on the host (`SUPER+Q`).
- Laptops: the WireGuard `.conf` for this host, exported from the UniFi console ([VPN](../../security/network/vpn.md)).

## 1. The greeter

ly on tty2: the house palette (paper background, ink text), a big clock, the date, and the hostname as the box title, with no animation.
The sessions are Hyprland, or with the gaming role Desktop and Gaming Mode ([Gaming](../../toolchain/profiles/gaming.md)).
There is one Hyprland entry only; a second `Hyprland (uwsm)` means the greeter step did not stick:

```sh
ls /usr/share/wayland-sessions/        # hyprland.desktop (plus dram-*.desktop with the gaming role)
grep '^NoExtract' /etc/pacman.conf     # NoExtract = usr/share/wayland-sessions/hyprland-uwsm.desktop
```

Ctrl+Alt+F1 is a plain text console (`getty@tty1`) when the greeter misbehaves.

## 2. What the desktop shows

The quote wallpaper (an English quote, and a Russian proverb on a second monitor), the bar with a Russian dateline and the `EN`/`RU` word, and within ten seconds the welcome toast: the date, the battery on a laptop, `up since HH:MM`, and the pending-update count.
`SUPER+/` opens the searchable keybind cheatsheet, `SUPER+Q` a terminal, `SUPER+T` the theme picker.
The theme is `washi` (dark) or `washi-day` by the sun; `dram-theme-auto --print` shows today's sunrise and sunset.
The keyboard switches with left `Alt` and left `Shift`, with `SUPER+ALT+SPACE`, or with a click on the `EN`/`RU` word.

```sh
kb-layout.sh status                    # us  (ru after one toggle); in a terminal on the desktop, not over ssh
```

The home folder uses short lowercase names (`modules/desktop.nix`, `xdg.userDirs`).
Apps find them through `~/.config/user-dirs.dirs`: downloads, the file chooser, the Flatpaks' folders.
The links into `/data` come from `dram apply`'s role hooks.

| Folder | Holds |
|---|---|
| `~/documents` | documents; `vault/` and `finance/` after `office-init` (§11) |
| `~/downloads` | downloads (browsers, LocalSend) |
| `~/games` | a link to `/data/games`, with the gaming role: Steam's library `SteamLibrary/` (§11) |
| `~/git` | this repo (`~/git/dotfiles`) and other clones |
| `~/music` | music |
| `~/pictures` | `screenshots/` (`Print` and friends), `wallpapers/` (the quote wall, `SUPER+SHIFT+W`) |
| `~/projects` | your own projects |
| `~/roms` | a link to `/data/emulation/roms`, with the emulation role |
| `~/videos` | `recordings/` (`SUPER+SHIFT+R`); with the creator role a link to `/data/recordings`, OBS's folder |

There is no Desktop, Public or Templates folder.
`dram doctor` names a capitalised folder left from before: move what it holds into the lowercase one, then `rmdir` it.

## 3. This host's own SSH key

git signs every commit (`modules/dev.nix`): with the YubiKey once `keys/ssh.pub` lists one (§5), and until then with this host's own key.
A fresh install has none, so make it before the first commit; it is also what this host uses to reach the others.

1. Make the key; a passphrase from Proton Pass, or Enter for none.
   ```sh
   ssh-keygen -t ed25519 -C "$(id -un)@$(cat /etc/hostname)"
   ```
2. Check that git signs with it.
   ```sh
   git -C ~/git/dotfiles config --get user.signingkey          # ~/.ssh/id_ed25519.pub (or ~/.ssh/id_ed25519_sk.pub once §5 is done)
   ```

## 4. Commit this host's state, and bring it to the Mac

`dram harvest` writes `inventory/<name>/`: the installed packages, enabled units, a few `/etc` copies and a hardware summary, the record `bin/check.sh` compares the manifests with.
The hosts have no git remote: the Mac pulls from them and pushes to them.

Do not push to the host before the Mac has pulled the commits made on it.
A push moves the host's `master` to the Mac's (`git reset --hard` on a branch, `git update-ref` when detached), and the host's own commits stay only in its reflog.
A fresh install is on `master` until its first `dram update`; after that, a host on channel `stable` is detached at its release, and a commit made there is pulled with `HEAD` in place of `master`.

1. Write the record.
   ```sh
   dram harvest                            # prints: [ok] wrote inventory/<name>/ (explicit=N aur=0) and the git status lines
   ```
2. Commit it, with the host file when the installer wrote one (chapter 1 §6, `--roles`); a known host's file is already tracked.
   ```sh
   cd ~/git/dotfiles
   git add inventory/<name> modules/hosts/<name>.nix
   git commit -m "inventory/<name>: first harvest"
   ```
3. On the Mac, pull the commit (`ranger@` for lantern), then check.
   ```sh
   git pull pj@<address>:git/dotfiles master
   bash bin/check.sh
   ```
4. A new desktop host's name goes in the corner of its boot screens, rendered on the Mac with Pillow and the pinned Fraunces once its host file has arrived; until `system/boot-screens/host-marks/<name>/` is committed, `bin/check.sh` §11 fails ([Boot screens](../../design/shell-and-bars/boot-screens.md#use-it)).
   ```sh
   python3 system/boot-screens/gen-boot-assets.py --font <Fraunces.ttf> --name <name>   # on the Mac
   git add system/boot-screens/host-marks/<name>
   git commit -m "boot-screens: <name> in the corner"
   ```

It worked when `bash bin/check.sh` on the Mac passes with the new host.

## 5. The YubiKeys

Once for the fleet, then once per host; [YubiKeys](../../security/identity/yubikeys.md) has every detail and the reasons.
Set each PIN and the PUK into Proton Pass as you go.

On the first rebuilt host only, both keys, at the machine, as your user, each key plugged in alone:

1. Read the firmware: 5.2.3 and later get ed25519-sk, older ones ecdsa-sk; 5.7 and later need a TDES PIV key, which the script handles.
   ```sh
   ykman info
   ```
2. Enrol the first key: OTP off, the FIDO2 PIN, the SSH key, the pam-u2f credential, the age identity.
   ```sh
   dram yubikey enroll primary
   ```
3. Enrol the other.
   ```sh
   dram yubikey enroll spare
   ```
4. Each run ends with four lines headed "now in ~/git/dotfiles": run them here, in this host's checkout; they append the public halves to `keys/` and `.sops.yaml` and commit.
5. On the Mac, `git pull <user>@<address>:git/dotfiles master` and cut a release (chapter 4 §8), so every host gets them.

On every host, after that release, which `dram update` brings:

1. At the keyboard, a key plugged in: `harden.sh` writes sshd's keys file, and `yubikey-setup.sh` asks for a test touch, then turns the second factor on.
   ```sh
   dram apply
   ```
2. Copy the SSH handles onto this host, with the FIDO2 PIN and a touch; git then signs with the key.
   ```sh
   dram yubikey ssh
   ```
3. Check: both keys listed, the signing link, and `second factor ON`.
   ```sh
   dram yubikey status
   ```

lantern also enrolls each key as a second way into its disk, one key plugged in at a time: `sudo bash ~/git/dotfiles/system/fido2-enroll.sh`, twice.
Then read [YubiKeys](../../security/identity/yubikeys.md), "lantern's disk", once: it says which prompt wants which PIN.

From then on sudo, polkit prompts, ly, the console and the lock screen ask for the password and then a touch.
sudo over ssh on a desktop host fails by design: do admin at its keyboard.
To undo the second factor on a host, `sudo bash ~/git/dotfiles/system/yubikey-setup.sh --off`.

## 6. Groups

The re-lab role puts you in `uucp` itself (`system/re-lab-setup.sh`).
Two groups are by hand, where the role is present: `wireshark` (sysadmin) and `docker` (the docker role, cabin).

1. Add the groups whose role this host has.
   ```sh
   sudo usermod -aG wireshark,docker "$(id -un)"
   ```
2. Log out and back in, then check.
   ```sh
   id -nG | tr ' ' '\n' | grep -E '^(wireshark|docker|uucp)$'
   ```

## 7. Proton Mail Bridge

1. Run `protonmail-bridge` once from the drawer (`SUPER+R`) or a terminal, sign in, and close it.
   The account lands in gnome-keyring, and from then on the Home Manager user service serves Thunderbird on `127.0.0.1:1143` (IMAP) and `127.0.0.1:1025` (SMTP).
2. Restart the service and check it.
   ```sh
   systemctl --user restart protonmail-bridge
   systemctl --user is-active protonmail-bridge   # active
   ss -ltn | grep -E ':(1143|1025) '              # two LISTEN lines
   ```

No LISTEN lines means the login did not land in the keyring; `dram doctor`'s login section must say `ly unlocks gnome-keyring via PAM`.

## 8. Browsers: first launch, then the theme

LibreWolf and Thunderbird have no profile until they run once, and `dram theme` links the Letterpress chrome into each profile's `chrome/`.

1. Open each once, add the Proton account to Thunderbird (Bridge IMAP and SMTP above; Gmail and Outlook through OAuth2), and quit both.
2. Apply the theme, and check each profile has its chrome.
   ```sh
   dram theme washi
   ls ~/.librewolf/*/chrome/userChrome.css ~/.thunderbird/*/chrome/userChrome.css   # one path each
   ```

`xdg-mime query default x-scheme-handler/https` prints `librewolf.desktop`.

## 9. Proton Pass

It comes from `[dram]` (desktop role), once the repo is synced (chapter 7).
Open it from the drawer and sign in.
Its desktop entry adds `--password-store=gnome-libsecret`, so the session token sits in the keyring and the app stays signed in across logins.

```sh
grep -c gnome-libsecret ~/.local/share/applications/proton-pass.desktop   # 1
ls -l /opt/proton-pass/chrome-sandbox | cut -c1-10                        # no "s" bit: -rwxr-xr-x
```

## 10. Flatpaks

`system/flatpak-setup.sh`, a `dram apply` hook, installs the apps each role lists in `packages/flatpak/<role>.txt`: the desktop role's Vesktop, LocalSend and Flatseal, and the emulation role's emulators ([Emulation](../../toolchain/profiles/emulation.md)).
Sign in to Vesktop once.

```sh
flatpak list --app --columns=application,origin   # every id from flathub
dram doctor --supply | grep flatpak               # every flatpak app comes from flathub; remotes: flathub only
```

Edits made in Flatseal land in `dotfiles/.local/share/flatpak/overrides/<id>` inside the repo: commit or `git checkout` them ([Flatpak](../../toolchain/packaging/flatpak.md)).

## 11. The roles' first runs

| Role | Once | Guide |
|---|---|---|
| dev | open VSCodium (`codium`) once; Open Remote-SSH arrives with `dram switch` | [Development](../../toolchain/development/README.md) |
| office | `office-init`: `~/documents/vault` and `~/documents/finance` as git repos | [Office](../../toolchain/profiles/office.md) |
| re-lab | `re-lab-tools`: frida-tools, angr and the Ghidra loaders, per user | [RE lab](../../toolchain/profiles/re-lab.md) |
| emulation | the BIOS and ROM files you dumped, into `/data/emulation` | [Emulation](../../toolchain/profiles/emulation.md) |
| gaming | Steam: sign in once in the Desktop session; Settings, Storage, Add Drive, `/data/games`, ⋯, Make Default; Settings, Downloads, "Allow background processing of Vulkan shaders" on; Gaming Mode afterwards | [Gaming](../../toolchain/profiles/gaming.md): where the games live, shader pre-caching |
| ml | a model from the allowlist under `~/models`, then `systemctl --user restart llama-server` | [Development](../../toolchain/development/README.md) |
| recording (campfire) | `rec server-setup`: OBS's websocket on, a password for cabin | [Creator](../../toolchain/profiles/creator.md) |

## 12. VPN, on the laptop

1. Install the client configuration.
   ```sh
   sudo install -m 600 -o root ~/downloads/<host>.conf /etc/wireguard/home.conf
   ```
2. Bring it up, and check for a handshake.
   ```sh
   vpn                                     # = sudo wg-quick up home
   sudo wg                                 # a peer with "latest handshake" and transfer counters
   ```
3. Bring it down.
   ```sh
   vpn-down                                # = sudo wg-quick down home
   ```

Always on: `sudo systemctl enable --now wg-quick@home`.
A desktop on the LAN needs no tunnel.

## 13. Backups

Host-to-host Borg backups and the Mac's nightly pull are off until the NAS arrives: `dram doctor` says `host-to-host backups are paused until the NAS`.
cabin backs itself up to its own SATA disk every night with btrbk, and its first run is by hand (chapter 5 §4).
Elsewhere, what survives a disk is the data pools (`/data/*`, kept across reinstalls) and the git repos pulled to the Mac: this one, `~/documents/vault`, `~/documents/finance`.

## Done when

- [ ] `kb-layout.sh status` flips between `us` and `ru` with left Alt+Shift
- [ ] `inventory/<name>/` (and a new host's `modules/hosts/<name>.nix`) committed and pulled to the Mac
- [ ] a new desktop host: `system/boot-screens/host-marks/<name>/` committed, and `bash bin/check.sh` passes on the Mac
- [ ] `dram yubikey status` lists both keys, the signing link and `second factor ON`
- [ ] `sudo true` asks for the password, then a touch
- [ ] `git log --show-signature -1` after a commit here says `Good "git" signature`
- [ ] `ss -ltn` shows `127.0.0.1:1143` and `127.0.0.1:1025` with Bridge running as a user service
- [ ] `ls ~/.librewolf/*/chrome/userChrome.css ~/.thunderbird/*/chrome/userChrome.css` finds both
- [ ] Proton Pass and Vesktop stay signed in across a logout
- [ ] laptop: `sudo wg` shows a handshake after `vpn`
- [ ] `dram version` answers

## Background

[YubiKeys](../../security/identity/yubikeys.md) has the keys, [Toolchain](../../toolchain/README.md) one app per job and where each is configured, [Keybinds](../../design/shell-and-bars/keybinds.md) every bind, and each script its own `--help`.

Decided in [0019](../../../decisions/0019-yubikeys.md) (the YubiKeys) and [0014](../../../decisions/0014-backups-paused-until-nas.md) (host-to-host backups paused until the NAS).
