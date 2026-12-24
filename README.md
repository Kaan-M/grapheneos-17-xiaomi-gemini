# Android 17 (GrapheneOS-based) Port for Xiaomi Mi 5 (`gemini`) — Work in Progress

> [!IMPORTANT]
> **Status: Work in Progress (WIP).** Hardware bring-up is complete and functional on physical Mi 5 hardware, but critical security hardening items (private `release-keys` signing, clean kernel rebuild without the legacy `testkey` manager bypass, and `user` build migration) are still pending for **`r14`**. Do not rely on `r13` for high-security use.

Personal, unofficial community port of Android 17 (`CP2A.260605.016`) built from GrapheneOS 17 sources for the Xiaomi Mi 5 (`gemini` / `msm8996`, Linux `4.4.302-cip112-perf`).

This repository does not claim original authorship of the base device trees, kernel, or OS. It bundles adapted LineageOS device/hardware trees together with minimal patches on top of GrapheneOS 17 so the Mi 5 can boot with SELinux Enforcing and run daily features cleanly. Porting, debugging, and patching were done directly on physical Mi 5 hardware with AI assistance.

> [!WARNING]
> **Security & Compatibility Notice — Read Before Installing**
> - **Not official GrapheneOS:** This is an independent, unofficial port built from GrapheneOS 17 sources and is **not** affiliated with or supported by GrapheneOS or LineageOS. It **cannot** provide official GrapheneOS security guarantees.
> - **Public AOSP `test-keys` & `userdebug` (up to `r13`):** Current prebuilt releases (`r13`) are **`userdebug`** builds signed with AOSP's publicly known **`test-keys`**. Anyone can sign an OTA update or platform-privileged APK with those keys. In addition, the current prebuilt ReSukiSU kernel (`2cc7071d`) accepts AOSP `testkey`-signed `com.resukisu.resukisu` APKs as root manager. Private `release-keys` (which will require a factory reset from `test-keys` builds), a clean kernel rebuild without the `testkey` manager bypass, and `user` builds are planned for `r14`.
> - **End-of-life kernel & legacy firmware:** The Mi 5 runs an end-of-life **Linux 4.4** kernel (`4.4.302-cip112-perf`) and **2018-10-01** proprietary vendor security patch level, regardless of the Android platform patch date shown in Settings. The bootloader must stay unlocked (hardware-backed Verified Boot does not apply).
> - **Partial eBPF network firewalling:** On kernel 4.4, Android 17's 5.10 `BPF_CGROUP_INET_EGRESS` and `BPF_CGROUP_INET_INGRESS` programs drop all traffic with `EPERM`, so attaching those two hooks is skipped and several BPF self-tests/queries are downgraded to warnings. Features that depend on cgroup eBPF — including **VPN lockdown ("Block connections without VPN")**, background data restrictions, and per-app data accounting — may be incomplete or leak traffic.
> - **`fs-verity` is disabled:** Linux 4.4 does not support `fs-verity`; `isFsVeritySupported()` is patched to return `false` so GrapheneOS App Store can install/update system apps. APK signatures are still checked at install time, but runtime `fs-verity` integrity protection is absent.
> - **VINTF checks bypassed:** Build-time VINTF matrix compatibility checks are bypassed (`return True`) to accommodate legacy MSM8996 HALs.
> - **Bootloader warning:** **Never relock the bootloader** (`fastboot flashing lock` / `fastboot oem lock` will brick the device on an unofficial build).
> - **Vendor blobs in prebuilt OTAs:** This source repository does not host proprietary vendor blobs, **however** the prebuilt `gemini-ota.zip` files posted under Releases contain compiled proprietary vendor files required for the device to boot.

## Root / KernelSU (ReSukiSU) & GPLv2 Kernel Source

The included prebuilt kernel (`4.4.302-cip112-perf`) ships with **ReSukiSU** built in:

