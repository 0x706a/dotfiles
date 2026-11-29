# Secure Boot

[Security](../README.md) › [Boot trust](../README.md#boot-trust) › Secure Boot

Secure Boot makes the firmware start only boot files that an enrolled key signed.
It guards against someone who has the machine but not the keys and tampers with the boot chain.
Each Arch [host](../../glossary.md) enforces it with keys I made, and keeps Microsoft's keys and the board maker's beside them.

**Never** enroll mine alone: cabin has no integrated GPU, and its RTX 3080 Ti's option ROM is signed by Microsoft's UEFI CA.
Without Microsoft's keys the screen stays black at POST, the firmware's self-test before anything boots.
That, not Windows, is why Microsoft's keys stay in db now that cabin runs Arch alone.

| | |
|---|---|
| Code | `system/secureboot-setup.sh`, `system/secureboot-test.sh`, `inventory/cabin/secureboot-baseline-2026-10-12.txt` |
| Runs on | every Arch host (`ask` hooks of `dram apply`) |
| Needs | sbctl 0.18 (in `packages/metal.txt`), a systemd-boot and UKI layout at `/efi` from `install/arch-install.sh`, firmware that offers Setup Mode; tested 2026-10 |
| Decided in | [0011](../../../decisions/0011-disk-boot-secure-boot-snapshots.md), [0024](../../../decisions/0024-secure-boot-custody.md) (proposed), and the log rows in [Decisions](#decisions) |

## The keys and who keeps them

The firmware keeps four stores of keys, each an EFI variable:

- PK, the platform key, controls changes to KEK;
- KEK holds the keys allowed to change db and dbx;
- db holds the keys whose signatures may boot;
- dbx holds the hashes and certificates that are revoked.

| Variable | Holds | Kept by | Built |
|---|---|---|---|
| PK | my key | the firmware | yes |
| KEK | my key, Microsoft's KEK CAs 2011 and 2023, MSI's | Arch | yes; mine alone is open ([D71](../../../decisions/log.md#d71)) |
| db | my key, Microsoft's five CAs, MSI's | Arch | yes |
| dbx | 291 hashes, Microsoft's x64 list, where the board's own default list (`dbxDefault`) has 431 | Arch | the union, written from Arch, is open ([D70](../../../decisions/log.md#d70)) |
| boot order | rEFInd first, systemd-boot behind it | Arch's `refind-setup.sh` | yes |
| the firmware | MSI's BIOS by M-Flash only | by hand | yes |
| the TPM | cabin's fTPM holds nothing; lantern's TPM2 holds its disk key | `system/tpm2-enroll.sh` | yes |

sbctl keeps the keys in `/var/lib/sbctl`, a subvolume of its own (`@sbctl`), and they are exported offline.
On cabin, btrbk also copies `@sbctl` to the backup disk in the same box every night ([the backups page](../../operations/backups/README.md)).

`inventory/cabin/secureboot-baseline-2026-10-12.txt` is the state read from Windows on 2026-10-12, when Windows was still on cabin.
It holds each variable's sha256 and certificates, the boot order and the TPM.
Compare a later reading against it.

Since Windows left, only Arch writes db and dbx on cabin.
It writes dbx only once the proposal to restore dbx from Arch is ruled, so until then dbx keeps the hashes Windows' servicing wrote.

## Set it up

Setup Mode is the firmware state with no PK, in which a program may write the key stores.
`secureboot-setup.sh` does the work in this order:

1. It creates the keys if `/var/lib/sbctl` has none.
2. It signs systemd-boot at the source (`systemd-bootx64.efi.signed`) and on the EFI system partition (ESP).
3. It signs and registers the UKIs, and runs `sbctl verify`.
4. In Setup Mode it enrolls my keys with Microsoft's, after you type `microsoft` to confirm. It adds the board's keys when the firmware exports a default db (`dbDefault`).

Out of Setup Mode it prints the firmware steps instead.
OVMF, the VM's firmware, exports no `dbDefault`, and sbctl refuses `--firmware-builtin` there, so the VM gets mine and Microsoft's only.

```sh
sudo bash system/secureboot-setup.sh --dry-run   # what it would sign and enroll
sudo bash system/secureboot-setup.sh             # in Setup Mode: type 'microsoft' to enroll
sudo bootctl status | grep 'Secure Boot'         # prints: Secure Boot: enabled (user)
sudo sbctl verify                                # every file of ours under /efi: signed
```

Setup Mode on MSI's B550 board is in [handbook chapter 1](../../records/handbook/01-install.md), §2.
Set "Provision Factory Defaults" to Disabled before "Delete All Secure Boot Variables", or the board puts its keys back at the next reboot.
Set the "Secure Boot Preset" to Maximum Security, because MSI's default, "Hardware/OS Compatibility", runs unsigned images anyway.

## Prove it is enforced

`sbctl status` and `bootctl` report what the firmware says, which is not proof that it refuses anything.
`system/secureboot-test.sh` proves it for the internal disk:

```sh
sudo bash system/secureboot-test.sh --arm     # an unsigned systemd-boot as a one-time BootNext entry
systemctl reboot                              # an enforcing firmware refuses it and boots the normal entry
sudo bash system/secureboot-test.sh --check   # exit 0: refused (enforcing); 1: the unsigned image ran
```

The removable-media half needs no script: boot the unsigned Arch ISO from the firmware's boot menu, and it must be refused.
Run both again after a BIOS update, a CMOS clear or "Load Defaults", which can reset the preset.
`sbctl status` may still print the MSI quirk `FQ0001`.
sbctl infers it from the board model and cannot verify it, and the test above settles the question.

## Windows

Windows was on cabin from 2026-10-12 to 2026-11-28, on a disk and an ESP of its own.
It changed no Secure Boot variable, no firmware and no boot order by itself.
Its opt-outs, its boot guard and its BitLocker policy are kept at the tag `windows-final` with the rest of the Windows engine.
Microsoft's keys stay enrolled for the GPU's option ROM, as above.

## Firmware rules

These hold for cabin's MSI board:

- The BIOS comes by M-Flash only: LVFS has nothing for this board.
- **Never** "Load Defaults" or a Secure Boot mode change on a whim: the factory keys take mine out of db and stop Arch booting.
- After any BIOS update or CMOS clear, boot Arch first, restore the preset, run `secureboot-setup.sh` again, then `secureboot-test.sh`.
- IOMMU, SVM and NX on: decided, and not set yet ([Open items](../../open.md)).

## When it breaks

| Symptom | Fix |
|---|---|
| no picture at POST after a key change | the GPU's option ROM is not trusted. Power off for 30 s and retry, then clear CMOS, then restore the keys from the firmware's key management and run the Arch scripts again |
| Arch refuses to boot after a BIOS update | the update reset the keys: firmware setup, Setup Mode, then `secureboot-setup.sh` from Arch with Secure Boot off for that one boot |
| `dram doctor --boot` says a file on the ESP is unsigned | `sudo sbctl sign -s <file>`, then `secureboot-setup.sh` |

More: [the boot chain](../../platforms/arch/boot-chain.md) and [handbook chapter 11](../../records/handbook/11-troubleshooting.md).

## Custody of the keys

dbx, the KEK and where `PK.key` and `KEK.key` live wait on a ruling ([decision 0024](../../../decisions/0024-secure-boot-custody.md)), and until then nothing changes them.
db keeps Microsoft's CAs for the GPU's option ROM, so dbx is what keeps their revoked loaders out; daily signing needs only `db.key`.
[Open items](../../open.md) has the trigger.

## Limits

Secure Boot here guards the boot chain against tampering at rest, the case where someone has the machine but not the keys.
It does not protect a running system, and the desktops' disks are not encrypted.
The keys sit on the disk they protect until the proposal to keep `PK.key` and `KEK.key` offline is ruled.

## Decisions

| Decision | Status | Log |
|---|---|---|
| Every kernel boots as a signed UKI, and each snapshot has one of its own | decided 2026-10-10 | [D16](../../../decisions/log.md#d16) |
| Windows opted out of changing Secure Boot, the firmware and the boot order | decided; left with Windows | [D69](../../../decisions/log.md#d69) |
| Restore cabin's dbx from Arch | proposed | [D70](../../../decisions/log.md#d70) |
| Arch's KEK alone, or beside Microsoft's | proposed | [D71](../../../decisions/log.md#d71) |
| `PK.key` and `KEK.key` kept offline | proposed | [D72](../../../decisions/log.md#d72) |
| cabin's firmware by M-Flash only, IOMMU, SVM and NX on, Arch first after an update | decided 2026-10-12 | [D73](../../../decisions/log.md#d73) |
| Windows leaves cabin; the tag `windows-final` keeps its boot guard and BitLocker policy | decided 2026-11-28 | [D222](../../../decisions/log.md#d222) |
| cabin's boot chain is Arch's alone, and Microsoft's keys stay for the GPU | decided 2026-11-28 | [D223](../../../decisions/log.md#d223) |
