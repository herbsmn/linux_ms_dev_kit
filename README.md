# ThinkPad X13s · Iris Gen2 and suspend on Linux 7.3.8

Experimental patches for the Lenovo ThinkPad X13s (Snapdragon SC8280XP), tested on Ubuntu arm64 with an existing EL2 boot setup. All three branches start at [Jens Glathe’s 7.3.8 commit `171a81ffe`](https://github.com/jglathe/linux_ms_dev_kit/commit/171a81ffe567b7a6374810d783ef351ba12b216a).

**For suspend testing alone, use `x13s-suspend-fixes`.** It changes only the X13s board device tree. For hardware video acceleration, use the dedicated Gen2 DTB with either Iris branch. The combined series includes all nine changes.

| Branch | Scope | Pinned review and download |
|---|---|---|
| [x13s-iris-gen2](https://github.com/herbsmn/linux_ms_dev_kit/tree/x13s-iris-gen2) | Iris Gen2 and the EL2 DTB target | [7 commits](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...d05ceecf5c547b3955bf9652c7a92176c4458bc6) · [patch](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...d05ceecf5c547b3955bf9652c7a92176c4458bc6.patch) |
| [x13s-suspend-fixes](https://github.com/herbsmn/linux_ms_dev_kit/tree/x13s-suspend-fixes) | USB resume and unsolicited keyboard wakeups | [2 commits](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...00e1a08c76b7e432a8b3bc0c40cdc2809e71579b) · [patch](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...00e1a08c76b7e432a8b3bc0c40cdc2809e71579b.patch) |
| [x13s-combined](https://github.com/herbsmn/linux_ms_dev_kit/tree/x13s-combined) | Both series together | [9 commits](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...183e5b1a36f7bd3e55fba83c33e7b74822b7be04) · [patch](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...183e5b1a36f7bd3e55fba83c33e7b74822b7be04.patch) |

Use one series. The suspend changes were cherry-picked onto the base for independent review, so their commit IDs differ from those on the combined branch. The X13s board DTS was compared across both branches and matched.

## What worked on the X13s

- FFmpeg completed short VA-API tests for H.264 and VP9 decoding and H.264 and HEVC encoding. **VP9 8-bit decoding intermittently produced gray replacement frames.**
- The USB-only DTB kept the fingerprint reader visible across four consecutive suspend cycles. Keyboard HID wake was disabled through sysfs for the later cycles.
- The combined DTB booted with the expected wake settings, both Iris devices and the fingerprint reader. Repeated suspend with that DTB alone and overnight battery drain still need testing.

## Iris Gen2

### Compatibility and prerequisites

**This driver selects Gen2 for the SC8280XP compatible.** The separate `sm8250_data` entry retains Gen1. The standard X13s DTS still names Lenovo’s stock firmware, and the firmware loader honors the DT filename. Pair the patched driver with the Gen2 DTB below. A stock X13s DTB can select a firmware image that does not match the driver’s HFI generation. Keep a known-good kernel and its matching DTB available in GRUB.

The original four-pipe work by Xilin Wu supported runtime firmware selection. This port adapts it to the single-descriptor API in this kernel. Restoring safe Gen1 selection on SC8280XP remains an integration issue.

You will need an existing X13s EL2 boot setup, the four-pipe firmware at `/lib/firmware/qcom/vpu/vpu20_p4_gen2_s6.mbn`, and a VA-API backend that supports stateful V4L2 memory-to-memory devices. Firmware and userspace are distributed separately. [Radxa’s libva-v4l2](https://github.com/radxa-pkg/libva-v4l2) is a backend reference. The exact userspace revision used for these runs was not recorded.

The base already routes both data streams through the codec parent. The additional overlay selects the firmware and reserves memory. There is no need to replay the older 7.3.3 shared-IOMMU patch.

| Resource | Expected configuration |
|---|---|
| Codec parent | SIDs `0x2a00` and `0x2a07`, each with mask `0x400` |
| EL2 video-firmware child | SID `0x2a02`, mask `0x400` |
| Gen2 firmware memory | Dynamic 7 MiB reservation, 1 MiB alignment, `no-map` |
| Gen2 DTB | `sc8280xp-lenovo-thinkpad-x13s-el2-iris-gen2.dtb` |

### Build on arm64

These example commands use a fresh checkout, a working X13s configuration and LLVM. The test system used Clang and LLD 21.1.8. Install the usual kernel build dependencies, including LLVM, LLD, flex, bison, OpenSSL and ELF development headers. Debian packaging also requires the Debian build tools and fakeroot.

```bash
git clone --depth 1 --branch x13s-combined https://github.com/herbsmn/linux_ms_dev_kit.git x13s-linux
cd x13s-linux
git rev-parse HEAD
# Combined revision used for this guide
# 183e5b1a36f7bd3e55fba83c33e7b74822b7be04
```

For exact reproduction, check the printed revision against the pinned comparison above. Start from a working Ubuntu X13s kernel configuration. The original build used the 7.3.3-jg-5 Iris Gen2 configuration. Use a unique local version to keep the test kernel separate from installed builds.

```bash
cp "/boot/config-$(uname -r)" .config
export ARCH=arm64 LLVM=1 LOCALVERSION=
scripts/config --set-str LOCALVERSION "-x13s-gen2-test" \
    --disable LOCALVERSION_AUTO --enable ARCH_QCOM \
    --module VIDEO_QCOM_IRIS --module EC_LENOVO_THINKPAD_X13S
make olddefconfig
make -s kernelrelease
make -j8 qcom/sc8280xp-lenovo-thinkpad-x13s-el2-iris-gen2.dtb
```

The Ubuntu configuration used in testing referenced two absent Canonical certificate bundles. The local build set `CONFIG_SYSTEM_TRUSTED_KEYS=""` and `CONFIG_SYSTEM_REVOCATION_KEYS=""` and retained module signing. This changes which certificates are embedded. Check your trust and boot requirements before using those settings.

For a full build, run `make -j8 bindeb-pkg` in the same shell. For a DTB-only comparison using an already installed matching kernel, stop after the DTB target. The suspend-only branch uses the stock `qcom/sc8280xp-lenovo-thinkpad-x13s-el2.dtb` target for EL2 and needs no Gen2 firmware.

### Boot without losing the fallback

1. Check free space on `/boot` and keep a working boot entry. For a new kernel, install its matching image package and verify its modules and initramfs. Headers are optional for these tests.
2. Copy the built DTB from `arch/arm64/boot/dts/qcom/` to a distinct filename under `/boot/dtbs/<kernel-release>/qcom/`. The combined test used the suffix `-suspend-fixes.dtb` to distinguish it from the original Gen2 DTB.
3. Duplicate the working EL2 GRUB entry under `/etc/grub.d/`. Give the copy a unique title and point its kernel, initrd and `devicetree` lines at the matching files. Preserve local root and boot arguments. With a separate boot partition selected as GRUB’s root, the DTB path starts at `/dtbs/`.
4. Run `sudo update-grub` and `sudo grub-script-check /boot/grub/grub.cfg`. Inspect the generated entry before selecting it manually. Keep the default unchanged until testing is complete. To roll back, select the previous kernel and DTB pair.

### Check the running system

```bash
uname -r
sudo journalctl -k -b --no-pager | grep 'started at EL2'
codec=/proc/device-tree/soc@0/video-codec@aa00000
tr -d '\0' < "$codec/firmware-name"
echo
for f in "$codec/iommus" "$codec/video-firmware/iommus"; do
    od -An -tx4 --endian=big "$f"
done
grep -H iris /sys/class/video4linux/video*/name
for f in /sys/class/video4linux/video*/name; do
    [ "$(cat "$f")" = qcom-iris-decoder ] || continue
    dev=$(basename "$(dirname "$f")")
    v4l2-ctl -d "/dev/$dev" --list-ctrls | grep display_delay
done
vainfo --display drm --device /dev/dri/renderD128
```

The expected devices are `qcom-iris-decoder` and `qcom-iris-encoder`. Video node numbers can change across boots. If the backend reports `S_CTRL DISPLAY_DELAY` with `Invalid argument`, check for both `display_delay` and `display_delay_enable` on the decoder and confirm that the running kernel loaded the intended module. Check the VA driver reported by `vainfo` and adjust the render node for your system.

### FFmpeg smoke tests

These examples create temporary samples. They require a working stateful VA-API backend, FFmpeg with VA-API support, and libvpx for VP9 sample generation. The render node is the one used on the test laptop.

```bash
(
set -e
out=$(mktemp -d)
echo "$out"
render=/dev/dri/renderD128
for codec in h264 hevc; do
    ffmpeg -hide_banner -vaapi_device "$render" \
        -f lavfi -i testsrc2=size=1280x720:rate=30 \
        -frames:v 300 -vf 'format=nv12,hwupload' \
        -c:v "${codec}_vaapi" -b:v 2M "$out/test.$codec"
    ffprobe -v error -count_frames -select_streams v:0 \
        -show_entries stream=codec_name,profile,width,height,nb_read_frames \
        "$out/test.$codec"
done
for fmt in yuv420p yuv420p10le; do
    ffmpeg -hide_banner -f lavfi -i testsrc2=size=1920x1080:rate=30 \
        -frames:v 300 -pix_fmt "$fmt" -c:v libvpx-vp9 \
        -deadline realtime -cpu-used 6 -b:v 4M "$out/$fmt.webm"
done
for clip in "$out/test.h264" "$out/"*.webm; do
    ffmpeg -hide_banner -benchmark -hwaccel vaapi \
        -hwaccel_device "$render" -hwaccel_output_format vaapi \
        -i "$clip" -an -f null -
done
)
```

### Recorded results on 7.3.8

The test kernel reported `7.3.8-jg-custom-qcom-x1e-irisgen2`. Each clip ran for ten seconds at 30 fps. The figures are FFmpeg’s reported processing speeds on short runs. The commands above are repeatable examples and some encoder settings differ from the timed runs.

| Operation | Input or output | Frames | Observed speed |
|---|---|---:|---:|
| H.264 decode | 1280×720 Constrained Baseline | 300 | 39.5× |
| VP9 decode | 1920×1080 Profile 0, 8-bit | 300 | 17.9–28.3× across five repeats |
| VP9 decode | 1920×1080 Profile 2, 10-bit | 300 | 21.0× |
| H.264 encode | 1280×720 High | 300 | 13.6× |
| HEVC encode | 1280×720 Main | 300 | 15.5× |

The null output tests measure completion and throughput. A 300-frame count alone cannot establish picture integrity. The VP9 8-bit backend substituted a gray picture in the first run and two in one of five repeats. Both encoders warned about unsupported packed headers. Browser acceleration and HEVC decode on this 7.3.8 build remain unverified.

## Suspend and resume

### Two independent changes

**USB-MP.** On resume from s2idle, the internal Synaptics reader (`06cb:00fc`) disconnected after a port 4 timeout. About 10–16 seconds later xHCI logged `HC died; cleaning up`. The kernel had already counted suspend as successful. On the earlier 7.3.3 build a dead host also caused later suspend attempts to fail with `-22`.

The first patch removes `wakeup-source` from `&usb_2`. Its scope is the internal multiport controller. The following table summarizes manual sysfs experiments before booting the patch.

| Wrapper `a4f8800.usb` | Core `a400000.usb` | xHCI | Result after resume |
|---|---|---|---|
| Enabled | Enabled | Enabled | Host died |
| Disabled | Enabled | Enabled | Host died |
| Enabled | Disabled | Enabled | Reader present |
| Disabled | Disabled | Enabled | Reader present |
| Disabled | Disabled | Disabled | Reader present |

The results track the DWC3 core wake setting. In host mode the tested driver takes the full reinitialization path during system sleep when wake is disabled or `needs_full_reinit` is set. The precise failure mechanism remains open. No driver quirk was added. The reader remained listed by USB after successful tests. Fingerprint authentication was not exercised.

**Keyboard.** Two unprompted wakeups after approximately 11 and 17 seconds pointed to GPIO 104, shared by keyboard and mouse functions on the same I²C HID device. The second patch removes `wakeup-source` from `keyboard@68` and leaves the touchpad on GPIO 182 unchanged. With keyboard wake disabled manually, Space did not wake the laptop. Fn appeared to wake it through `pmic_pwrkey`, also used by the power button. Verify this behavior on your firmware.

### Repeat the test

Save work first. Boot the combined DTB without manual wakeup overrides. Confirm the reader is present before suspending. On this X13s the wrapper, core and keyboard wake attributes became unavailable, xHCI wake was disabled, and touchpad wake stayed enabled.

```bash
for dev in /sys/bus/platform/devices/{a4f8800.usb,a400000.usb} \
    /sys/bus/platform/devices/a400000.usb/xhci-hcd.*.auto \
    /sys/bus/i2c/devices/{21-0068,21-002c}; do
    printf '%s  ' "$dev"
    if [ ! -d "$dev" ]; then echo missing
    elif [ -r "$dev/power/wakeup" ]; then cat "$dev/power/wakeup"
    else echo unavailable
    fi
done
lsusb -d 06cb:00fc
date '+%F %T' > "$HOME/suspend-test-start"
sudo systemctl suspend
```

Leave the laptop untouched for at least five minutes. Try Fn, then use the power button if necessary. Wait at least 30 seconds after resume to catch delayed xHCI failure.

```bash
sudo journalctl -k -b --since "$(cat "$HOME/suspend-test-start")" --no-pager |
    grep -Ei 'PM: suspend|xhci|usb [0-9]+-4:|smmu.*fault|pcie.*timeout'
lsusb -d 06cb:00fc
grep -H . /sys/power/suspend_stats/{success,fail}
irq=$(cat /sys/power/pm_wakeup_irq)
if [ -n "$irq" ]; then grep -E "^ *${irq}:" /proc/interrupts; fi
```

Repeat without rebooting if the controller survives. Record the wake action, elapsed time, reader presence and any controller errors. USB bus numbers and IRQ numbers vary across boots. The PCIe L2 timeout at `1c00000.pcie` occurred in successful and failed USB tests and remains unresolved.

## Credits

Jens Glathe maintains the kernel base. Xilin Wu authored the five Iris control and buffer patches and the earlier four-pipe Gen2 work. Kurtis Hanna adapted the SC8280XP platform selection, added the X13s EL2 Gen2 target, and tested the two board-specific wakeup changes. Michael Burch’s [Dell XPS USB-MP change](https://github.com/michaelburch/linux-slim7x-x1e/commit/d850e7eb8084e0933d2fbd664217e0293e89d894) inspired the USB wakeup experiment.

