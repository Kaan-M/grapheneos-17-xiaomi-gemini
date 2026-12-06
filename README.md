# Unofficial GrapheneOS 17 for Xiaomi Mi 5 (`gemini`)

Personal, unofficial port of GrapheneOS 17 (Android 17, `CP2A.260605.016`) for the Xiaomi Mi 5 (`gemini` / `msm8996`, Linux `4.4.302-cip112-perf`).

This repository does not claim original authorship of the base device trees or OS. It bundles adapted LineageOS device/hardware trees together with minimal patches on top of GrapheneOS 17 so the Mi 5 can boot with SELinux Enforcing and run daily features cleanly. Porting, debugging, and patching were done directly on physical Mi 5 hardware with AI assistance.

## Important notes & limitations

- This is an unofficial community build and is not affiliated with or supported by GrapheneOS or LineageOS.
- Because the Mi 5 runs a legacy 4.4 kernel and requires an unlocked bootloader, hardware-backed Verified Boot and modern kernel mitigations from officially supported Pixel devices do not apply.
- **Do not relock the bootloader** (`fastboot flashing lock` / `fastboot oem lock` will brick the device on an unofficial build).
- Current releases are `userdebug` builds.
- The prebuilt `4.4.302-cip112-perf` kernel includes **ReSukiSU** (KernelSU fork) built in.
- NFC is disabled/removed from the build because the legacy NFC stack entered a boot/ANR loop on Android 17.

## Root / KernelSU (ReSukiSU)

The included prebuilt kernel ships with **ReSukiSU** built in:

- Driver version: `35175`
- Full version: `v4.2.0-rc3-2cc7071d@ReSukiSU` (`aarch64`, built-in mode)

