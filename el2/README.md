# Automatic EL2 boot on the ThinkPad X13s

On my SC8280XP X13s, the first prompt that needs input is the LUKS passphrase. Ubuntu GRUB selects EFI Shell after three seconds. The shell runs `startup.nsh`, loads [slbounce](https://github.com/TravMurav/slbounce) and then [qebspil](https://github.com/stephan-gh/qebspil), and starts a standalone ARM64 GRUB image. Its embedded configuration boots one kernel with its matching initramfs and EL2 device tree. It never reopens the first menu.

## What I tested

Ubuntu 26.04 arm64, Secure Boot disabled, separate ext4 /boot and FAT EFI system partition, encrypted LVM root, and the [13-patch kernel](https://github.com/herbsmn/linux_ms_dev_kit/tree/x13s-combined-dpu) built as `7.3.8-jg-custom-qcom-x1e-irisgen2-dpu`. The automated boot reported all CPUs at EL2, /dev/kvm present, three remote processors attached, Iris encoder and decoder devices registered, and the HP on DP-2 primary alongside eDP. These checks cover boot and device discovery. They do not benchmark video or VM workloads.

The [test script](prepare-test.sh) is adapted from my working script. It takes machine-specific settings from the environment. The parameterized version has not been boot-tested on other machines.

## Before using this

First verify manual EL2 boot and a working fallback on your own hardware. Keep recovery media available. This setup assumes Secure Boot is already disabled and runs unsigned code before disk unlock. Use only trusted files and disconnect untrusted storage. Keep your existing security settings if this tradeoff is unsuitable.

You need an existing GRUB entry named exactly `EFI Shell` that launches `/EFI/BOOT/shellaa64.efi`, the ARM64 GRUB tools and modules, mokutil, Python 3, and a working set of EFI drivers, TCB binary and firmware. Follow the projects linked above for prerequisites. No binaries are distributed here.

1. In EFI Shell use `map -r` and inspect the mapped volumes. Verify the ESP contains slbounce.efi, qebspilaa64.efi and tcblaunch.exe at its root. My mapping was FS13. Mapping numbers can change with attached devices.
2. Confirm that loading those drivers in that order, exiting the shell and selecting your manual EL2 kernel entry works. Use the kernel arguments from that entry. Do not include the kernel filename, initrd or GRUB commands.
3. From Ubuntu check your mounts and installed kernel. The example assumes you are already running the target kernel.

```bash
findmnt -M /boot
findmnt -M /boot/efi
uname -r
cat /proc/cmdline
```

## Stage and test manually

Review the script first. Run these commands from this directory, substituting your verified values. The script installs the packaged EL2 DTB if missing, builds EFI/x13s/grubel2.efi and writes x13s-test.nsh at the ESP root. It leaves the default entry alone.

```bash
export KVER="$(uname -r)"
export ESP_MAP=FS13
export KERNEL_ARGS='REPLACE_WITH_YOUR_VERIFIED_LINUX_ARGUMENTS'
bash prepare-test.sh
```

Reboot, select EFI Shell and run the following using your verified mapping. Do not load the drivers twice.

```text
FS13:
x13s-test.nsh
```

If a driver fails or GRUB returns, restart and use your original boot path. After login, check the release, EL2, remote processors and display connectors.

```bash
uname -r
sudo journalctl -k -b | grep 'started at EL'
ls -l /dev/kvm
grep -H . /sys/class/remoteproc/remoteproc*/state
grep -H . /sys/class/drm/card*-*/status
```

## Enable automatic startup

Only after the manual test passes, run the block below. It copies the tested script next to the shell executable and adds a separate Ubuntu GRUB settings file. It refuses to replace existing settings or startup scripts. If a check fails, inspect the output and use the recovery steps before rebooting.

```bash
sudo bash <<'SH'
set -eu
esp=/boot/efi
cfg=/etc/default/grub.d/99-x13s-el2.cfg
nsh=$esp/EFI/BOOT/startup.nsh
mountpoint -q "$esp"
test -s "$esp/EFI/BOOT/shellaa64.efi"
test -s "$esp/EFI/x13s/grubel2.efi"
test -s "$esp/x13s-test.nsh"
test ! -e "$esp/startup.nsh"
test ! -e "$nsh"
test ! -e "$cfg"
grep -Fq "menuentry 'EFI Shell'" /boot/grub/grub.cfg
cp "$esp/x13s-test.nsh" "$nsh"
cmp "$esp/x13s-test.nsh" "$nsh"
printf '%s\n' 'GRUB_DEFAULT="EFI Shell"' 'GRUB_TIMEOUT_STYLE=menu' 'GRUB_TIMEOUT=3' > "$cfg"
update-grub
grub-script-check /boot/grub/grub.cfg
grep -F 'set default="EFI Shell"' /boot/grub/grub.cfg
sync
SH
```

Reboot without selecting an entry. Repeat the checks above. The normal LUKS prompt still requires your passphrase.

## Recovery and upgrades

Interrupt the first GRUB countdown to select a known-working entry. For manual EL2, select EFI Shell, press Esc at its startup countdown to skip the script, then use your previously tested manual sequence. If a driver already loaded, restart before trying again.

To undo automatic startup in Ubuntu, move only the two files created by the enable step. With rescue media, first mount the installed system including /boot and its ESP and run the commands inside the installed system's chroot.

```bash
sudo bash <<'SH'
set -eu
mountpoint -q /boot/efi
mv -i /boot/efi/EFI/BOOT/startup.nsh /boot/efi/EFI/BOOT/x13s-disabled.nsh
mv -i /etc/default/grub.d/99-x13s-el2.cfg /etc/default/grub.d/99-x13s-el2.cfg.disabled
update-grub
grub-script-check /boot/grub/grub.cfg
SH
```

The standalone image pins the kernel release, boot UUID and arguments. Keep the working kernel installed. For an upgrade, disable automatic startup, back up and move the old test script and standalone image aside, then stage and test the new release before enabling it. Recheck the EFI mapping if you change peripherals.
