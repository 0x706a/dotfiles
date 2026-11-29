# DNS

[Security](../README.md) › [Network](../README.md#network) › DNS

DNS turns names into addresses, and DNS over TLS keeps the names a host asks for away from the network it is on.
Every Arch [host](../../glossary.md) asks Quad9, over TLS where the server offers it.
It falls back to plain DNS when encryption fails, so a hotel or captive network still resolves.
LLMNR and mDNS, which answer name queries on the local network, are off.

| | |
|---|---|
| Code | `system/harden.sh` (step 3) writes `/etc/systemd/resolved.conf.d/dot.conf`; `system/networkmanager/dram.conf` |
| Runs on | every Arch host |
| Needs | systemd-resolved |
| Decided in | written 2026-10-05 |

## Arch

```ini
[Resolve]
DNS=9.9.9.9#dns.quad9.net 149.112.112.112#dns.quad9.net 2620:fe::fe#dns.quad9.net 1.1.1.1#cloudflare-dns.com
FallbackDNS=1.0.0.1#cloudflare-dns.com
DNSOverTLS=opportunistic
DNSSEC=no
LLMNR=no
MulticastDNS=no
```

LLMNR and mDNS are spoofing surfaces on a hostile network, and these hosts need neither.
Set `MulticastDNS=resolve` only to reach the homelab by `.local` names.
NetworkManager hands the servers it learns to resolved (`dns=systemd-resolved`), so the same file holds on every network a laptop joins.

```sh
resolvectl status | grep -E 'DNS Servers|DNSOverTLS'   # Quad9 first, DNSOverTLS=opportunistic
resolvectl query archlinux.org                          # answers through resolved
```

## Limits

Opportunistic means a network that blocks port 853, or a server that does not offer TLS, gets plain DNS without a warning.
The host does not validate DNSSEC (`DNSSEC=no`); Quad9 validates on its side.
