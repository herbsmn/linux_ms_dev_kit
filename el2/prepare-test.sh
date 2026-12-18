#!/bin/bash
# Run with bash as your regular user. Only three new files are installed.
set -euo pipefail
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C
die() { echo "Stopped: $*" >&2; exit 1; }
[[ $EUID != 0 && $(uname -m) == aarch64 ]] || die "Run as your regular user on the X13s."
k=${KVER:?Set KVER to your verified kernel release}
map=${ESP_MAP:?Set ESP_MAP to the verified EFI mapping without colon}
args=${KERNEL_ARGS:?Set KERNEL_ARGS to your manual EL2 kernel arguments}
[[ $k =~ ^[a-zA-Z0-9._+-]+$ && $map =~ ^FS[0-9]+$ ]] || die "Check release and EFI mapping"
[[ $args == *root=* && $args =~ ^[a-zA-Z0-9_./:,+=@\ -]+$ ]] || die "Review kernel arguments. Only simple literal arguments supported."
uuid=$(findmnt -n -o UUID -M /boot)
[[ $uuid =~ ^[a-fA-F0-9-]+$ ]] || die "Expected separate /boot with filesystem UUID"
[[ $(findmnt -n -o FSTYPE -M /boot/efi) == vfat ]] || die "Expected FAT ESP at /boot/efi"
dt=sc8280xp-lenovo-thinkpad-x13s-el2-iris-gen2.dtb
esp=/boot/efi
src=/usr/lib/linux-image-$k/qcom/$dt
dest=/boot/dtbs/$k/qcom/$dt
efi=$esp/EFI/x13s/grubel2.efi
nsh=$esp/x13s-test.nsh
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
for tool in grub-mkstandalone grub-script-check mokutil python3; do
    command -v "$tool" >/dev/null || die "Missing $tool"
done
sudo -v
[[ $(findmnt -n -o UUID -M /boot) == "$uuid" ]] || die "Unexpected /boot"
mokutil --sb-state | grep -F 'SecureBoot disabled' || die "Check Secure Boot"
for f in "$src" "/boot/vmlinuz-$k" "/boot/initrd.img-$k" "$esp"/{slbounce.efi,qebspilaa64.efi,tcblaunch.exe,EFI/BOOT/shellaa64.efi} /usr/lib/grub/arm64-efi/fdt.mod; do
    sudo test -s "$f" || die "Missing $f"
done
for f in "$efi" "$nsh" "$esp/startup.nsh" "$esp/EFI/BOOT/startup.nsh"; do
    if sudo test -e "$f"; then die "Already exists: $f"; fi
done
if sudo test -e "$dest"; then
    sudo cmp "$src" "$dest" || die "Different DTB already present"
fi
cat > "$tmp/grub.cfg" <<CFG
echo 'X13s EL2 test - $k'
if search --no-floppy --fs-uuid --set=root $uuid; then
    if linux /vmlinuz-$k $args; then
        if initrd /initrd.img-$k; then
            if devicetree /dtbs/$k/qcom/$dt; then
                boot
            fi
        fi
    fi
fi
echo 'EL2 test boot failed. Restart and use the original GRUB menu.'
CFG
grub-script-check "$tmp/grub.cfg"
grub-mkstandalone -O arm64-efi -d /usr/lib/grub/arm64-efi \
    --modules="part_gpt ext2 search search_fs_uuid linux fdt boot normal echo" \
    --locales="" --fonts="" --themes="" -o "$tmp/grubel2.efi" \
    "boot/grub/grub.cfg=$tmp/grub.cfg"
python3 - "$tmp/grubel2.efi" <<'PY'
import sys,struct
from pathlib import Path
b=Path(sys.argv[1]).read_bytes()
p=struct.unpack_from('<I',b,60)[0]
if b[:2]!=b'MZ' or b[p:p+6]!=b'PE\0\0\x64\xaa' or struct.unpack_from('<H',b,p+92)[0]!=10:
    sys.exit("Unexpected ARM64 EFI application header")
print("ARM64 EFI header verified")
PY
cat <<'NSH' | sed -e "s/FS13/$map/g" -e 's/$/\r/'  > "$tmp/x13s-test.nsh"
@echo -off
if not exist FS13:\EFI\x13s\grubel2.efi then
  echo Check FS13 mapping
  exit /b 1
endif
if not exist FS13:\tcblaunch.exe then
  echo Missing tcblaunch.exe
  exit /b 1
endif
if not exist FS13:\qebspilaa64.efi then
  echo Missing qebspilaa64.efi
  exit /b 1
endif
echo Loading slbounce
load FS13:\slbounce.efi
if not %lasterror% == 0 then
  echo slbounce failed - restart
  exit /b 1
endif
echo Loading qebspil
load FS13:\qebspilaa64.efi
if not %lasterror% == 0 then
  echo qebspil failed - restart
  exit /b 1
endif
FS13:\EFI\x13s\grubel2.efi
echo EL2 boot returned - restart
NSH
echo "Embedded GRUB configuration and test script"
cat "$tmp/grub.cfg" "$tmp/x13s-test.nsh"
copy_new() {
    sudo mkdir -p "$(dirname "$2")"
    sudo cp --update=none -- "$1" "$2"
    sudo cmp -- "$1" "$2"
    echo "Verified $2"
}
copy_new "$src" "$dest"
copy_new "$tmp/grubel2.efi" "$efi"
copy_new "$tmp/x13s-test.nsh" "$nsh"
sync
echo "Test files ready. Boot settings unchanged."