- Driver version: `35175`
- Full version: `v4.2.0-rc3-2cc7071d@ReSukiSU` (`aarch64`, built-in mode)
- **GPLv2 Kernel Source:** [`Kaan-M/android_kernel_xiaomi_msm8996`](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/resukisu) (`resukisu` branch, commit `e375c3cceff1`, forked from [`Inkypen79/android_kernel_xiaomi_msm8996`](https://github.com/Inkypen79/android_kernel_xiaomi_msm8996); includes `ReSukiSU` submodule at `2cc7071d` and configs `arch/arm64/configs/vendor/xiaomi/mi8996_defconfig` + `gemini.config`)

To manage root permissions and modules, install the matching **ReSukiSU** (now migrated to **BakaSU**) Manager APK (`v4.2.0-rc3` or compatible, `arm64-v8a`) from [Baka-SU/BakaSU Releases](https://github.com/Baka-SU/BakaSU/releases). If you do not need root, you can simply leave the manager app uninstalled — apps do not get root access unless explicitly granted.

## What works

Tested on a 3 GB Mi 5 (`gemini`):

- Boots with SELinux Enforcing and native GrapheneOS 17 Recovery (both manual `adb reboot recovery` and hands-free `adb reboot sideload-auto-reboot` work).
- Wi-Fi (2.4 GHz & 5 GHz, with QCA6174 Link Layer Stats fix), Wi-Fi Hotspot (QCA6174 V1 dual-mode AP), Bluetooth, cellular/RIL (voice calls with Qualcomm `audio.primary.msm8996` HAL, SMS via GrapheneOS `Messaging`, mobile data on both SIM 1 & SIM 2 via `IRadioConfig@1.0` + `apns-conf.xml`), audio, camera, flashlight (includes a fix for Android 17's binary flashlight Quick Settings tile), fingerprint sensor, IR Blaster (`/dev/lirc0`), NFC (native Android 17 AIDL HAL for NXP PN548 `/dev/pn548` with vendor RF/clock config loading), GPS, sensors, vibration, USB ADB/MTP.
- WebView (`TrichromeWebViewDualArch` / `app.vanadium.webview`) included out of the box for Google Sign-In and WebView-based apps.
- Built-in wireless A-only OTA updater (**Settings → System → System update**, `Mi5Updater`), live-verified end-to-end on physical hardware: pulls signed `gemini-ota.zip` releases from GitHub Releases with SHA-256 verification, `allocateSpaceForUpdate` + `uncrypt`, background `OtaDownloadService` (`ForegroundService` with live progress notification), 24h `JobScheduler` update checks, clean Markdown release notes, and automatic Recovery installation.
- Power-off charging mode with a custom modern 8-frame battery animation, Roboto percentage display, and RGB charging LED indicator (charging limit automatically resets on shutdown so power-off charging works normally, and re-engages on boot).
- GrapheneOS App Store, including system app updates (such as Vanadium) — note that `fs-verity` is disabled (`isFsVeritySupported()` returns `false`) on Linux 4.4.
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
- 3 GB RAM & fluidity tuning: `lz4` ZRAM (100% RAM, `swappiness=85`), PSI LMKD (`kill_heaviest_task`, `bg_apps_limit=16`), 8 MB `madvise` cap, 2-thread / 256 MB `dex2oat` limits with single-job `bg-dexopt` pinned to LITTLE cores (`0,1`) so background AOT compilation never freezes the UI, triple-buffered SurfaceFlinger with blur disabled, responsive `interactive` + 120 ms input boost, and balanced thermal thresholds.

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

Note: Once the native GrapheneOS 17 Recovery is installed, hands-free updates from Android also work directly with `adb reboot sideload-auto-reboot` followed by `adb sideload gemini-ota.zip`.

## Building from source

1. Sync the GrapheneOS 17 (`17` branch, tested against `CP2A.260605.016` / manifest `f750108`) source tree. If you sync a newer monthly release, `apply_patches.sh` falls back to `git apply --3way` automatically, though major upstream edits may still require manual conflict resolution.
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
5. Before running `repo sync` on a patched tree later, revert the patches first so `repo sync` stays clean, then re-apply:
   ```bash
   ./apply_patches.sh --revert /path/to/grapheneos-17
   cd /path/to/grapheneos-17 && repo sync
   cd - && ./apply_patches.sh /path/to/grapheneos-17
   ```

## What's changed (Patch breakdown & device-tree delta)

If you are porting another legacy MSM8996 / kernel 4.4 device to GrapheneOS 17 — or just want to see what differs from upstream GrapheneOS 17 and LineageOS — here is the exact breakdown of every patch in [`patches/`](patches/):

| Patch | What it fixes / adds |
| --- | --- |
| [`bootable_recovery.patch`](patches/bootable_recovery.patch) | Fixes AOSP Android 17 A-only Recovery `@/cache/recovery/block.map` installation by mounting `/cache` before canonicalization and resolving `/dev/block/bootdevice/by-name/userdata` symlinks safely. |
| [`build_make.patch`](patches/build_make.patch) | Adds `BOARD_RAMDISK_USE_XZ` and strips unused recovery animation PNGs so native GrapheneOS 17 Recovery fits inside Mi 5's 32 MB recovery partition; bypasses build-time VINTF matrix check (`return True`) for legacy MSM8996 HALs. |
| [`frameworks_av.patch`](patches/frameworks_av.patch) | Maps legacy Xiaomi `com.xiaomi.cameraid.role` (`cameraId`) camera vendor tag for newer clients. |
| [`frameworks_base.patch`](patches/frameworks_base.patch) | Disables `fs-verity` (`isFsVeritySupported()` returns `false`) on kernel 4.4 so GrapheneOS App Store can update system apps (e.g. Vanadium); fixes Android 17's broken binary flashlight QS tile; adds `Mi5HardwareController` (button backlight, Back/Recents swap, FP home/wake, Home click wake, Power-torch, Volume-music); adds hardware charge limit (`battery_charging_enabled`) with clean shutdown reset, shield status icon, temporary override, custom RGB battery/notification LEDs, and SystemUI lockscreen/AOD charge-limit strings (EN/TR) + empty-indication guard to prevent Doze crashes. |
| [`frameworks_native.patch`](patches/frameworks_native.patch) | Restores `additional_gralloc_10_usage_bits` / `legacy_gralloc`, `LegacyVirtualDisplaySurface`, and `GpuWork` compatibility for Adreno 530 / MSM8996. |
| [`hardware_interfaces_wifi.patch`](patches/hardware_interfaces_wifi.patch) | Disables broken QCA6174 `LINK_LAYER_STATS` in `WifiStaIface` AIDL HAL so Android's `ClientModeImpl` uses real kernel `wlan0` TX/RX counters instead of bogus firmware stats that caused false low-score disconnects. |
| [`packages_apps_Settings.patch`](patches/packages_apps_Settings.patch) | Adds native Material 3 **Buttons & LED** (`Mi5HardwareFragment`), enables **Charging optimization** with stop/resume sliders (`SliderPreference`), and fixes the Battery Defender card ("Learn more" opens Charging Optimization instead of crashing; "Charge to 100% once" triggers the override). |
| [`packages_modules_Bluetooth.patch`](patches/packages_modules_Bluetooth.patch) | Disables `LE_ADV_FILTER` because QCA6174 firmware returns corrupted opcode `0x0157` for `0xfd57`. |
| [`packages_modules_Connectivity.patch`](patches/packages_modules_Connectivity.patch) | Adds `ro.bpf.kver_override` support, skips attaching `BPF_CGROUP_INET_EGRESS`/`INGRESS` on kernel 4.4 (prevents `EPERM` traffic drop, with partial firewalling trade-offs noted above), and downgrades unsupported BPF self-tests/queries/map-lock checks from `abort()` to warnings. |
| [`packages_modules_Wifi.patch`](patches/packages_modules_Wifi.patch) | Retries `NL80211_CMD_TRIGGER_SCAN` without `scanFlags` when the legacy 4.4 Wi-Fi driver returns `EOPNOTSUPP`. |
| [`system_bpf.patch`](patches/system_bpf.patch) | Honors `ro.bpf.kver_override` in Rust `bpfloader` so boot continues on kernel 4.4. |
| [`system_core.patch`](patches/system_core.patch) | Restores legacy `cgroups` / `task_profiles` (API 28–30), `vendor_init`, and optional `schedboost` support for kernel 4.4. |
| [`system_memory_libion.patch`](patches/system_memory_libion.patch) | Restores legacy `ion_legacy.c` / `include_legacy/ion/ion.h` behind Soong `libion:legacy_impl`. |
| [`system_memory_lmkd.patch`](patches/system_memory_lmkd.patch) | Adds Linux 4.4 compatibility for `/proc/zoneinfo` (no `per-node stats`), `/proc/vmstat` (per-zone `pgscan_kswapd_*`, `pgscan_direct_*`, `pgrefill_*`), and `/proc/<pid>/status` (missing `RssAnon:`) + `kill()` fallback so Android 17's PSI `lmkd` actually parses watermarks and reclaims cached background apps on kernel 4.4. |
| [`system_netd.patch`](patches/system_netd.patch) | Removes `reboot_on_failure` on `netd1shot` so legacy BPF warnings do not trigger a reboot loop. |
| [`system_sepolicy.patch`](patches/system_sepolicy.patch) | Allows `gpuservice` to access `fs_bpf` files without denials. |
| [`system_zygote.patch`](patches/system_zygote.patch) | Prevents GrapheneOS's Rust zygote from panicking on kernel 4.4 when dropping newer Linux capabilities unknown to the kernel (`unwrap_or(false)`). |
| [`vendor_qcom_opensource_healthd-ext.patch`](patches/vendor_qcom_opensource_healthd-ext.patch) | Adds RGB charging LED control (`<15%` red, `15%–89%` amber, `>=90%`/full green) in `--charger` offline charging mode for AIDL `android.hardware.health-service.qti`. |

Key changes inside `device/xiaomi/{gemini,msm8996-common}` compared to standard LineageOS trees:

- GrapheneOS 17 product/board configuration (`gemini.mk`, `BoardConfig.mk`, XZ recovery ramdisk, `ro.bpf.kver_override`).
- Modern offline charging UI (`charger/animation.txt`, 8-frame `battery_scale.png`, Roboto `percent_font.png`) + `charger_res_images_vendor`, `on charger` LED permissions, `sys.shutdown.requested` charge-enable reset, and `charger_vendor.te`.
- Dedicated SELinux type `sysfs_xiaomi_charge_control` (`sepolicy/vendor/`) + `chown system system` in `init.qcom.rc` so `system_server` can toggle `battery_charging_enabled` under SELinux Enforcing without violating `neverallow` rules on `sysfs_batteryinfo`.
- IR Blaster SELinux support (`lirc_device` for `/dev/lirc0` + `hal_ir_default` rw permission).
- Added `WAKE` flag to `key 102 HOME` in `gpio-keys.kl` for physical Home button wakeup.
- Native Android 17 AIDL NFC HAL (`nfc/android.hardware.nfc-service.pn548`) for `/dev/pn548` (`Nfc.cpp`, `Nfc.h`, SELinux `hal_nfc_default.te`), replacing the broken legacy NFC stack and loading all vendor NXP config blocks cleanly under SELinux Enforcing.
- Built-in wireless A-only OTA updater (`updater/Mi5Updater`, `app.seamlessupdate.client`) wired into `Settings → System → System update` (`directBootAware`, `updater_app` SELinux domain with `recovery_service` + `cache_file`/`cache_recovery_file` permissions for `block.map`), `OtaDownloadService` (`ForegroundService` with wake lock & live progress notification), `WindowInsets` edge-to-edge layout (`FEATURE_NO_TITLE`), `allocateSpaceForUpdate`-before-`uncrypt` install order, 24h `UpdateCheckJobService` notifications, and Markdown release-note rendering.
- QCA6174 V1 dual-mode Wi-Fi HAL configuration in `BoardConfigCommon.mk` (enabling `kV1Sta` STA+P2P vs `kV1Ap` Hotspot AP mode switching).
- Qualcomm `audio.primary.msm8996.so` HAL (`32-bit` + `64-bit`) + `Earpiece` `AUDIO_CHANNEL_OUT_MONO` fix in `audio/audio_policy_configuration.xml` (together with `hardware/qcom-caf/msm8996/audio` build fixes: `project-path-for` removal, `KERNEL_OBJ/usr` → `hardware/qcom-caf/common/kernel-headers/include`, `AUDIO_FEATURE_ENABLED_EXT_AMPLIFIER := false`, `AUDIO_FEATURE_ENABLED_EXTENDED_COMPRESS_FORMAT := false`).
- Multilib `TrichromeWebViewDualArch` (`app.vanadium.webview`), GrapheneOS `Messaging` (`com.android.messaging`), `/product/etc/apns-conf.xml`, and `IRadioConfig@1.0` (`manifest.xml`) so `PhoneSwitcher` uses `RIL_REQUEST_ALLOW_DATA` for cellular data on both SIM 1 and SIM 2.
- Extcon-aware USB 1.3 HAL (`usb/android.hardware.usb@1.3-service.msm8996` + `sysfs_extcon` / `hal_usb_default.te`) that monitors real `/sys/class/extcon/extcon0/state` uevents instead of reporting a permanently connected stub port (fixes the persistent "Charging this device via USB" notification when unplugged).
- 3 GB RAM & performance tuning in `BoardConfigCommon.mk`, `product.prop`, `init.qcom.rc`, `fstab.qcom`, `init.qcom.power.rc`, and `thermal-engine-8996.conf`: triple buffering (`NUM_FRAMEBUFFER_SURFACE_BUFFERS=3`), background blur disabled, `lz4` ZRAM (100% RAM, `swappiness=85`), PSI LMKD (`use_psi=true`, `use_minfree_levels=false`, `kill_heaviest_task=true`, `bg_apps_limit=16`), 8 MB `odex`/`vdex` `madvise` cap, `dex2oat` capped to 2 threads / 256 MB heap + `pm.dexopt.bg-dexopt.concurrency=1` / `install.concurrency=1` / 1-thread background dex2oat pinned to LITTLE cores (`0,1`), responsive `interactive` governor (`go_hispeed_load=75`, `input_boost_ms=120`, `sched_upmigrate=75`), `read_ahead_kb=128`, `cpuset/system-background` pinned to `0-1`, balanced thermal limits (`43/45/48°C` CPU, `45/48/52°C` camera), and removed obsolete/denied vendor props.

## Repository structure

This repository only contains the GrapheneOS 17 patches, setup script, documentation, and prebuilt releases. The device and hardware trees live in their proper upstream forks with full original git history preserved:

- [`patches/`](patches/) — Unified patches for 18 GrapheneOS 17 repositories
- [`apply_patches.sh`](apply_patches.sh) — Clones the device/hardware trees below and applies all patches
- [`Kaan-M/android_device_xiaomi_gemini`](https://github.com/Kaan-M/android_device_xiaomi_gemini/tree/grapheneos-17) (`grapheneos-17`, forked from LineageOS `lineage-22.2`) — Mi 5 device tree and prebuilt `4.4.302-cip112-perf` kernel
- [`Kaan-M/android_device_xiaomi_msm8996-common`](https://github.com/Kaan-M/android_device_xiaomi_msm8996-common/tree/grapheneos-17) (`grapheneos-17`, forked from Inkypen79 `lineage-24.0`) — Common MSM8996 tree, SELinux policies, init scripts, and keylayouts
- [`Kaan-M/android_kernel_xiaomi_msm8996`](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/resukisu) (`resukisu`, commit `e375c3cceff1`, forked from Inkypen79) — Matching GPLv2 Linux `4.4.302-cip112-perf` kernel source (including ReSukiSU `2cc7071d` and `mi8996_defconfig` / `gemini.config`)
- [`LineageOS/android_hardware_xiaomi`](https://github.com/LineageOS/android_hardware_xiaomi/tree/lineage-23.2) (`lineage-23.2`, upstream directly; `EsimSwitcher` & `Euicc` removed by `apply_patches.sh`)

## Credits & attribution

Almost all of the heavy lifting behind this port comes from upstream open-source projects and long-time device maintainers:

- **GrapheneOS** — Base operating system, hardening, Recovery, and App Store.
- **LineageOS & CyanogenMod contributors** — Original `android_device_xiaomi_gemini`, `android_device_xiaomi_msm8996-common`, `android_hardware_xiaomi`, and MSM8996 kernel/bring-up work.
- **Inkypen79** — Upstream `android_device_xiaomi_msm8996-common` (`lineage-24.0`) tree that our common device fork is based on.
- **Xiaomi Mi 5 (`gemini`) / MSM8996 community developers** — Every independent developer and maintainer who has kept this 2016 device alive across a decade of Android versions; this port would not exist without their groundwork.
- **AOSP & CodeLinaro / CAF** — Android 17 platform and Snapdragon 820 (MSM8996) HAL foundations.
- **KernelSU & ReSukiSU / BakaSU** — Built-in kernel-level root implementation included in the prebuilt `4.4.302-cip112-perf` kernel.
- **TheMuppets / Xiaomi** — Proprietary vendor blobs required at build time (not hosted in this source repository, though compiled vendor files are bundled inside the prebuilt `gemini-ota.zip` releases).

## Türkçe özet

Xiaomi Mi 5 (`gemini`) için GrapheneOS 17 kaynakları temel alınarak hazırlanmış kişisel, resmi olmayan Android 17 portu (resmi GrapheneOS değildir ve resmi güvenlik garantilerini sağlamaz). Mevcut `r13` sürümü AOSP `test-keys` imzalı `userdebug` test derlemesidir; EOL Linux 4.4 çekirdeği, 2018 vendor güvenlik yaması, kapalı `fs-verity` ve atlanan cgroup eBPF ağ kancaları nedeniyle üstteki güvenlik uyarılarını okuyarak kullanınız. Kernel GPLv2 kaynak kodu [`Kaan-M/android_kernel_xiaomi_msm8996`](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/resukisu) reposundadır. Bootloader'ı kesinlikle tekrar kilitlemeyin.
