#!/usr/bin/env bash
# Sourced, not run: where the VM tests run and how they start QEMU there, so that
# tests/install-vm.sh, bootstrap-vm.sh, rollback-vm.sh, gaming-vm.sh and upgrade-rehearsal.sh
# make the choice once (tests/README.md). On the Mac it is what the tests always did:
# Homebrew's QEMU emulating x86_64 under TCG, Homebrew's edk2 firmware, ~/vm-bench. On Linux
# with a /dev/kvm this user can open (cabin), it is KVM with the host's own CPU, Arch's
# edk2-ovmf in /usr/share/edk2/x64 and /data/vm/bench on the work pool's nodatacow subvolume.
#
#   vm_accel_ok <word>          0 when <word> is tcg or kvm (a test's --accel)
#   vm_host_init <accel> <mib>  <accel>: tcg, kvm, or "" for kvm where /dev/kvm opens and tcg
#                               elsewhere; <mib>: the test's memory under TCG. Sets VM_ACCEL
#                               (tcg|kvm); VM_QEMU_ACCEL, QEMU's -accel and -cpu words (an
#                               array); VM_SMP and VM_MEM, 4 vCPUs and <mib> under TCG, 8 and
#                               twice <mib> under KVM; VM_DIR, DRAM_VM_DIR or the default above;
#                               VM_FW_CODE and VM_FW_SECURE, OVMF without and with Secure Boot
#                               (the secure build needs -machine q35,smm=on and the words in
#                               VM_FW_SECURE_ARGS); VM_FW_VARS, the empty variable store each
#                               VM copies. Returns 1 with a line on stderr when kvm was asked
#                               for and cannot run here, or the firmware is missing.
#   vm_banner                   the accelerator, CPU, vCPUs and memory, for a header line
#   vm_need <cmd>...            returns 1 with a line on stderr naming the first command
#                               missing and where it comes from
#   vm_workdir <dir>            mkdir -p <dir>; returns 1 with the fix when it cannot
#   vm_tar_repo <dir> <out>     a tar of the working tree <dir>, .git included; on the Mac
#                               without the AppleDouble ._* files, which git reads as broken
#                               pack indexes (GNU tar on Linux writes none)
#
# Bash 3.2 or later. Each test keeps its own flags, steps and checks.
# see: tests/README.md

# shellcheck disable=SC2034 # the VM_* settings are read by the tests that source this file

vm_accel_ok() {
  case "${1:-}" in
    tcg | kvm) return 0 ;;
  esac
  return 1
}

vm_host_init() {
  local want="${1:-}" mib="${2:-4096}" os fw f
  os="$(uname -s)"
  if [ -z "$want" ]; then
    want=tcg
    [ "$os" = Linux ] && [ -r /dev/kvm ] && [ -w /dev/kvm ] && want=kvm
  fi
  if [ "$want" = kvm ]; then
    [ "$os" = Linux ] || {
      echo "vm-host: KVM needs Linux, and this is $os: use --accel tcg" >&2
      return 1
    }
    [ -r /dev/kvm ] && [ -w /dev/kvm ] || {
      echo "vm-host: /dev/kvm is missing or not open to $(id -un) (SVM off in the firmware, or kvm_amd not loaded): use --accel tcg" >&2
      return 1
    }
    VM_ACCEL=kvm
    VM_QEMU_ACCEL=(-accel kvm -cpu host)
    VM_SMP=8
    VM_MEM=$((mib * 2))
  else
    VM_ACCEL=tcg
    VM_QEMU_ACCEL=(-accel "tcg,thread=multi" -cpu max)
    VM_SMP=4
    VM_MEM="$mib"
  fi
  if [ "$os" = Darwin ]; then
    fw=/opt/homebrew/share/qemu
    VM_FW_CODE="$fw/edk2-x86_64-code.fd"
    VM_FW_SECURE="$fw/edk2-x86_64-secure-code.fd"
    VM_FW_VARS="$fw/edk2-i386-vars.fd"
    VM_DIR="${DRAM_VM_DIR:-$HOME/vm-bench}"
  else
    fw=/usr/share/edk2/x64
    VM_FW_CODE="$fw/OVMF_CODE.4m.fd"
    VM_FW_SECURE="$fw/OVMF_CODE.secboot.4m.fd"
    VM_FW_VARS="$fw/OVMF_VARS.4m.fd"
    VM_DIR="${DRAM_VM_DIR:-/data/vm/bench}"
  fi
  # shellcheck disable=SC2054 # one QEMU word, its commas QEMU's own
  VM_FW_SECURE_ARGS=(-global driver=cfi.pflash01,property=secure,value=on)
  for f in "$VM_FW_CODE" "$VM_FW_SECURE" "$VM_FW_VARS"; do
    [ -f "$f" ] || {
      echo "vm-host: no firmware $f (brew install qemu on the Mac; edk2-ovmf on Arch, from the sysadmin role)" >&2
      return 1
    }
  done
  return 0
}

vm_banner() {
  local cpu
  cpu="${VM_QEMU_ACCEL[3]}"
  printf '%s (-cpu %s, %s vCPUs, %s MiB)' "$VM_ACCEL" "$cpu" "$VM_SMP" "$VM_MEM"
}

vm_need() {
  local c
  for c in "$@"; do
    command -v "$c" >/dev/null 2>&1 && continue
    case "$c" in
      qemu-system-x86_64 | qemu-img) echo "vm-host: $c is missing (brew install qemu on the Mac; qemu-base on Arch, from the sysadmin role)" >&2 ;;
      swtpm) echo "vm-host: swtpm is missing (brew install swtpm on the Mac; swtpm on Arch, from the sysadmin role)" >&2 ;;
      expect) echo "vm-host: expect is missing (macOS ships it; on Arch: sudo pacman -S expect)" >&2 ;;
      bsdtar) echo "vm-host: bsdtar is missing (macOS ships it as tar; libarchive on Arch)" >&2 ;;
      *) echo "vm-host: $c is missing" >&2 ;;
    esac
    return 1
  done
  return 0
}

vm_workdir() {
  mkdir -p "$1" 2>/dev/null && [ -w "$1" ] && return 0
  echo "vm-host: cannot write $1: make it yours (sudo install -d -o $(id -un) $1) or set DRAM_VM_DIR" >&2
  return 1
}

vm_tar_repo() {
  if [ "$(uname -s)" = Darwin ]; then
    COPYFILE_DISABLE=1 tar --no-xattrs --no-mac-metadata -C "$1" -cf "$2" .
  else
    tar -C "$1" -cf "$2" .
  fi
}
