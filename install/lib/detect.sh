#!/usr/bin/env bash
# Hardware detection helpers. Sourced by bootstrap.sh; safe to source directly
# for inspection:  bash -c '. install/lib/detect.sh && detect_report'

detect_cpu() { # -> amd | intel | unknown
  local v
  v=$(awk -F': ' '/^vendor_id/{print $2; exit}' /proc/cpuinfo 2>/dev/null)
  case "$v" in
    AuthenticAMD) echo amd ;;
    GenuineIntel) echo intel ;;
    *) echo unknown ;;
  esac
}

detect_gpus() { # -> space-separated list of: nvidia intel amd
  # Match PCI VENDOR IDs on display-class devices (class 03xx), never names:
  # "Intel" also matches audio/USB controllers, and an AMD CPU box with an NVIDIA
  # card has "Advanced Micro Devices" all over lspci. 10de=NVIDIA 1002=AMD 8086=Intel.
  local out=""
  while read -r line; do
    case "$line" in
      *'[10de:'*) out="$out nvidia" ;;
      *'[1002:'*) out="$out amd" ;;
      *'[8086:'*) out="$out intel" ;;
    esac
  done < <(lspci -nn 2>/dev/null | grep -E '\[03[0-9a-f]{2}\]')
  echo "$out" | tr ' ' '\n' | grep -v '^$' | sort -u | tr '\n' ' ' | sed 's/ $//'
}

detect_form_factor() { # -> laptop | desktop
  # A battery is the most reliable signal; chassis type is the fallback.
  local b
  for b in /sys/class/power_supply/BAT*; do
    [ -e "$b" ] && {
      echo laptop
      return
    }
  done
  case "$(cat /sys/devices/virtual/dmi/id/chassis_type 2>/dev/null)" in
    8 | 9 | 10 | 11 | 14 | 30 | 31 | 32) echo laptop ;;
    *) echo desktop ;;
  esac
}

detect_nvidia_open_ok() { # -> yes | no
  # nvidia-open requires Turing (TU1xx) or newer. Older cards need nvidia-dkms.
  # Heuristic on the marketing name; conservative — says "no" when unsure.
  local n
  n=$(lspci 2>/dev/null | grep -i 'nvidia' | head -1)
  case "$n" in
    *GA1* | *GA2* | *AD1* | *TU1* | *GB2* | *GH1*) echo yes ;;
    *) echo no ;;
  esac
}

detect_boot_mode() { [ -d /sys/firmware/efi ] && echo uefi || echo bios; }

detect_root_spec() { # what the bootloader needs for root=
  local src uuid
  src=$(findmnt -no SOURCE /)
  case "$src" in
    /dev/mapper/* | /dev/*Vg* | /dev/*vg*) echo "$src" ;; # LVM: use the device path
    *)
      uuid=$(findmnt -no UUID /)
      echo "UUID=$uuid"
      ;; # plain: use UUID
  esac
}

detect_report() {
  printf '  CPU vendor .......... %s\n' "$(detect_cpu)"
  printf '  GPU(s) .............. %s\n' "$(detect_gpus)"
  printf '  nvidia-open usable .. %s\n' "$(detect_nvidia_open_ok)"
  printf '  Form factor ......... %s\n' "$(detect_form_factor)"
  printf '  Boot mode ........... %s\n' "$(detect_boot_mode)"
  printf '  root= spec .......... %s\n' "$(detect_root_spec)"
  printf '  Hostname ............ %s\n' "$(cat /etc/hostname 2>/dev/null)"
  printf '  Kernels installed ... %s\n' "$(ls /usr/lib/modules 2>/dev/null | tr '\n' ' ')"
}
