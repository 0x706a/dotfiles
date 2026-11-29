# networkmanager

[Security](../../docs/security/README.md) › [Network](../../docs/security/README.md#network) › [NetworkManager](../../docs/security/network/networkmanager.md)

NetworkManager's drop-in for the desktop and laptop hosts, installed into `/etc/NetworkManager/conf.d/`.

## Contents

| File | What it sets |
|---|---|
| `dram.conf` | DNS through systemd-resolved, wpa_supplicant as the Wi-Fi backend, and Wi-Fi power saving off |

## How it is wired here

`system/network-setup.sh`, the desktop role's hook, copies `dram.conf` by name to `/etc/NetworkManager/conf.d/dram.conf`, so this README is never installed.
Headless hosts keep systemd-networkd and take no file from here.
`system/files.tsv` lists it, and `dram doctor` compares the installed copy with this one.
