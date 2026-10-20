#!/usr/bin/env bash
# usage: windows-vm.sh --iso PATH [--dir DIR] [--timeout MIN] [--converge] [--keep] [--dry-run]
#
# Installs Windows 11 in a KVM VM the way cabin gets it (docs/platforms/windows/README.md): UEFI from the
# Secure Boot build of OVMF, a TPM 2.0 (swtpm), the ISO as a SATA CD, and
# install/windows/autounattend.xml with dram-windows\ on a FAT USB stick. Only the answer
# file's windowsPE Setup block (between its dram:pe markers) is swapped, for a generic Pro
# key and the VM's one disk, so the test runs unattended; specialize and oobeSystem run as
# written. The stick is removable, as the real one must be: Setup reads autounattend.xml
# only from removable drives (the iODD's SSD is fixed; 2026-10-11). It carries what the real
# stick carries: firstlogon.ps1, the unit sshd-keys-only as units\sshd-keys-only.ps1, and as
# authorized_keys the public half of a key made for this run, so the first logon's OpenSSH
# section runs too. A vm-test file on the stick makes firstlogon.ps1 copy its log there and
# power off; this script then reads the log. It passes when the first logon finished with no
# warning at all. "Press any key to boot from CD" is answered over the QEMU monitor; a
# screenshot every 2 minutes lands in DIR/shots/ (PNG). Runs on cabin: /dev/kvm, the
# sysadmin role's qemu-base, edk2-ovmf, swtpm and mtools, dosfstools from base, python3,
# openssh.
#
# --converge goes on to a converged PC. The VM boots again from its disk with its sshd at
# 127.0.0.1:2222, and bin/push-windows.sh cabin-win --to pj@127.0.0.1 --apply puts this
# commit's release on it; DRAM_WIN_SSH carries the port (as -o Port, since scp takes the same
# words and reads -p as "keep times"), the run's key and a known_hosts of the run's own. The VM
# restarts once (Windows Sandbox's and WSL's features turn on only then) and dram apply runs
# again. Then dram doctor -Json may warn about nothing but the boot guard (the VM has no
# rEFInd) and the units no PC converges alone, each named in VM_ALONE below with its reason.
# For it the stick's vm-test holds a throwaway password, which firstlogon.ps1 sets in place
# of the sign-out and in where pj sets one. The checkout must be clean and its render
# current, as for any push; the VM is left running after a failed converge, for a look.
#
#   --iso PATH      the Windows 11 ISO (required)
#   --dir DIR       work directory, writable, no spaces (default /data/vm/dram-tests/windows)
#   --timeout MIN   give up after MIN minutes: the install, and each apply (default 120)
#   --converge      then push cabin-win's release to the VM, converge it, read its doctor
#   --keep          keep the VM disk after a pass (it is always kept after a failure)
#   --dry-run       print the VM's answer-file block and the QEMU commands; run nothing
#   -h, --help      this text
#
# exit: 0 pass · 1 the install, the first logon or the converge failed, or a tool is missing · 2 bad usage
# see: docs/platforms/windows/README.md, install/windows/, tests/README.md

ISO="" DIR=/data/vm/dram-tests/windows TIMEOUT=120 KEEP=0 DRY=0 CONVERGE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --iso)
      ISO="${2:-}"
      shift
      ;;
    --dir)
      DIR="${2:-}"
      shift
      ;;
    --timeout)
      TIMEOUT="${2:-}"
      shift
      ;;
    --converge) CONVERGE=1 ;;
    --keep) KEEP=1 ;;
    --dry-run) DRY=1 ;;
    -h | --help)
      sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      sed -n '2s/^# \{0,1\}//p' "$0" >&2
      exit 2
      ;;
  esac
  shift
done
[ -n "$ISO" ] && [ -n "$DIR" ] && [[ "$TIMEOUT" =~ ^[0-9]+$ ]] && [[ ! "$DIR" =~ [[:space:]] ]] || {
  sed -n '2s/^# \{0,1\}//p' "$0" >&2
  exit 2
}