To manage root permissions and modules, install the matching **ReSukiSU** (now migrated to **BakaSU**) Manager APK (`v4.2.0-rc3` or compatible, `arm64-v8a`) from [Baka-SU/BakaSU Releases](https://github.com/Baka-SU/BakaSU/releases). If you do not need root, you can simply leave the manager app uninstalled — apps do not get root access unless explicitly granted.

## What works

Tested on a 3 GB Mi 5 (`gemini`):

- Boots with SELinux Enforcing and native GrapheneOS 17 Recovery (ADB sideload working).
- Wi-Fi, Bluetooth, cellular/RIL, audio, camera, flashlight (includes a fix for Android 17's binary flashlight Quick Settings tile), fingerprint sensor, GPS, sensors, vibration, USB ADB/MTP.
- GrapheneOS App Store, including system app updates (such as Vanadium) via a graceful `fs-verity` fallback for kernel 4.4.
- Custom Mi 5 hardware settings (`Settings → System → Buttons & LED`):
  - Capacitive button backlight (toggle, key-only mode, timeout, brightness slider)
  - Live Back ↔ Recents swap and option to disable capacitive keys
  - Fingerprint tap-to-home and screen-off fingerprint wakeup
  - Physical Home button click to wake lockscreen (toggleable)
  - Screen-off long-press Power for flashlight (no wake delay when disabled) and long-press Volume for track skip
  - Battery and notification RGB LED color/pulse controls
- Hardware charging limit (`Settings → Battery → Charging optimization`):
  - Uses `/sys/class/power_supply/battery/battery_charging_enabled` with configurable stop (`50%–95%`) and resume (`30%–90%`) sliders
  - Shows the battery shield icon and turns off the charging LED while paused at the limit
  - Battery Defender card's "Learn more" opens Charging Optimization and "Charge to 100% once" temporarily overrides the limit until unplugged
- 3 GB RAM tuning: `lz4` ZRAM (100% RAM, `swappiness=85`) and conservative CPU/UFS defaults.

## Installing prebuilt releases

Prebuilt `recovery.img` and `gemini-ota.zip` files are posted under [Releases](../../releases).

1. Make sure the bootloader is unlocked (never relock it afterwards).
2. Flash GrapheneOS 17 Recovery from fastboot:
   ```bash
   fastboot flash recovery recovery.img
   fastboot reboot recovery
   ```
3. If coming from another ROM, run **Factory reset → Format data/factory reset** in Recovery.
4. Select **Apply update → Apply from ADB**, then run:
   ```bash
   adb sideload gemini-ota.zip
   ```
5. Reboot to system when finished (`adb reboot` or **Reboot system now**).

Note: Avoid `adb reboot sideload-auto-reboot` on the Mi 5 — the LK bootloader can boot-loop on that `/misc` BCB flag. Use `adb reboot recovery` and enter sideload manually from Recovery.

## Building from source

1. Sync the GrapheneOS 17 (`17` branch, `CP2A.260605.016`) source tree.
2. Clone this repository and apply the device trees and patches:
   ```bash
   git clone https://github.com/Kaan-M/grapheneos-17-xiaomi-gemini.git
   cd grapheneos-17-xiaomi-gemini
   ./apply_patches.sh /path/to/grapheneos-17
   ```
3. Place proprietary vendor blobs in `vendor/xiaomi/gemini` and `vendor/xiaomi/msm8996-common` (from LineageOS / TheMuppets `gemini` and `msm8996-common` trees).
4. Build:
   ```bash
   cd /path/to/grapheneos-17
   source build/envsetup.sh
   lunch gemini-cur-userdebug
   m otapackage
   ```

## Repository structure

- `device/xiaomi/gemini/` — Mi 5 device tree and prebuilt `4.4.302-cip112-perf` kernel (derived from LineageOS)
- `device/xiaomi/msm8996-common/` — Common MSM8996 tree, SELinux policies, init scripts, and keylayouts (derived from LineageOS)
- `hardware/xiaomi/` — Xiaomi HIDL/AIDL hardware interfaces (from LineageOS)
- `patches/` — Unified patches for 14 GrapheneOS 17 repositories (kernel 4.4 BPF/ION/cgroups/fs-verity compatibility, Mi 5 hardware/charging controls, and Android 17 binary flashlight fix)
- `apply_patches.sh` — Copies trees and applies all patches cleanly

## Credits & attribution

Almost all of the heavy lifting behind this port comes from upstream open-source projects and long-time device maintainers:

- **GrapheneOS** — Base operating system, hardening, Recovery, and App Store.
- **LineageOS & CyanogenMod contributors** — Original `device/xiaomi/gemini`, `device/xiaomi/msm8996-common`, `hardware/xiaomi`, and MSM8996 kernel/bring-up work. All original copyright headers and licenses in those files remain intact.
- **Xiaomi Mi 5 (`gemini`) / MSM8996 community developers** — Every independent developer and maintainer who has kept this 2016 device alive across a decade of Android versions; this port would not exist without their groundwork.
- **AOSP & CodeLinaro / CAF** — Android 17 platform and Snapdragon 820 (MSM8996) HAL foundations.
- **KernelSU & ReSukiSU / BakaSU** — Built-in kernel-level root implementation included in the prebuilt `4.4.302-cip112-perf` kernel.
- **TheMuppets / Xiaomi** — Proprietary vendor blobs required at build time (not redistributed in this repository).

## Türkçe özet

Xiaomi Mi 5 (`gemini`) için kişisel amaçlı, resmi olmayan GrapheneOS 17 (Android 17) portu. Cihaz ağaçları ve donanım arayüzleri LineageOS kaynaklarından uyarlanmış, GrapheneOS 17 üzerinde SELinux Enforcing, çalışan App Store, Tuşlar/LED ve donanımsal şarj sınırı yamaları gerçek cihaz üzerinde test edilerek eklenmiştir. Hazır `recovery.img` ve `gemini-ota.zip` dosyaları [Releases](../../releases) bölümünde yer alır. Bootloader'ı kesinlikle tekrar kilitlemeyin.
