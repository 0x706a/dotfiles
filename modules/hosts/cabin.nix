{ ... }:

# cabin: the desktop, AMD/NVIDIA, with every role but the opt-in ml-cuda (inventory/cabin/README.md).
#   CPU: AMD Ryzen 9 5950X (16C)   GPU: NVIDIA GA102 RTX 3080 Ti (nvidia-open, prebuilt)
#   Disks (all four Arch's, decisions/0029-cabin-four-disks.md):
#     NVMe 1 2 TB  ESP, system pool 512 GiB, data pool (games, emulation, recordings)
#     NVMe 2 2 TB  the work pool (VMs, ML, containers, scratch)
#     SATA 2 TB    dram-backup at /backup: btrbk's nightly copies (the local-backup role)
#     SATA 1 TB    dram-bulk at /data/bulk: archives, libraries, a second Steam library
#     (system/disks-setup.sh mounts the SATA pair; system/sata-disk.sh lays one out again)
#   Boot: UEFI -> rEFInd -> a signed UKI (systemd-boot behind it: the fallback and snapshot
#         entries) -> Plymouth -> ly@tty2 -> Hyprland
#   Kernels: linux + linux-lts (prebuilt nvidia-open-lts)
#   No battery, no lid switch, no panel backlight.
#
# Everything this host needs follows from the flags below (modules/options.nix):
#   isLaptop = false  -> no lid.sh, waybar without the battery module (modules/laptop.nix)
#   gpu = "nvidia"    -> NVIDIA Wayland env, 10 GB shader cache, gamemode.ini (modules/gpu.nix)
{
  dram = {
    hostName = "cabin";
    user = "pj";
    roles = [ "desktop" "gaming" "emulation" "dump-kit" "creator" "recording" "re-lab" "sysadmin" "dev" "docker" "ml" "college" "office" "chat" "telephony" "builder" "local-backup" ];   # one line: install/lib/roles.sh reads it with grep (decisions/0009)
    address = "cabin";   # the Mac's ssh name for it (the LAN's DNS or ~/.ssh/config): bin/release.sh, bin/push-host.sh pj@cabin
    # sops-nix off until this install's age key is in .sops.yaml (docs/security/identity/secrets.md)
    secrets.enable = false;
    isLaptop = false;
    gpu = "nvidia";
    # Battle.net and Hytale, whose waivers (D216, D219) name this host alone (D221)
    gaming.waivedLaunchers = true;
  };
}
