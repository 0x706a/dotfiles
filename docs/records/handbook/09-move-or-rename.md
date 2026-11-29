# 9. Move or rename a host

[Docs](../../README.md) › [Handbook](README.md) › Move or rename

Two procedures that touch the same facts from different sides.
A move keeps the hostname and changes where the machine lives: time zone, sun position, LAN subnet and addresses, the UniFi gateway.
A rename keeps the house and changes the one string the host file, its harvest, a sops anchor and a key comment are built from.
Both end with `dram doctor` clean.
Backups are paused until the NAS (chapter 5), so neither touches a Borg repository today.

## Before you start

- Every host reachable from the Mac over ssh (`ssh <user>@<address> true` for each host file with an `address`), and a clean tree on the Mac (`git status` prints nothing).
- For a rename: the new name, lowercase, with no dots.
  It becomes a Nix attribute (`<user>@<name>`), a YAML anchor (`&<name>`) and a directory under `inventory/`.

## Move: same hostname, new house

Three things in this repo know where the machines are: the system time zone, `dram.location`, and the LAN subnet with the hosts' static addresses.
Everything else, DNS over TLS and the firewall policy, is the same anywhere.

### 1. Time zone

On each host, as root:

```sh
timedatectl | grep 'Time zone'                       # prints the old zone, e.g. US/Eastern
sudo timedatectl set-timezone America/Chicago        # the new one; nothing printed
timedatectl | grep 'Time zone'                       # prints: Time zone: America/Chicago (CST, -0600)
```

The bar clock, the Russian dateline, the welcome toast and hyprlock all read the system zone, and nothing in the repo stores it.
The Mac's zone is its own setting: System Settings, General, Date & Time.

### 2. Sun position

`dram.location` in `modules/options.nix` is one string `"LAT LON"`, in decimal degrees with east positive, default `"42.36 -71.06"`.
It drives `dram-theme-auto`: `washi-day` by day, `washi` and the night light after sunset.

1. On the Mac, read the current default.
   ```sh
   sed -n 's/.*location = lib.mkOption { type = lib.types.str; default = "\([^"]*\)".*/\1/p' modules/options.nix
   # prints: 42.36 -71.06
   ```
2. Edit the `default = "…"` to the new coordinates (Grand Forks, ND is `"47.92 -97.03"`), commit, and push to every host.
3. On each host, apply it and check.
   ```sh
   dram switch                                          # ends with the generation number
   cat ~/.config/dram/location                          # prints the new pair
   dram-theme-auto --print                              # prints today's sunrise/sunset in the new zone
   ```

### 3. LAN subnet and addresses

The repo holds no address; each one lives where it is used.

| Where | Holds | Changes when |
|---|---|---|
| the Mac's `~/.ssh/config` | a `Host cabin`, `Host lantern` block with each host's `HostName`: what `bin/release.sh`, `bin/push-host.sh` and `bin/sync-dram-repo.sh` dial, through the names in `modules/hosts/*.nix` (`address = "cabin"`) | a host's address changes |
| `/etc/dram/lan.nft` on each host | `define LAN = <subnet>`: ssh and LocalSend are accepted from this subnet only; `system/nftables.conf` includes it, and `system/harden.sh` wrote it once from the subnet it found | the subnet changes |

Keep the addresses, which is the default: reserve each host's old address for it on the new gateway (UniFi, Client Devices, the host, Fixed IP) and keep the subnet.
Nothing changes.

To change them instead:

Do not run these over ssh: the moment the new firewall loads, ssh from the old subnet is dropped.
Run them at each host's own keyboard.

1. On each host, write the new subnet.
   ```sh
   sudo sed -i 's|^define LAN = .*|define LAN = <new subnet>|' /etc/dram/lan.nft
   ```
2. On each host, reload the firewall.
   ```sh
   sudo systemctl restart nftables
   ```
3. On the Mac, write the new `HostName` lines in `~/.ssh/config`, and forget each old address; the host keys are unchanged, so the first connection to a new address only adds a line.
   ```sh
   ssh-keygen -R <old address>
   ```

It worked when `ssh <user>@<host> true` from the Mac exits 0 for each host.
To undo it, write the old subnet back at the host's keyboard and restart nftables again.

### 4. UniFi: WireGuard and reservations

A new gateway is a new WireGuard server.
In the UniFi console (Settings, VPN, VPN Server, WireGuard) create one client per host again and download each `.conf`, then on each host:

```sh
sudo install -m 600 -o root ~/downloads/<host>.conf /etc/wireguard/home.conf
sudo wg-quick down home 2>/dev/null; vpn               # = sudo wg-quick up home
sudo wg                                                 # prints a peer with "latest handshake" a few seconds old
```

cabin stays on the LAN and needs no tunnel; the configuration is for travelling with it ([VPN](../../security/network/vpn.md)).
Reservations are in the same console, Client Devices, each host, Fixed IP, as step 3 decided.

### 5. Verify

```sh
# each host
dram doctor                        # no warnings; the dram section [ok]
# the Mac
bin/release.sh --dry-run           # the push targets list every host at its new address
```

## Rename: same house, new hostname

Everything below is for one host, `OLD` to `NEW`.
Each row is a place the hostname lives.

