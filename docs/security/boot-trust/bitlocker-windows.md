# BitLocker on Windows

[Security](../README.md) › [Boot trust](README.md) › BitLocker on Windows

cabin-win's disk is the one disk on cabin that will be encrypted: a TPM-and-PIN protector on C:, the data volumes unlocked by it, and a 48-digit recovery password in Proton Pass.
The policy is declared in the host file and converges with everything else; turning BitLocker on is a step by hand at the console, the last of the boot hardening ([D75](../../../decisions/log.md#d75)).
Nothing in the build encrypts a volume.

| | |
|---|---|
| Code | the `bitlocker-*` registry values in `windows/hosts/cabin-win.nix` and `windows/hosts/thermos.nix`; `PreventDeviceEncryption` beside them |
| Runs on | cabin-win; thermos from its reset, with C: alone to encrypt |
| Needs | Windows 11 Pro, a TPM 2.0 (cabin's AMD fTPM), Secure Boot on; the policy converged first |
| Decided in | [D3](../../../decisions/log.md#d3) (Arch's disks stay unencrypted), [D75](../../../decisions/log.md#d75), [0024](../../../decisions/0024-secure-boot-custody.md) |

## The policy

Every value sits under `HKLM\SOFTWARE\Policies\Microsoft\FVE` (`VolumeEncryption.admx`), and `manage-bde` and `Enable-BitLocker` obey it:

| What | Values |
|---|---|
| a TPM and a startup PIN, nothing less | `UseAdvancedStartup` 1, `EnableBDEWithNoTPM` 0, `UseTPM` 0 (TPM alone not allowed), `UseTPMPIN` 1 (required), `UseTPMKey` 0, `UseTPMKeyPIN` 0 |
| the PIN | `UseEnhancedPin` 1 (letters allowed; the pre-boot keyboard is US), `MinimumPIN` 8 |
| the cipher | `EncryptionMethodWithXtsOs` 7 and `EncryptionMethodWithXtsFdv` 7: XTS-AES-256 |
| recovery | `OSRecovery` 1, `OSRecoveryPassword` 2 (a 48-digit password required), `OSRecoveryKey` 0, `OSManageDRA` 0, `OSActiveDirectoryBackup` 0, `OSRequireActiveDirectoryBackup` 0, `OSHideRecoveryPage` 0 |
| DMA | `DisableExternalDMAUnderLock` 1: cabin's board reports no Kernel DMA Protection, so a new DMA device plugged into a locked PC gets no access |
| left unset | `OSAllowSecureBootForIntegrity` and `OSPlatformValidation_UEFI`: Windows picks the PCR profile, and `manage-bde -protectors -get C:` shows which |

`PreventDeviceEncryption` = 1 stays beside them: Windows' automatic device encryption would encrypt with the TPM alone and park the recovery key in a Microsoft account.

## Why PCR 7 is unavailable here, and why that is fine

BitLocker binds its key to PCR 7 (the Secure Boot policy) only when every signing authority measured before Windows' boot manager is the Windows Production CA.
On cabin the GPU's option ROM is signed by the Microsoft UEFI CA 2011, and Arch's own certificate sits in `db`, so msinfo32 reports *PCR7 Configuration: Binding Not Possible* and BitLocker falls back to PCR 0 (the firmware), 2 (option ROMs), 4 (the boot manager's binaries) and 11 (BitLocker's own access control).
Microsoft's word on it: "Windows remains protected when BitLocker uses either the PCR 0, 2, 4, 11 profile or the PCR 7, 11 profile."

What that means on this dual boot:

- Arch changing the KEK, `db` or `dbx` touches PCR 7 only: no recovery prompt.
- rEFInd never runs in Windows' chain (`dram boot-to windows` sets BootNext to Windows' own entry, [D66](../../../decisions/log.md#d66)), so PCR 4 holds Windows' boot manager alone; the boot guard reordering `BootOrder` is not measured in 0, 2, 4 or 11.
- A BIOS flash (PCR 0), a GPU VBIOS update (PCR 2) or the KB5025885 boot-manager replacement (PCR 4; Microsoft: "some devices may go into BitLocker recovery") can prompt for the recovery password. Suspend first (below).
- Arch can no longer read the MX500's NTFS volumes (dislocker aside); Arch's own disks stay unencrypted ([D3](../../../decisions/log.md#d3)), so nothing on Arch changes.

Order of the boot hardening ([0024](../../../decisions/0024-secure-boot-custody.md)): the `dbx` and KEK decisions first, BitLocker last.

## Turn it on, once, at the console

The policy must have converged first (`dram doctor` shows the machine document in its state), and the PIN is typed on a US layout:

```powershell
Enable-BitLocker -MountPoint C: -EncryptionMethod XtsAes256 -TpmAndPinProtector -Pin (Read-Host -AsSecureString) -SkipHardwareTest
Add-BitLockerKeyProtector -MountPoint C: -RecoveryPasswordProtector      # the 48 digits -> Proton Pass, before the restart
manage-bde -protectors -get C:                                           # expect PCR Validation Profile: 0, 2, 4, 11
Enable-BitLocker -MountPoint D: -EncryptionMethod XtsAes256 -RecoveryPasswordProtector
Enable-BitLocker -MountPoint F: -EncryptionMethod XtsAes256 -RecoveryPasswordProtector
Enable-BitLocker -MountPoint G: -EncryptionMethod XtsAes256 -RecoveryPasswordProtector
Enable-BitLockerAutoUnlock -MountPoint D:
Enable-BitLockerAutoUnlock -MountPoint F:
Enable-BitLockerAutoUnlock -MountPoint G:
```

Each data volume's recovery password goes to Proton Pass too, under the volume's letter and label.
`Get-BitLockerVolume` shows the encryption progress; it finishes in the background, and the PC may restart meanwhile.

## Suspend before firmware work

Before a BIOS update (M-Flash), a GPU VBIOS update, a boot-manager update Windows announces, or any change in the firmware's setup:

```powershell
manage-bde -protectors -disable C: -RebootCount 1     # BitLocker resumes by itself after one restart
```

The recovery password stays within reach either way; a prompt without it means the volume is lost.
The [firmware rules](secure-boot.md#firmware-rules) and [when it breaks](secure-boot.md#when-it-breaks) on the Secure Boot page hold here too.

## Limits

- Protection at rest only: a running, unlocked Windows is as readable as before; Memory Integrity and the firewall are the running system's guards.
- The TPM is Windows' alone on cabin; Arch's disks are not encrypted and will not be ([D3](../../../decisions/log.md#d3)).
- A kernel driver loaded by a game runs with Windows' keys available, as every driver does.
