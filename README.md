# ThinkPad X13s · Iris Gen2, suspend and USB-C DisplayPort on Linux 7.3.8

Experimental patches for the Lenovo ThinkPad X13s (Qualcomm SC8280XP), tested on Ubuntu arm64 with EL2 enabled. All seven code branches start at [Jens Glathe’s Linux 7.3.8 base](https://github.com/jglathe/linux_ms_dev_kit/commit/171a81ffe567b7a6374810d783ef351ba12b216a).

**For a monitor that stays dark until you reconnect USB-C, start with [x13s-dp-fixes](https://github.com/herbsmn/linux_ms_dev_kit/tree/x13s-dp-fixes).** It contains the two boot detection fixes.

**For DPU timeouts after unplugging a monitor during suspend**, see the [disconnect test](#displayport-disconnect-during-suspend). The two experimental patches are available separately in `x13s-dpu-fixes` or with the other eleven changes in `x13s-combined-dpu`. The combined build requires the matching [Iris Gen2 firmware and DTB](#compatibility-and-prerequisites).

**[Automatic EL2 boot on the ThinkPad X13s](el2/README.md)** covers EFI Shell, slbounce, qebspil, standalone GRUB and recovery.

## Choose a branch

| Branch | Scope | Pinned review and download |
|---|---|---|
| [x13s-iris-gen2](https://github.com/herbsmn/linux_ms_dev_kit/tree/x13s-iris-gen2) | Iris Gen2 and the EL2 DTB target | [7 commits](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...d05ceecf5c547b3955bf9652c7a92176c4458bc6) · [patch](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...d05ceecf5c547b3955bf9652c7a92176c4458bc6.patch) |
| [x13s-suspend-fixes](https://github.com/herbsmn/linux_ms_dev_kit/tree/x13s-suspend-fixes) | USB resume and unsolicited keyboard wakeups | [2 commits](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...00e1a08c76b7e432a8b3bc0c40cdc2809e71579b) · [patch](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...00e1a08c76b7e432a8b3bc0c40cdc2809e71579b.patch) |
| [x13s-combined](https://github.com/herbsmn/linux_ms_dev_kit/tree/x13s-combined) | Iris Gen2 and suspend | [9 commits](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...183e5b1a36f7bd3e55fba83c33e7b74822b7be04) · [patch](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...183e5b1a36f7bd3e55fba83c33e7b74822b7be04.patch) |
| [x13s-dp-fixes](https://github.com/herbsmn/linux_ms_dev_kit/tree/x13s-dp-fixes) | USB-C mux selection and early DisplayPort hotplug detection | [2 commits](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...60eb7f937d48df7ce8b056d1c23c7f456813a89d) · [patch](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...60eb7f937d48df7ce8b056d1c23c7f456813a89d.patch) |
| [x13s-combined-dp](https://github.com/herbsmn/linux_ms_dev_kit/tree/x13s-combined-dp) | Iris Gen2, suspend and DisplayPort | [11 commits](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...8ecd30d99a0d67991947d392f88d397786768876) · [patch](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...8ecd30d99a0d67991947d392f88d397786768876.patch) |
| [x13s-dpu-fixes](https://github.com/herbsmn/linux_ms_dev_kit/tree/x13s-dpu-fixes) | Experimental DPU changes for unplug during suspend | [2 commits](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...0d6f578dd347befe3811cebcfac630977c7172bc) · [patch](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...0d6f578dd347befe3811cebcfac630977c7172bc.patch) |
| [x13s-combined-dpu](https://github.com/herbsmn/linux_ms_dev_kit/tree/x13s-combined-dpu) | Iris Gen2, suspend, DisplayPort boot detection and DPU changes | [13 commits](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...720714a0254d1f24691a81bc407c571e94917671) · [patch](https://github.com/herbsmn/linux_ms_dev_kit/compare/171a81ffe567b7a6374810d783ef351ba12b216a...720714a0254d1f24691a81bc407c571e94917671.patch) |

Choose one row when starting from the base. The combined branches already include the corresponding standalone changes, sometimes with different commit IDs. If you already use the nine-patch branch, [review just the two additional commits](https://github.com/herbsmn/linux_ms_dev_kit/compare/183e5b1a36f7bd3e55fba83c33e7b74822b7be04...8ecd30d99a0d67991947d392f88d397786768876). From the eleven-patch branch, [review only the two DPU changes](https://github.com/herbsmn/linux_ms_dev_kit/compare/8ecd30d99a0d67991947d392f88d397786768876...720714a0254d1f24691a81bc407c571e94917671). The [x13s-docs branch](https://github.com/herbsmn/linux_ms_dev_kit/tree/x13s-docs) holds this guide.

## What worked on the X13s

- FFmpeg completed short VA-API tests for H.264 and VP9 decoding and H.264 and HEVC encoding. **VP9 8-bit decoding intermittently produced gray replacement frames.**
- The USB-only DTB kept the fingerprint reader visible across four consecutive suspend cycles. Keyboard HID wake was disabled through sysfs for the later cycles.
- The nine-patch DTB booted with the expected wake settings, both Iris devices and the fingerprint reader. Repeated suspend with that DTB alone and overnight battery drain still need testing.
- With both [DisplayPort fixes](#usb-c-displayport-at-boot), the HP monitor displayed the disk unlock prompt without reconnecting the cable.
- In one unplug-during-suspend test with both DPU changes, the kernel recorded zero vblank, frame completion or encoder IRQ timeouts. The HP returned as primary on reconnect.

## USB-C DisplayPort at boot

With an HP LA2405x connected before boot, the X13s would sometimes reach the desktop with `DP-2` disconnected and an empty EDID. Reconnecting USB-C restored the display. **One boot with both fixes showed the LUKS prompt on the HP, the GDM login screen on the laptop and the GNOME desktop with the HP primary.** The cable stayed connected throughout.

### Two ways detection can fail

1. **UCSI can undo DisplayPort routing.** The Qualcomm PMIC GLINK alternate-mode driver configures the USB-C mux. If a partner reports both USB and alternate mode, a later UCSI change can switch the mux back to USB. Joonhoe Kim’s [UCSI patch](https://lists.openwall.net/linux-kernel/2026/11/03/2382) leaves mux selection to the alternate-mode driver in that case. On a boot with only HPD replay, the SBU mux changed from `mode=4, altmode=1` to `mode=1, altmode=0` about 3.6 ms later. Replayed HPD went high briefly, then low.
2. **The first hotplug detection (HPD) notification can arrive too early.** On a boot with only the UCSI fix, a kernel probe recorded `status=1` with a NULL callback at 4.203558 s. The same bridge entered `drm_bridge_hpd_enable()` at 5.578657 s, about 1.375 s later. Reconnecting delivered `status=1` with the callback registered, and the HP returned 128 bytes of EDID.

The experimental bridge patch adapts [Yongxing Mou’s replay proposal](https://lkml.rescloud.iu.edu/hypermail/linux/kernel/2608.0/02389.html). It queues a pending connection on the **first HPD enable**. A newer notification supersedes a pending replay. Later enables skip startup replay to limit the risk of stale state during resume, discussed in [Joonhoe Kim’s follow-up](https://lists.openwall.net/linux-kernel/2026/11/29/1377). Both driver changes can affect other systems using these drivers.

### Recorded boot tests

| UCSI fix | HPD replay | Observation with the monitor attached at boot |
|---|---|---|
| Off | Off | Detection was intermittent across boots. |
| On | Off | Early connection arrived before callback registration. Replugging restored DP-2. |
| Off | On | Replay ran after the mux returned to USB. DP-2 stayed disconnected. |
| On | On | Replay ran and the stream started about 1.4 ms later. DP-2 connected with a 128-byte EDID. |

The first successful test used an experimental kernel image and a supplementary UCSI module. The integrated eleven-patch package (`7.3.8-jg-custom-qcom-x1e-irisgen2-dp`) subsequently booted at EL2 with the HP connected. It displayed the LUKS prompt automatically and restored the HP as primary after login. The table records individual observations. Repeatability across both USB-C ports remains open.

### Test monitor detection

For the display-only branch, keep the working X13s device tree and firmware. Build the kernel image and matching modules, then verify that the initramfs uses the new UCSI module if it loads UCSI early. The HPD bridge was built into the test kernel. Changing only the DTB cannot apply these fixes.

Boot with the monitor already connected. Record where the disk unlock prompt, greeter and desktop appear. Run these checks before touching the cable.

```bash
uname -r
sudo journalctl -k -b -o short-monotonic --no-pager |
    grep -E 'X13S-HPD|UCSI features|sbu-mux-mux.*exit|msm-dp-display.*(HPD high|stream on)' |
    head -30
for port in /sys/class/drm/card*-DP-*; do
    [ -r "$port/status" ] || continue
    printf '%s  %s  EDID bytes: ' "$port" "$(cat "$port/status")"
    wc -c < "$port/edid"
done
```

An early connection followed by `X13S-HPD: replaying early connection` shows the replay path ran. A normal late connection can work without either message. Check connector status, EDID and the visible picture. If detection fails, repeat after reconnecting to the same port. Record whether the failure followed a reboot, cold boot or resume.

### GNOME login with a moving cursor on a black screen

A separate failure appeared after password entry when the external monitor was already detected. DRM rejected a direct plane move between CRTCs with `switching CRTC directly`. GNOME Shell logged `drmModeAtomicCommit: Invalid argument`.

The test system ran Ubuntu 26.04 arm64 with GNOME Shell 50.1 and a local Mutter build (`50.1-0ubuntu2.6+x13s2`). It included [Mutter !5228](https://gitlab.gnome.org/GNOME/mutter/-/merge_requests/5228) to clear stale primary flags and a local change to reuse inherited KMS plane assignments at startup. The primary-flag fix alone left page-flip errors. A later boot with both DPU changes recorded zero atomic commit errors at login. The custom GDM seat configuration was absent, and the monitor-switching autostart was disabled. Both Mutter changes were still installed.

The kernel branches contain neither Mutter change. If DRM already reports a connected monitor with EDID, use these commands to check the user session separately.

```bash
gdctl show | grep -A2 'Primary:'
sudo journalctl -b --no-pager |
    grep -E 'switching CRTC directly|drmModeAtomicCommit|Failed to post KMS' | tail -10
```

## DisplayPort disconnect during suspend

The test system ran the eleven-patch kernel with a USB-C connection to an HP LA2405x. Each experimental test used a replacement `msm.ko` in a one-boot supplementary initramfs. The five changed source files matched the combined thirteen-patch branch. A complete thirteen-patch kernel package and the standalone DPU branch still need separate boot tests.

### What the trace showed

The driver registered the unplug before resume finished. A subsequent modeset tried to enable the missing display and returned `-ENOTCONN` (`-107`). The display pipeline remained active in DRM. About 99 ms later, the DPU submitted a frame to encoder 38 on CRTC 91. The internal display completed its frame normally. The external encoder timed out. Object IDs can change between boots.

1. [Skip the failed output’s kickoff](https://github.com/herbsmn/linux_ms_dev_kit/commit/24833e85a). The driver records an external DP preparation failure with `-ENOTCONN`. It skips submission while the stream remains unpowered, the encoder is alone on the CRTC and no frame is pending. This avoids starting the frame watchdog for that submission.
2. [Guard the first shutdown VSYNC wait](https://github.com/herbsmn/linux_ms_dev_kit/commit/720714a0254d1f24691a81bc407c571e94917671). After patch 1, a probe showed encoder 38 entering shutdown in `DPU_ENC_ENABLING` with zero pending kickoffs. For the affected single-physical-encoder DP path, patch 2 checks that hardware timing is already off before skipping the first wait. It preserves the disable write, follow-up status check and cleanup.

### Observed results

Each row represents one disconnect cycle. The baseline already included the two DisplayPort boot fixes.

| MSM driver | Vblank timeouts | Frame done timeouts | Encoder IRQ timeouts | Skipped kickoffs | Skipped first VSYNC waits |
|---|---:|---:|---:|---:|---:|
| Eleven-patch baseline | 5 | 3 | 2 | 0 | 0 |
| First DPU patch | 0 | 0 | 1 | 3 | 0 |
| Both DPU patches | 0 | 0 | 0 | 3 | 1 |

With the HP left connected, both displays resumed, the HP stayed primary and neither guard fired. When the cable was removed during suspend, the laptop panel resumed and the HP returned as primary after reconnection. The fingerprint reader remained visible over USB.

**Remaining issues.** The enable attempt still returned `-107` and triggered a bad-link notification. External teardown finished about 3.5 seconds after suspend exit, while the internal stream started about 0.35 seconds after exit. The logs also recorded a PCIe L2 timeout, USB error `-71` and a Mutter cursor-update error. Repeat testing with the Samsung 4K monitor, both ports and extended suspend cycles remains open.

### Repeat the comparison

Save work and keep a fallback boot entry. Run a connected control cycle first. For the second cycle, disconnect the cable during s2idle. If necessary, wake with the power button. Use these commands for each cycle and capture results before reconnecting.

```bash
start=$(date --iso-8601=seconds)
systemctl suspend
```

After the desktop returns, allow several seconds for teardown, then run in the same terminal.

```bash
sudo journalctl -k -b --since "$start" -o short-monotonic --no-pager |
    grep -Ei 'PM: suspend|X13S-DPU|stream on|stream off|prepare failed|link failed|vblank timeout|frame done timeout|irq timeout|wait disable failed'
grep -H . /sys/class/drm/card*-*/status
gdctl show | grep -A2 'Primary:'
```

Reconnect the monitor and repeat the last two checks. A cycle without the `-107` failure may leave both guards idle. Check the diagnostic markers before attributing zero timeouts to the patches.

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

The example builds the eleven-patch baseline. To build all thirteen changes, substitute `x13s-combined-dpu` in the clone command, verify revision `720714a0254d1f24691a81bc407c571e94917671` and choose a distinct suffix such as `-x13s-gen2-dpu-test`. The DPU changes require a driver rebuild. A DTB-only update cannot apply them.

These example commands use a fresh checkout, a working X13s configuration and LLVM. The test system used Clang and LLD 21.1.8. Install the usual kernel build dependencies, including LLVM, LLD, flex, bison, OpenSSL and ELF development headers. Debian packaging also requires the Debian build tools and fakeroot.

```bash
git clone --depth 1 --branch x13s-combined-dp https://github.com/herbsmn/linux_ms_dev_kit.git x13s-linux
cd x13s-linux
git rev-parse HEAD
# Expected eleven-patch revision
# 8ecd30d99a0d67991947d392f88d397786768876
```

For exact reproduction, check the printed revision against the pinned comparison above. Start from a working Ubuntu X13s kernel configuration. The original build used the 7.3.3-jg-5 Iris Gen2 configuration. Use a unique local version to keep the test kernel separate from installed builds.

```bash
cp "/boot/config-$(uname -r)" .config
export ARCH=arm64 LLVM=1 LOCALVERSION=
scripts/config --set-str LOCALVERSION "-x13s-gen2-dp-test" \
    --disable LOCALVERSION_AUTO --enable ARCH_QCOM \
    --module VIDEO_QCOM_IRIS --module EC_LENOVO_THINKPAD_X13S
make olddefconfig
make -j8 prepare
make -s kernelrelease
make -j8 qcom/sc8280xp-lenovo-thinkpad-x13s-el2-iris-gen2.dtb
```

The Ubuntu configuration used in testing referenced two absent Canonical certificate bundles. The local build set `CONFIG_SYSTEM_TRUSTED_KEYS=""` and `CONFIG_SYSTEM_REVOCATION_KEYS=""` and retained module signing. This changes which certificates are embedded. Check your trust and boot requirements before using those settings.

For a full build, run `make -j8 bindeb-pkg` in the same shell. For a DTB-only comparison using an already installed matching kernel, stop after the DTB target. The suspend-only branch uses the stock `qcom/sc8280xp-lenovo-thinkpad-x13s-el2.dtb` target for EL2 and needs no Gen2 firmware.

### Boot without losing the fallback

1. Check free space on `/boot` and keep a working boot entry. For a new kernel, install its matching image package and verify its modules and initramfs. Headers are optional for these tests.
2. Copy the built DTB from `arch/arm64/boot/dts/qcom/` to a distinct filename under `/boot/dtbs/<kernel-release>/qcom/`. The original nine-patch test used the suffix `-suspend-fixes.dtb` to distinguish it from the original Gen2 DTB.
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

Joonhoe Kim authored the UCSI fix. Yongxing Mou proposed HPD replay. Kurtis Hanna tested the first-enable adaptation on the X13s and authored the two experimental DPU commits with AI assistance. The GNOME primary-monitor fix is by liuyingjie.

## Related GNOME display fix

The [Mutter plane inheritance patch](https://github.com/herbsmn/mutter-x13s-fixes) addresses a login freeze when both displays are already active. It is packaged separately from the kernel.