| # | Where | What has it | Set by |
|---|---|---|---|
| 1 | `/etc/hostname` on the host | the name itself; `dram switch` resolves `<user>@$(cat /etc/hostname)`, and `dram doctor` compares it with `facts.lua` | `hostnamectl set-hostname` |
| 2 | `modules/hosts/OLD.nix` | the file name, which is the flake output `<user>@OLD` by `readDir`, and `hostName = "OLD"` inside it | `git mv` and an edit |
| 3 | `inventory/OLD/` | the harvest directory: `etc/hostname`, `hardware.txt`, the hand-written `README.md` | `git mv`, then `dram harvest` on the host |
| 4 | `.sops.yaml` | the `# host: OLD` marker, the `&OLD` anchor and the `- *OLD` reference; the age key itself is unchanged, so no `updatekeys` | an edit, three lines |
| 5 | `/etc/ly/config.ini` | `box_title = OLD`, the greeter's box | `sudo bash system/ly-setup.sh --anim none`, whose default is `hostname` |
| 6 | `~/.ssh/id_ed25519.pub` | the comment `<user>@OLD`; the key bytes stay | `ssh-keygen -c` |
| 7 | GitHub, UniFi | key titles, the WireGuard client name, the reservation name: cosmetic | by hand |
| 8 | `system/boot-screens/host-marks/OLD/` (a desktop host) | the name drawn in the corner of rEFInd's menu and the Plymouth splash; `bin/check.sh` §11 fails a desktop host without its folder | `gen-boot-assets.py --font <Fraunces.ttf> --name NEW`, and `git rm -r` the OLD folder (`--check` reports it as stale); on the host, the boot-look hook |
| 9 | docs | prose naming the host | `git grep -lw OLD -- docs README.md` |

Do not push the rename to the host before its name is changed there (step 2): `dram switch` builds `<user>@$(cat /etc/hostname)`, and the old name's configuration is gone from the flake.

### 1. The repo, on the Mac

One commit, not pushed yet; the `sed -i ''` form is the Mac's BSD sed, and on a host it is `sed -i`.

```sh
OLD=lantern NEW=laptop                                   # example names
git mv modules/hosts/$OLD.nix modules/hosts/$NEW.nix
sed -i '' "s/hostName = \"$OLD\"/hostName = \"$NEW\"/" modules/hosts/$NEW.nix
git mv inventory/$OLD inventory/$NEW
sed -i '' "s/^  # host: $OLD\$/  # host: $NEW/; s/^  - &$OLD /  - \&$NEW /; s/^          - \*$OLD\$/          - *$NEW/" .sops.yaml
git grep -n -w "$OLD" -- inventory/$NEW docs README.md   # the prose rows; edit by hand
python3 system/boot-screens/gen-boot-assets.py --font <Fraunces.ttf> --name $NEW   # a desktop host: host-marks/NEW/
git rm -r -q system/boot-screens/host-marks/$OLD          # --check lists it as stale until it goes
bash bin/check.sh                                        # §2 and §11 pass; §6 lists any doc path still naming inventory/OLD/
git commit -m "rename $OLD -> $NEW"
```

### 2. The name, on the host

```sh
sudo hostnamectl set-hostname $NEW
cat /etc/hostname                                  # prints: NEW
grep -n "$OLD" /etc/hosts                          # the installer writes 127.0.1.1 <name>: change it to NEW
```

### 3. Push, switch, render again

```sh
# the Mac
bin/push-host.sh <user>@<address>
# the host
dram switch                                        # builds <user>@NEW; ends with the generation number
sudo bash system/ly-setup.sh --anim none           # prints: … box_title NEW
sudo bash system/boot-screens-setup.sh             # a desktop host, or yes when dram apply asks about the boot look: rEFInd and the splash show NEW; the UKIs build once
ssh-keygen -c -C "$(id -un)@$NEW" -f ~/.ssh/id_ed25519   # prints: Comment '<user>@OLD' changed to '<user>@NEW'
dram harvest                                       # writes inventory/NEW/ again (etc/hostname now says NEW); commit it, pull it to the Mac
```

GitHub, Settings, SSH and GPG keys: the entries for this key keep working, since the key is the same; rename their titles.
UniFi: the WireGuard client and the reservation names, if you care.

### 4. Verify

```sh
# the host
dram doctor                        # dram: "facts.lua: host = NEW"; no warnings
git log -1 --show-signature        # "Good "git" signature" after the harvest commit
# the Mac
bin/release.sh --dry-run           # lists NEW among the push targets, no OLD
```

To undo a rename, run it again the other way, `NEW` to `OLD`.

## Done when

- [ ] Move: `timedatectl` on each host and the Mac show the new zone; `cat ~/.config/dram/location` on each host prints the new pair
- [ ] Move: `git grep -n '192\.168\.82'` lists only addresses that are true on the new LAN, or the reservations make the old ones true again
- [ ] Rename: `ls modules/hosts inventory` show the new name and no old one; `grep -c OLD .sops.yaml` prints `0`
- [ ] Both: `dram doctor` on each host prints no `secrets` or `dram` warnings
- [ ] Both: `sudo wg` on the laptop shows a recent handshake, if it travels

## Background

[Secrets](../../security/identity/secrets.md) and [VPN](../../security/network/vpn.md) have the depth; chapter 3 §3 lists what a move touches on each host.
