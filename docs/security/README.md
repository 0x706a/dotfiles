# Security

[Docs](../README.md) › Security

What each machine trusts: two YubiKeys, its own Secure Boot keys next to Microsoft's, a default-deny firewall, and packages that passed the software register.
The Arch hosts carry all of it.
The Windows PCs and the WSL clones carried their part until Windows left on 2026-11-28; the tag `windows-final` keeps it ([D222](../../decisions/log.md#d222)).

| Topic | Covers |
|---|---|
| [Identity](#identity) | the YubiKeys, SSH keys, secrets in sops |
| [Boot trust](#boot-trust) | Secure Boot with my keys and Microsoft's, signed UKIs, lantern's TPM2 unlock |
| [Network](#network) | the nftables firewall, host hardening, DNS over TLS, WireGuard, NetworkManager |
| [Software supply](#software-supply) | the software register, the signed `[dram]` repo, pins, integrity checks |

## Threat model

The hosts sit on a home LAN behind a UniFi gateway and offer nothing to the internet.
The threats that shape these pages are a compromised device on the LAN, a stolen laptop, leaked credentials, and a malicious update to something installed.
A password typed over SSH all day was the most concrete exposure on 2026-10-05, so credentials come first: keys-only SSH, a YubiKey after the password, secrets that never sit in the repo in plaintext.
Disk encryption is on the laptop only.
cabin is a desktop at home, and its disks stay unencrypted ([D3](../../decisions/log.md#d3)).

## Rules

- sshd accepts keys only, and nftables admits SSH from the LAN only (`system/harden.sh`). `dram doctor --supply` warns when either drifts.
- Every installed package has a verdict in `packages/register.tsv` ([0013](../../decisions/0013-software-rules-and-waivers.md)). `bin/check.sh` §15 fails on a name without one, an expired waiver or a forbidden name.
- Secure Boot keeps Microsoft's keys next to mine: cabin's GPU option ROM is signed by Microsoft's UEFI CA ([0011](../../decisions/0011-disk-boot-secure-boot-snapshots.md), [D223](../../decisions/log.md#d223)).
- Both YubiKeys are enrolled for every job, so losing one is a revocation and not a lockout ([0019](../../decisions/0019-yubikeys.md)). `bin/check.sh` §18 checks the public halves in `keys/` and `.sops.yaml`.

## Identity

Who a host believes: the two YubiKeys, the SSH keys that log in, and the secrets the flake decrypts at login.
Every Arch host takes the SSH half, and a host with the desktop role takes the second factor.
lantern also unlocks its disk with a key.
The Mac keeps its own software key.

| Part | What it does | Code | Copy alone |
|---|---|---|---|
| [YubiKeys](identity/yubikeys.md) | enrols each key for SSH, git signing, the second factor after the password, sops, and lantern's disk | `bin/yubikey.sh`, `system/yubikey-setup.sh`, `system/pam-u2f.conf`, `system/u2f-selftest.py`, `system/fido2-enroll.sh`, `keys/` ([README](../../keys/README.md)) | yes: the PAM line and the self-test stand alone; the rest wants the repo's layout |
| [SSH](identity/ssh.md) | keys-only sshd on every host, the YubiKeys' keys in a root-owned keys file, an SSH client that offers the YubiKey first | `system/harden.sh` (its sshd part), `keys/ssh.pub`, `dotfiles/.ssh/` ([README](../../dotfiles/.ssh/README.md)) | yes |
| [Secrets](identity/secrets.md) | sops-nix: one age key per host and per YubiKey, ciphertext in the repo, plaintext only in tmpfs | `modules/secrets.nix`, `.sops.yaml`, `secrets/` ([README](../../secrets/README.md)), `system/secrets-bootstrap.sh` | yes, with your own recipients |

One enrolment puts three credentials on each YubiKey: a resident SSH key, a pam-u2f credential and an age identity.
Their public halves are the repo's: `keys/ssh.pub`, `keys/pam-u2f.txt` and the `# yubikey:` recipients in `.sops.yaml`.
`bin/check.sh` §18 checks that each label appears in all three, so a key enrolled for part of its jobs shows up as a warning.
sshd reads the SSH keys through `system/harden.sh`, PAM reads the credentials through `system/yubikey-setup.sh`, and sops encrypts for every recipient.
Why two keys, and what each protects: [decision 0019](../../decisions/0019-yubikeys.md).
PINs, the PUK and lantern's recovery key live in Proton Pass, outside every machine they unlock.

Enrolling a key and the first login with it: [handbook chapter 2](../records/handbook/02-first-login.md).
Keeping and adding a secret: [handbook chapter 8](../records/handbook/08-secrets.md).
A lost key and the break-glass: [YubiKeys](identity/yubikeys.md).
Removing a host's key and recipient: [handbook chapter 10](../records/handbook/10-teardown.md).

## Boot trust

What an Arch host trusts between power-on and the greeter: firmware holding my Secure Boot keys next to Microsoft's, a signed rEFInd and systemd-boot, and a signed UKI per kernel.
lantern also unlocks its disk with the TPM2, bound to the Secure Boot state.
The keys, the revocation list, the firmware and the boot order are Arch's alone: since 2026-11-28 no other OS shares a machine with it ([D223](../../decisions/log.md#d223)).

| Part | What it does | Code | Copy alone |
|---|---|---|---|
| [Secure Boot](boot-trust/secure-boot.md) | creates the keys, signs systemd-boot and the UKIs, enrolls my keys and Microsoft's in Setup Mode | `system/secureboot-setup.sh` | yes, with sbctl and a systemd-boot and UKI layout at `/efi` |
| [Enforcement test](boot-trust/secure-boot.md#prove-it-is-enforced) | proves the firmware refuses an unsigned image from the internal disk | `system/secureboot-test.sh` | yes |
| TPM2 unlock | binds lantern's LUKS2 volume to PCR 7 and a PIN, adds a recovery key, rebuilds the UKIs | `system/tpm2-enroll.sh` | yes, with `install/lib/luks.sh` and a LUKS2 volume |
| cabin's baseline | the key and servicing state read from Windows on 2026-10-12, the reference for every later change | `inventory/cabin/secureboot-baseline-2026-10-12.txt` | no: cabin's own |

The TPM2 unlock's other half, a YubiKey as the backup unlock, is on the [YubiKeys](identity/yubikeys.md#lanterns-disk) page.
The boot chain itself (rEFInd in front, systemd-boot behind it, snapshots as boot entries) is a Platforms page: [the boot chain](../platforms/arch/boot-chain.md).

`dram apply` runs `uki-presets.sh` before `secureboot-setup.sh`, so a new kernel's UKI exists before anything signs it.
sbctl's own pacman and mkinitcpio hooks re-sign every registered file after an update, and systemd-boot is signed at the source, so `bootctl update` stays signed.
`tpm2-enroll.sh` needs Secure Boot on first, because PCR 7 measures the Secure Boot state and means nothing without it.
`fido2-enroll.sh` runs after it and keeps the TPM2 slot at priority `prefer`.
All three are `ask` hooks of `dram apply` (`system/apply-hooks.tsv`): a mistake there costs a boot, so nothing runs them unasked.
Why systemd-boot with signed UKIs, why Microsoft's keys stay, and why only the laptop is encrypted: [decision 0011](../../decisions/0011-disk-boot-secure-boot-snapshots.md) and [D3](../../decisions/log.md#d3).

Firmware settings and the first enrolment: [handbook chapter 1](../records/handbook/01-install.md), §2 and §8.
A host that will not boot: [handbook chapter 11](../records/handbook/11-troubleshooting.md) and [the boot chain](../platforms/arch/boot-chain.md).
After a BIOS update, a CMOS clear or "Load Defaults": the [firmware rules](boot-trust/secure-boot.md#firmware-rules).
`dram doctor --boot` checks the live state: Secure Boot enforcing, a UKI per kernel and `sbctl verify`.

## Network

How a host meets the network: a default-deny firewall that admits SSH and LocalSend from the LAN only, a hardened kernel and sshd, DNS over TLS, WireGuard home from outside, and NetworkManager on the machines I sit at.
Every Arch host on its own hardware takes the firewall and the hardening; hosts with the desktop role take NetworkManager.

| Part | What it does | Code | Copy alone |
|---|---|---|---|
| [Firewall](network/firewall.md) | default-deny nftables: SSH and LocalSend from the LAN, one file per role opening, Docker's forwarding | `system/nftables.conf` | yes, after setting `define LAN` to your subnet |
| [Host hardening](network/hardening.md) | installs the firewall, makes sshd keys-only, sets sysctl limits, DNS over TLS, faillock and sudo, the greeter's no-empty-password rule | `system/harden.sh` | yes, on Arch |
| [DNS](network/dns.md) | Quad9 over TLS (opportunistic); LLMNR and mDNS off | `system/harden.sh` | yes |
| [VPN](network/vpn.md) | WireGuard to the UniFi gateway, with no account anywhere | the `vpn` and `vpn-down` aliases in `modules/shell.nix` | yes |
| [NetworkManager](network/networkmanager.md) | NetworkManager on desktops and laptops, systemd-networkd and iwd on headless hosts | `system/network-setup.sh`, `system/networkmanager/dram.conf` | yes |

`harden.sh` installs `nftables.conf`, the sshd drop-in and resolved's DNS-over-TLS file in one run, so the firewall and the server it guards change together.
A role that takes traffic in writes its own file into `/etc/nftables.d/` (the recorder's OBS and SRT, Steam Remote Play, libvirt's DHCP and DNS), and the ruleset includes every file there.
NetworkManager hands its DNS servers to systemd-resolved (`dns=systemd-resolved`), so DNS over TLS holds on every network a laptop joins.
The firewall resets only its own table, so WireGuard's and Docker's tables survive a reload.

Running `harden.sh` the first time: [handbook chapter 1](../records/handbook/01-install.md).
After a move to a new subnet: [handbook chapter 3](../records/handbook/03-cadence.md) ("After a move").
Locked out, no Wi-Fi, a refused connection: [handbook chapter 11](../records/handbook/11-troubleshooting.md), §5.

### archlinux.org from the home LAN

Since 2026-10-10 one address refuses this LAN: `archlinux.org` and `www.archlinux.org` (209.126.35.79) accept the TCP connection and close it before any data.
DNS, IPv6 and TLS are not the cause, and every other Arch service answers: the mirrors, the AUR, the wiki, `security.archlinux.org` and the key servers.
The likeliest cause is a ban of the home WAN address at Arch's front end; a test from a phone's hotspot, then the gateway's threat filter, would settle it.
What it costs: reflector cannot fetch the mirror status, so `install/mirrorlist` ships a fixed list and reflector's failure is not fatal; and Arch's news is read from another network before a big update.
`arch-audit` and `pacman-key` keep working.

## Software supply

What gets onto a host, and through which channel: Arch's signed repos, my own signed `[dram]` repo for everything that came from the AUR, verified Flatpaks from Flathub, and Nix packages pinned by `flake.lock`.
Every installed name has a verdict against three rules, and every download the repo makes itself is pinned by a hash, a commit or a key.

| Part | What it does | Code | Copy alone |
|---|---|---|---|
| [Register](software-supply/register.md) | one verdict per installed name against FOSS, Origin and Community, and the waivers | `packages/register.tsv`, `bin/check-register.py` | yes: the checker, with your own rows |
| [Integrity](software-supply/integrity.md) | asks whether what is on disk is what the packages shipped, and whether a binary could have come from its source | `dram doctor --supply`, `bin/repro.sh` | `bin/repro.sh` yes, on Arch |
| [Pins](software-supply/pins.md) | lists every download the repo makes and what pins it | `flake.lock`, `install/iso.pin`, `install/nix-install.sha256`, `pkgbuilds/*/PIN`, `.github/workflows/` | the pattern, not the pins |

The `[dram]` repo itself (the vendored recipes, the build chroot, the signing key) is a Toolchain page: [packaging](../toolchain/packaging/README.md) and `pkgbuilds/README.md`.

The register decides what may be installed, the pins fix which bytes arrive, and integrity checks what landed.
`bin/check.sh` runs the register's check (§15) and the `[dram]` manifest and pins (§12, `dram pkgs check`) on every run, on the Mac too.
`dram update` ends with `dram doctor --brief`, which runs the supply checks on the host.
The rules: [decision 0013](../../decisions/0013-software-rules-and-waivers.md); the own repo: [decision 0005](../../decisions/0005-own-package-repo.md).

Adding or removing a package, and its register row: [handbook chapter 7](../records/handbook/07-packages.md).
Monthly: `bin/repro.sh` on a host, and the register's `pass-flag` rows and waivers that come due ([handbook chapter 3](../records/handbook/03-cadence.md)).

### The channels

| Channel | What guards it | Left open |
|---|---|---|
| Arch's core, extra, multilib | pacman checks every package and database signature against Arch's keyring; mirrors from a shipped list (`install/mirrorlist`) | a signature proves who signed, not what is inside ([Integrity](software-supply/integrity.md#limits)) |
| `[dram]`, my own repo | every AUR recipe vendored into `pkgbuilds/`, its diff read on every bump; built in a clean chroot on cabin; signed; `SigLevel = Required DatabaseRequired`; listed above `[core]`, and `dram pkgs check` refuses a name that shadows an official package | the trust is in the git history of `pkgbuilds/` and the chroot build, not in the key |
| the AUR | never built on a host: a package from the AUR is vendored into `pkgbuilds/`, and no AUR helper is installed ([decision 0005](../../decisions/0005-own-package-repo.md)) | |
| Flathub | verified apps only, least-privilege overrides, no other remote; `dram doctor --supply` checks the remotes | Flatpak is a sandbox, not provenance |
| Nix | `flake.lock` pins every input by revision and hash; binaries come from `cache.nixos.org` under its signing key | |
| vendor self-updaters: Steam, the Jagex Launcher, Spotify | waived ([Register](software-supply/register.md#waivers)) | their binaries are trusted at launch, not at install |
| update plumbing: `checkupdates`, reflector, arch-audit, the keyring sync | read-only; pacman still checks every signature | |
| CI (`.github/workflows/`) | every action pinned to a commit, `shfmt` checked against its release checksums before it runs | |

A recipe update shows its diff in `dram pkgs update`, and that diff gets read.
What would have caught every AUR incident of 2025 and 2026: an unexplained extra file in `source=`, any change to an `.install` file, `sudo`, `/tmp`, `npm install` or `curl` in a build or install step, and a maintainer change on a package you did not expect to change.

## Decisions

| Record | Decision | Topic |
|---|---|---|
| [0011](../../decisions/0011-disk-boot-secure-boot-snapshots.md) | btrfs and snapper, signed UKIs, Secure Boot with sbctl and Microsoft's keys | Boot trust |
| [0013](../../decisions/0013-software-rules-and-waivers.md) | Every package passes three rules or carries a waiver | Software supply |
| [0019](../../decisions/0019-yubikeys.md) | Two YubiKeys for SSH, the second factor, secrets and lantern's disk | Identity |

The smaller decisions are rows of the [decision log](../../decisions/log.md), each with its ID.