set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ANSWER="$REPO/install/windows/autounattend.xml"
SCRIPT="$REPO/install/windows/dram-windows/firstlogon.ps1"
UNIT="$REPO/windows/units/sshd-keys-only.ps1"
CODE=/usr/share/edk2/x64/OVMF_CODE.secboot.4m.fd
VARS=/usr/share/edk2/x64/OVMF_VARS.4m.fd
PORT=2222
KEY="$DIR/test_key"
W='C:\ProgramData\dram'
# the units no PC converges alone, so the VM may leave them out of their state: the WSL clone
# is built by wsl.ps1, which asks for the clone's password at the PC, and the receive task
# waits on it; the Jagex installer waits for clicks on a signed-in desktop
VM_ALONE=(wsl-distro-present wsl-receive-task jagex-launcher)
say() { printf '\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
ok() { printf '\033[1;32m[ok]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die() {
  printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2
  exit 1
}

# the answer file with its dram:pe block replaced: a generic Pro key (KMS client keys only
# pick the edition; nothing is activated) and the VM's single disk, wiped
vm_answer() {
  python3 - "$ANSWER" <<'PY'
import re, sys
s = open(sys.argv[1], encoding="utf-8").read()
block = """<!-- dram:pe-begin (tests/windows-vm.sh: unattended) -->
    <component name="Microsoft-Windows-Setup" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <UserData>
        <ProductKey>
          <Key>VK7JG-NPHTM-C97JM-9MPGT-3V66T</Key>
          <WillShowUI>Never</WillShowUI>
        </ProductKey>
        <AcceptEula>true</AcceptEula>
      </UserData>
      <DiskConfiguration>
        <Disk wcm:action="add">
          <DiskID>0</DiskID>
          <WillWipeDisk>true</WillWipeDisk>
          <CreatePartitions>
            <CreatePartition wcm:action="add"><Order>1</Order><Type>EFI</Type><Size>300</Size></CreatePartition>
            <CreatePartition wcm:action="add"><Order>2</Order><Type>MSR</Type><Size>16</Size></CreatePartition>
            <CreatePartition wcm:action="add"><Order>3</Order><Type>Primary</Type><Extend>true</Extend></CreatePartition>
          </CreatePartitions>
          <ModifyPartitions>
            <ModifyPartition wcm:action="add"><Order>1</Order><PartitionID>1</PartitionID><Format>FAT32</Format><Label>System</Label></ModifyPartition>
            <ModifyPartition wcm:action="add"><Order>2</Order><PartitionID>2</PartitionID></ModifyPartition>
            <ModifyPartition wcm:action="add"><Order>3</Order><PartitionID>3</PartitionID><Format>NTFS</Format><Label>Windows</Label><Letter>C</Letter></ModifyPartition>
          </ModifyPartitions>
        </Disk>
      </DiskConfiguration>
      <ImageInstall>
        <OSImage>
          <InstallTo><DiskID>0</DiskID><PartitionID>3</PartitionID></InstallTo>
        </OSImage>
      </ImageInstall>
    </component>
    <!-- dram:pe-end -->"""
out, n = re.subn(r"<!-- dram:pe-begin -->.*?<!-- dram:pe-end -->", lambda m: block, s, flags=re.S)
if n != 1:
    sys.exit("autounattend.xml: no dram:pe markers")
sys.stdout.write(out)
PY
}

# shellcheck disable=SC2054 # QEMU options are comma-separated
VM=(qemu-system-x86_64 -name dram-windows-test
  -machine q35,smm=on,accel=kvm -cpu host,hv_relaxed,hv_spinlocks=0x1fff,hv_vapic,hv_time -smp 8 -m 8192
  -global driver=cfi.pflash01,property=secure,value=on
  -drive "if=pflash,format=raw,unit=0,file=$CODE,readonly=on"
  -drive "if=pflash,format=raw,unit=1,file=$DIR/vars.fd"
  -chardev "socket,id=chrtpm,path=$DIR/swtpm.sock" -tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis,tpmdev=tpm0
  -drive "file=$DIR/disk.qcow2,if=none,id=d0,format=qcow2,cache=unsafe" -device ide-hd,drive=d0,bus=ide.0,bootindex=1
  -vga std -display none -monitor "unix:$DIR/monitor.sock,server,nowait"
  -daemonize -pidfile "$DIR/qemu.pid")
# the install: the ISO and the stick, and the network as QEMU gives it
# shellcheck disable=SC2054
QEMU=("${VM[@]}"
  -drive "file=$ISO,if=none,id=cd0,media=cdrom,readonly=on" -device ide-cd,drive=cd0,bus=ide.1,bootindex=0
  -device qemu-xhci,id=xhci -drive "file=$DIR/usb.img,if=none,id=u0,format=raw" -device usb-storage,bus=xhci.0,drive=u0,removable=on
  -netdev user,id=n0 -device e1000e,netdev=n0)
# the converge: the disk alone, its sshd forwarded to 127.0.0.1:$PORT on this host only
# shellcheck disable=SC2054
QEMU2=("${VM[@]}" -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22" -device e1000e,netdev=n0)
# ssh and scp to the VM as bin/push-windows.sh connects to a PC, plus the run's own key and
# known_hosts; no ~/.ssh/config (-F /dev/null), and no password prompt (BatchMode)
SSHOPTS="-F /dev/null -o Port=$PORT -i $KEY -o IdentitiesOnly=yes -o BatchMode=yes -o UserKnownHostsFile=$DIR/known_hosts -o GlobalKnownHostsFile=/dev/null"
# shellcheck disable=SC2206 # SSHOPTS is a list of options, split into words (no spaces in DIR)
SSH=(ssh -n $SSHOPTS -o HostKeyAlias=cabin-win -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10
  -o ServerAliveInterval=30 -o ControlMaster=no -o ControlPath=none -o LogLevel=ERROR)

if [ "$DRY" -eq 1 ]; then
  say "the VM's windowsPE Setup block (the rest of $ANSWER as written)"
  vm_answer | sed -n '/dram:pe-begin/,/dram:pe-end/p'
  say "the VM: the install"
  printf '%q ' "${QEMU[@]}"
  echo
  if [ "$CONVERGE" -eq 1 ]; then
    say "the VM: the converge"
    printf '%q ' "${QEMU2[@]}"
    echo
    say "the push"
    echo "DRAM_WIN_SSH='$SSHOPTS' bin/push-windows.sh cabin-win --to pj@127.0.0.1 --apply"
    echo "then, after a restart: ${SSH[*]} pj@127.0.0.1 powershell ... $W\\dram.ps1 apply; and ... doctor -Json"
  fi
  exit 0
fi

# one HMP command over the monitor socket
mon() {
  python3 - "$DIR/monitor.sock" "$1" <<'PY'
import socket, sys, time
s = socket.socket(socket.AF_UNIX)
s.settimeout(3)
s.connect(sys.argv[1])
try:
    s.recv(4096)
except OSError:
    pass
s.sendall((sys.argv[2] + "\n").encode())
time.sleep(0.4)
try:
    s.recv(65536)
except OSError:
    pass
s.close()
PY
}
# 0 when an ssh server answers at 127.0.0.1:$PORT with its banner (QEMU's forward accepts the
# connection even while nothing listens in the VM, then closes it)
banner() {
  python3 - "$PORT" <<'PY'
import socket, sys
try:
    s = socket.create_connection(("127.0.0.1", int(sys.argv[1])), timeout=5)
    s.settimeout(10)
    sys.exit(0 if s.recv(64).startswith(b"SSH-") else 1)
except OSError:
    sys.exit(1)
PY
}

say "preflight"
[ -r /dev/kvm ] && [ -w /dev/kvm ] || die "/dev/kvm is not usable (KVM off in the firmware?)"
for t in qemu-system-x86_64 qemu-img swtpm mkfs.fat mcopy mmd python3 ssh-keygen; do
  command -v "$t" >/dev/null || die "$t missing (the sysadmin role's VM kit: dram apply)"
done
for f in "$CODE" "$VARS" "$ANSWER" "$SCRIPT" "$UNIT" "$ISO"; do [ -r "$f" ] || die "cannot read $f"; done
mkdir -p "$DIR" 2>/dev/null && [ -w "$DIR" ] || die "$DIR is not writable: sudo install -d -o $(id -un) -g $(id -gn) $DIR"
[ ! -s "$DIR/qemu.pid" ] || ! kill -0 "$(cat "$DIR/qemu.pid")" 2>/dev/null || die "a test VM is already running (pid $(cat "$DIR/qemu.pid"))"
if [ "$CONVERGE" -eq 1 ]; then
  # what the push needs (bin/push-windows.sh's own checks, made before the hour of install)
  for t in ssh scp git timeout curl bsdtar; do command -v "$t" >/dev/null || die "$t missing (bin/push-windows.sh needs it)"; done
  [ -z "$(git -C "$REPO" status --porcelain)" ] || die "uncommitted changes in $REPO: the release pushed is this commit; commit first"
  out="$(bash "$REPO/bin/render-windows.sh" --check 2>&1)" || die "the render is stale: $out"
  ! banner || die "something answers at 127.0.0.1:$PORT already: the VM's sshd goes there"
fi
ok "KVM, the VM kit, the ISO ($(du -h "$ISO" | cut -f1)) and $DIR"

say "the answer-file stick, the disk, the firmware variables and the TPM"
rm -rf "$DIR/shots" "$DIR/tpm" "$DIR/usb.img" "$DIR/disk.qcow2" "$DIR/vars.fd" "$DIR/firstlogon.log" "$DIR"/*.sock "$DIR"/*.pid \
  "$KEY" "$KEY.pub" "$DIR/known_hosts" "$DIR/vm-test" "$DIR/push.log" "$DIR/apply2.log" "$DIR/doctor.json"
mkdir -p "$DIR/shots" "$DIR/tpm"
vm_answer >"$DIR/autounattend.xml" || die "could not build the VM's answer file"
ssh-keygen -q -t ed25519 -N '' -C dram-vm-test -f "$KEY" || die "ssh-keygen failed"
if [ "$CONVERGE" -eq 1 ]; then
  # the throwaway password firstlogon.ps1 sets in place of the owner's sign-out and in
  python3 -c 'import secrets, string; print("password=" + "".join(secrets.choice(string.ascii_letters + string.digits) for _ in range(24)))' >"$DIR/vm-test"
else
  : >"$DIR/vm-test"
fi
mkfs.fat -C -n DRAMWIN "$DIR/usb.img" 65536 >/dev/null || die "mkfs.fat failed"
if ! { mcopy -i "$DIR/usb.img" "$DIR/autounattend.xml" ::/autounattend.xml \
  && mmd -i "$DIR/usb.img" ::/dram-windows ::/dram-windows/units \
  && mcopy -i "$DIR/usb.img" "$SCRIPT" "$DIR/vm-test" ::/dram-windows/ \
  && mcopy -i "$DIR/usb.img" "$KEY.pub" ::/dram-windows/authorized_keys \
  && mcopy -i "$DIR/usb.img" "$UNIT" ::/dram-windows/units/; }; then
  die "could not fill the stick"
fi
qemu-img create -q -f qcow2 "$DIR/disk.qcow2" 80G || die "qemu-img failed"
cp "$VARS" "$DIR/vars.fd" || die "no OVMF variables"
start_tpm() {
  swtpm socket --tpm2 --tpmstate "dir=$DIR/tpm" --ctrl "type=unixio,path=$DIR/swtpm.sock" \
    --log "file=$DIR/swtpm.log" --pid "file=$DIR/swtpm.pid" --terminate --daemon
}
start_tpm || die "swtpm did not start"
ok "stick (autounattend.xml; dram-windows\\: firstlogon.ps1, vm-test, authorized_keys, units\\sshd-keys-only.ps1), 80 GB disk, OVMF Secure Boot, TPM 2.0"

# screendump writes PPM; the PNG is what an image viewer can open
shot() {
  local n
  n="$DIR/shots/$(date +%H%M%S)"
  mon "screendump $n.ppm" 2>/dev/null || return 0
  sleep 1
  [ -s "$n.ppm" ] || return 0
  python3 - "$n.ppm" "$n.png" <<'PY' && rm -f "$n.ppm"
import struct, sys, zlib
d = open(sys.argv[1], "rb").read()
f, i = [], 0
while len(f) < 4:
    while d[i:i + 1].isspace():
        i += 1
    j = i
    while not d[j:j + 1].isspace():
        j += 1
    f.append(d[i:j])
    i = j
i += 1
w, h = int(f[1]), int(f[2])
px = d[i:i + w * h * 3]
raw = b"".join(b"\0" + px[y * w * 3:(y + 1) * w * 3] for y in range(h))
c = lambda t, b: struct.pack(">I", len(b)) + t + b + struct.pack(">I", zlib.crc32(t + b) & 0xFFFFFFFF)
open(sys.argv[2], "wb").write(b"\x89PNG\r\n\x1a\n" + c(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                              + c(b"IDAT", zlib.compress(raw, 6)) + c(b"IEND", b""))
PY
}

say "boot (Setup, its reboots, OOBE, the first logon; up to $TIMEOUT minutes)"
"${QEMU[@]}" || die "QEMU did not start"
# "Press any key to boot from CD or DVD" shows 2-5 s after start, for 5 s; under KVM Setup
# itself is up within ~15 s, and an Enter there presses its Cancel button (first run,
# 2026-10-11) - so only the first 10 seconds get keys
for _ in $(seq 1 10); do
  sleep 1
  mon "sendkey ret" 2>/dev/null
done
shot
start=$(date +%s) last=$start
while kill -0 "$(cat "$DIR/qemu.pid" 2>/dev/null)" 2>/dev/null; do
  now=$(date +%s)
  if [ $((now - start)) -ge $((TIMEOUT * 60)) ]; then
    shot
    kill "$(cat "$DIR/qemu.pid")" 2>/dev/null
    die "no power-off after $TIMEOUT minutes: see $DIR/shots/ (the newest is the last screen)"
  fi
  if [ $((now - last)) -ge 120 ]; then
    shot
    last=$now
    printf '  %3d min\n' $(((now - start) / 60))
  fi
  sleep 10
done
ok "the VM powered off after $((($(date +%s) - start) / 60)) minutes"

say "the first logon's log"
mcopy -n -i "$DIR/usb.img" ::/dram-windows/firstlogon.log "$DIR/firstlogon.log" 2>/dev/null \
  || die "no log on the stick: the first logon never finished (see $DIR/shots/)"
sed 's/^/  /' "$DIR/firstlogon.log"
grep -q '== done:' "$DIR/firstlogon.log" || die "the log stops before its end"
bad="$(grep -F '[!]' "$DIR/firstlogon.log" || true)"
[ -z "$bad" ] || die "first logon warnings: $bad"
ok "Windows installed from $ISO with the answer file, and its first logon passed"
if [ "$CONVERGE" -eq 0 ]; then
  if [ "$KEEP" -eq 0 ]; then rm -f "$DIR/disk.qcow2" "$DIR/vars.fd"; else ok "VM disk kept: $DIR/disk.qcow2"; fi
  exit 0
fi

# --- the converge -------------------------------------------------------------------------------
# a failed converge leaves the VM up, so what failed can be read on it
left_up() {
  printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2
  echo "    the VM runs on, its disk kept: ssh $SSHOPTS -o HostKeyAlias=cabin-win pj@127.0.0.1 (cmd.exe; dram doctor, the logs in $W)" >&2
  echo "    stop it: kill \$(cat $DIR/qemu.pid)" >&2
  exit 1
}
# wait until pj can log in with the run's key (sshd answers early in a boot; the logon needs
# the rest of Windows up), up to 20 minutes
wait_login() {
  local i
  for i in $(seq 1 120); do
    if banner && "${SSH[@]}" pj@127.0.0.1 whoami 2>/dev/null | grep -qi 'pj'; then return 0; fi
    [ "$i" = 1 ] && printf '  waiting for sshd at 127.0.0.1:%s' "$PORT"
    printf '.'
    sleep 10
  done
  echo
  return 1
}
# dram.ps1 on the VM, as the push runs it (one powershell -File with nothing after it but its words)
DRAM="powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $W\\dram.ps1"

say "the converge: the VM again, from its disk, its sshd at 127.0.0.1:$PORT"
rm -f "$DIR"/*.sock "$DIR"/*.pid
start_tpm || die "swtpm did not start again"
"${QEMU2[@]}" || die "QEMU did not start again"
wait_login || left_up "no ssh login as pj with the run's key within 20 minutes (the first logon's OpenSSH section: $DIR/firstlogon.log)"
echo
# without a key, the server must offer nothing else: "Permission denied (publickey)"
deny="$(ssh -n -F /dev/null -o Port="$PORT" -o BatchMode=yes -o PubkeyAuthentication=no -o UserKnownHostsFile="$DIR/known_hosts" \
  -o GlobalKnownHostsFile=/dev/null -o HostKeyAlias=cabin-win -o ConnectTimeout=10 pj@127.0.0.1 exit 2>&1)"
case "$deny" in
  *"Permission denied (publickey)"*) ;;
  *) left_up "sshd takes more than keys after the first logon: $deny" ;;
esac
ok "pj logs in with the key the stick carried, and sshd offers keys only"

say "bin/push-windows.sh cabin-win --to pj@127.0.0.1 --apply (up to $TIMEOUT minutes)"
# the apply exits 1 for the units in VM_ALONE; the doctor below is the judge
DRAM_WIN_SSH="$SSHOPTS" timeout "$((TIMEOUT * 60))" bash "$REPO/bin/push-windows.sh" cabin-win --to pj@127.0.0.1 --apply 2>&1 | tee "$DIR/push.log"
rc=${PIPESTATUS[0]}
[ "$rc" = 0 ] || [ "$rc" = 1 ] || left_up "the push stopped with exit $rc (124: $TIMEOUT minutes passed): $DIR/push.log"
grep -q '^==> dram apply' "$DIR/push.log" || left_up "the push never reached dram apply: $DIR/push.log"

say "a restart, then dram apply again (the features that wait for a restart)"
"${SSH[@]}" pj@127.0.0.1 "shutdown /r /t 5" >/dev/null 2>&1
for _ in $(seq 1 60); do
  banner || break
  sleep 5
done
wait_login || left_up "no ssh login after the restart within 20 minutes"
echo
timeout "$((TIMEOUT * 60))" "${SSH[@]}" pj@127.0.0.1 "$DRAM apply" 2>&1 | tr -d '\r' >"$DIR/apply2.log"
rc=${PIPESTATUS[0]}
sed 's/^/  /' "$DIR/apply2.log" | tail -40
[ "$rc" != 124 ] || left_up "the second apply took more than $TIMEOUT minutes: $DIR/apply2.log"

say "dram doctor -Json"
"${SSH[@]}" pj@127.0.0.1 "$DRAM doctor -Json" 2>/dev/null | tr -d '\r' >"$DIR/doctor.json"
verdict=0
python3 - "$DIR/doctor.json" "${VM_ALONE[@]}" <<'PY' || verdict=1
import json, re, sys
lines = [l for l in open(sys.argv[1], encoding="utf-8", errors="replace").read().splitlines() if l.lstrip().startswith("{")]
if not lines:
    sys.exit("  no JSON from dram doctor -Json")
d = json.loads(lines[-1])
alone = set(sys.argv[2:])
left, applied = [], []
for c in d.get("checks", []):
    if c.get("status") != "warn":
        continue
    sec, what = c.get("section", ""), c.get("check", "")
    if sec == "boot":
        print("  accepted, the VM has no rEFInd: " + what)
        continue
    if sec == "documents":
        m = re.search(r"\(exit -?\d+\): (.+)$", what)
        units = [u.strip() for u in m.group(1).split(",")] if m else []
        if units and all(u in alone for u in units):
            print("  accepted, no PC converges these alone: " + what)
            continue
    if sec == "release" and re.search(r"^the last apply \(.*\) exited ", what):
        applied.append(what)  # the units above fail the apply; the checks name anything else
        continue
    left.append(c)
for w in applied:
    print("  accepted, the apply's exit for the units above: " + w)
for c in left:
    print("  [!] %s: %s%s" % (c.get("section"), c.get("check"), ("\n      fix: " + c["fix"]) if c.get("fix") else ""))
print("  doctor: %d warning(s), %d drift; %d left once the VM's own are set aside" % (d.get("warnings", 0), d.get("drift", 0), len(left)))
sys.exit(1 if left else 0)
PY
[ "$verdict" = 0 ] || left_up "the doctor found drift a converged PC has none of (above; $DIR/doctor.json)"
ok "the doctor: no drift but the VM's own"

say "power off"
"${SSH[@]}" pj@127.0.0.1 "shutdown /s /t 0" >/dev/null 2>&1
for _ in $(seq 1 60); do
  kill -0 "$(cat "$DIR/qemu.pid" 2>/dev/null)" 2>/dev/null || break
  sleep 5
done
kill -0 "$(cat "$DIR/qemu.pid" 2>/dev/null)" 2>/dev/null && mon quit 2>/dev/null
if [ "$KEEP" -eq 0 ]; then rm -f "$DIR/disk.qcow2" "$DIR/vars.fd"; else ok "VM disk kept: $DIR/disk.qcow2"; fi
ok "Windows from the stick to a converged cabin-win build, with no hand step but what no PC can do alone"
