# Android 17 (GrapheneOS-based) Port for Xiaomi Mi 5 (`gemini`) — Work in Progress

> [!IMPORTANT]
> **Status: Work in Progress (WIP).** Hardware bring-up and live verification on physical Mi 5 hardware are complete. Releases ship as **`user`** builds signed with private **`release-keys`**, a clean hardened root-free default kernel (`grapheneos-17` branch, zero KernelSU/SUSFS), an optional clean upstream **BakaSU / ReSukiSU** `boot-resukisu.img` restricted to a single official manager certificate, **48-bit virtual addressing (`CONFIG_ARM64_VA_BITS=48`) with GrapheneOS `hardened_malloc` active system-wide**, **real hardware-accelerated `ext4` `fs-verity` (`CONFIG_FS_VERITY=y`, `sha256-ce`, full `readpage` Merkle verification)** (starting with **`r18`**), fail-closed SHA-256 + downgrade-protected OTA verification with post-install cleanup, auto-menu `user` Recovery, the PN548 NFC HAL `cancel_read` deadlock fix, the root-cause kernel `struct tcp_info` (`tcpi_count`) ABI fix for Wi-Fi TCP data-stall detection, and the upstream Linux eBPF verifier precision-tracking backport (`a3ce685dd01a` + `52c2b005a3c1`) restoring full cgroup eBPF ingress/egress firewalling and per-app data stats. Do not rely on this legacy 4.4 port for high-security use.

Personal, unofficial community port of Android 17 (`CP2A.260605.016`) built from GrapheneOS 17 sources for the Xiaomi Mi 5 (`gemini` / `msm8996`, Linux `4.4.302-cip112-perf`).

This repository does not claim original authorship of the base device trees, kernel, or OS. It bundles adapted LineageOS device/hardware trees together with minimal patches on top of GrapheneOS 17 so the Mi 5 can boot with SELinux Enforcing and run daily features cleanly. Porting, debugging, and patching were done directly on physical Mi 5 hardware with AI assistance.

> [!WARNING]
> **Security & Compatibility Notice — Read Before Installing**
> - **Not official GrapheneOS:** This is an independent, unofficial port built from GrapheneOS 17 sources and is **not** affiliated with or supported by GrapheneOS or LineageOS. It **cannot** provide official GrapheneOS security guarantees.
> - **Signing keys & build type:** Releases up to `r13` were **`userdebug`** builds signed with AOSP's publicly known **`test-keys`** (and shipped a MistOS-era ReSukiSU kernel `2cc7071d` with a `testkey` manager bypass). Starting with **`r14`/`r15`**, builds are **`user`** (`ro.debuggable=0`, `ro.adb.secure=1`) signed with private 4096-bit **`release-keys`** (`CN=Mi5-Unofficial-Android17, O=Kaan-M`) across all platform APKs, APEX containers/payloads, Recovery `otacerts.zip`, and OTA packages. Migrating from `r13` (`test-keys`) to `r15` (`release-keys`) requires flashing `r15`'s `recovery.img` and performing a factory reset once.
> - **End-of-life kernel & legacy firmware:** The Mi 5 runs an end-of-life **Linux 4.4** kernel (`4.4.302-cip112-perf`) and **2018-10-01** proprietary vendor security patch level, regardless of the Android platform patch date shown in Settings. The bootloader must stay unlocked (hardware-backed Verified Boot does not apply).
> - **GrapheneOS `hardened_malloc` & Linux 4.4 fallbacks:** Starting with **`r17`**, the kernel uses **48-bit virtual addressing (`CONFIG_ARM64_VA_BITS=48`, 4-level page tables)** together with a Linux 5.18 `MADV_DONTNEED_LOCKED` backport and a Qualcomm `msm_ion.c` 64-bit `npages_to_vmap` fix, so GrapheneOS's **`hardened_malloc` is active system-wide** across 64-bit platform services, apps, and vendor HALs (with `bionic`'s `is_VA_39_bit()` Scudo fallback kept only as a safety net for 39-bit kernels). Because Linux 4.4 still lacks GrapheneOS's custom `/proc/self/attr/grapheneos_flags` kernel interface, `ZygoteExtraArgs` falls back to `0L` for `SELinuxFlags` on `user` builds.
> - **eBPF network firewalling (restored & live-verified):** Up through `r13`, attaching Android 17's `BPF_CGROUP_INET_EGRESS`/`INGRESS` programs was skipped because the 4.4 kernel's BPF backport was missing upstream commit `a3ce685dd01a` (`propagate_precision()`), causing the verifier to mis-prune `egress/stats$5_10_26q2`'s `PASS` paths and drop all traffic with `EPERM`. Starting with **`r14`/`r15`**, `a3ce685dd01a` + `52c2b005a3c1` are backported to `kernel/bpf/verifier.c` and both cgroup hooks + the boot loopback self-test are re-enabled and live-verified (`NetBpfLoad: success`, active `Background` and `Lockdown` firewall chains, and live per-UID `netstats` RX/TX counters). A few non-critical legacy BPF checks (`queryProgram`, `getsockoptTest`, `mapLockTest`) remain logged as warnings rather than `abort()`.
> - **`fs-verity` restored & live-verified (starting with `r18`):** Enabled `CONFIG_FS_VERITY=y` with full `ext4` `readpage(s)` Merkle-tree verification (`bio_post_read_ctx` compatible with Qualcomm ICE inline encryption, hardware `sha256-ce` acceleration, verified with 1-byte tamper returning `EIO`), added `fsverity` to `/data` in `fstab.qcom` (auto-enabled in place by `fs_mgr` via `tune2fs -O verity` with no wipe required), wired `VerityUtils.cpp`'s `FS_IOC_GETFLAGS` fallback when `statx()` returns `ENOSYS` on Linux 4.4, and reverted all temporary `fs-verity` bypasses in `PackageInstallerSession`, `PackageVerityExt`, and `FileIntegrity`.
> - **VINTF checks bypassed:** Build-time VINTF matrix compatibility checks are bypassed (`return True`) to accommodate legacy MSM8996 HALs.
> - **Bootloader warning:** **Never relock the bootloader** (`fastboot flashing lock` / `fastboot oem lock` will brick the device on an unofficial build).
> - **Vendor blobs in prebuilt OTAs:** This source repository does not host proprietary vendor blobs, **however** the prebuilt `gemini-ota.zip` files posted under Releases contain compiled proprietary vendor files required for the device to boot.

## Kernel & Optional Root (ReSukiSU) — GPLv2 Source

Starting with **`r14`/`r15`**, releases follow a **root-free default + optional root boot image** model, both built from source with `clang-r563880c`:

- **Default (`gemini-ota.zip`):** Clean, **unrooted** and hardened Linux `4.4.302-cip112-perf` kernel (`CONFIG_KSU` disabled, zero KernelSU/SUSFS code; `CONFIG_ARM64_VA_BITS=48` + `MADV_DONTNEED_LOCKED` backport + `msm_ion` 64-bit fix enabling GrapheneOS `hardened_malloc`; `CONFIG_FS_VERITY=y` + real `ext4` `readpage` Merkle verification; `ARM64_SW_TTBR0_PAN=y`, `HARDEN_BRANCH_PREDICTOR=y`, `BPF_UNPRIV_DEFAULT_OFF=y`, `SYN_COOKIES=y`, `MODULES=n`, `SECURITY_SELINUX_DEVELOP=n`, accurate `/proc/config.gz`, `struct tcp_info` CAF `tcpi_count` ABI fix, and upstream BPF verifier precision-tracking fix `a3ce685dd01a` + `52c2b005a3c1`).
  - GPLv2 Source: [`Kaan-M/android_kernel_xiaomi_msm8996`](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/grapheneos-17) (`grapheneos-17` branch, based on Inkypen79 `lineage-24.0` + `VA_BITS=48` / `MADV_DONTNEED_LOCKED` / `msm_ion` 64-bit fix + `ext4` `fs-verity` `readpage` verification + EROFS `generic_readlink` fix + `tcpi_count` UAPI fix + BPF verifier precision fix + accurate `$(KCONFIG_CONFIG)` `/proc/config.gz` + kernel hardening + LLD LTO thread cap; configs `arch/arm64/configs/vendor/xiaomi/mi8996_defconfig` + `gemini.config`).
- **Optional Root (`boot-resukisu.img`):** Separate boot image built with clean upstream **BakaSU / ReSukiSU** (`Baka-SU/BakaSU` submodule at `v1.0.0` / `177b0144` + SUSFS, `CONFIG_KSU_MULTI_MANAGER_SUPPORT=n` — restricted strictly to the official BakaSU manager certificate `d3469712...`, **no** `testkey` manager bypass, plus the same `VA_BITS=48` / `hardened_malloc` fixes, `ext4` `fs-verity`, `tcpi_count` ABI fix, BPF verifier precision fix, accurate `/proc/config.gz`, and kernel hardening flags).
  - GPLv2 Source: [`Kaan-M/android_kernel_xiaomi_msm8996`](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/resukisu) (`resukisu` branch, based on Inkypen79 `resukisu` + BakaSU `v1.0.0` (`177b0144`) + SUSFS `struct filename *` hooks + `VA_BITS=48` / `MADV_DONTNEED_LOCKED` / `msm_ion` 64-bit fix + `ext4` `fs-verity` `readpage` verification + EROFS `generic_readlink` fix + `tcpi_count` UAPI fix + BPF verifier precision fix + accurate `/proc/config.gz` + kernel hardening + LLD LTO thread cap).
  - To enable root, flash `fastboot flash boot boot-resukisu.img` and install the matching official **BakaSU v1.0.0** Manager APK ([`BakaSU_v1.0.0_35341-arm64-v8a-release.apk`](https://github.com/Baka-SU/BakaSU/releases/tag/v1.0.0)). *(Note: to mount modules that modify `/system`, install a KernelSU metamodule such as `meta-overlayfs` first and reboot once before installing regular modules. On Linux 4.4, `meta-overlayfs` v1.3.1 cannot re-bind `/vendor` submounts via `open_tree`/`move_mount` (`ENOSYS`), so modules targeting subdirectories such as `/vendor/lib{,64}/soundfx` should mount those subdirectories directly with classic `mount -t overlay` in `post-fs-data.sh`. After future wireless OTA updates, re-flash the matching release's `boot-resukisu.img` to keep root.)*

## What works

### Verified end-to-end on a physical 3 GB Mi 5 (`gemini`)

- Boots as a **`user`** + private **`release-keys`** build with SELinux Enforcing, file-based encryption, zero boot crashes/AVC denials, and native auto-menu GrapheneOS 17 Recovery (both manual `adb reboot recovery` / Volume Up + Power and hands-free `adb reboot sideload-auto-reboot`).
- Wi-Fi (2.4 GHz & 5 GHz, with QCA6174 Link Layer Stats fix and kernel `struct tcp_info` `tcpi_count` ABI fix — `score: 100`, `status_data_stall=0`), Wi-Fi Hotspot (SoftAP starts cleanly via AIDL `hostapd` v3, `wlan0 AP-ENABLED`, `IpServer` active, clean STA reconnect), Bluetooth (controller + all 13 profiles start cleanly with QCA6174 `LE_ADV_FILTER` workaround), IR Blaster (`consumer_ir` 30–60 kHz, 38 kHz TX verified), cellular/RIL (voice calls with Qualcomm `audio.primary.msm8996` HAL, SMS via GrapheneOS `Messaging`, mobile data via `IRadioConfig@1.0` + `apns-conf.xml`, verified on SIM 2), audio (speaker, earpiece, 3.5 mm headphone jack), camera, flashlight (including Android 17's binary flashlight Quick Settings tile fix), fingerprint sensor, NFC (native Android 17 AIDL HAL for NXP PN548 `/dev/pn548` with vendor RF/clock config loading and `PN548_SET_PWR(3)` `cancel_read` close fix under SELinux Enforcing), 43/43 sensors, vibration, USB ADB/MTP (including extcon USB HAL notification fix).
- Restored cgroup eBPF ingress/egress firewalling (`NetBpfLoad: success`, loopback TCP self-test passed, active `Background` and `Lockdown` firewall chains, and live per-UID RX/TX `netstats`).
- WebView (`TrichromeWebViewDualArch` / `app.vanadium.webview`) included out of the box (verified with Google Sign-In and WebView-based apps).
- Built-in wireless A-only OTA updater (**Settings → System → System update**, `Mi5Updater`), verified end-to-end on physical hardware (`r14 → r15` on `user` + `release-keys`): pulls signed `gemini-ota.zip` releases from GitHub Releases with fail-closed SHA-256 verification, downgrade/URL protection, `RecoverySystem.verifyPackage` checks, automatic post-install `/data/ota_package/gemini-ota.zip` cleanup, `allocateSpaceForUpdate` + `uncrypt`, background `OtaDownloadService`, 24h `JobScheduler` checks, high-contrast Light/Dark UI with clean Markdown release notes, and automatic Recovery installation.
- Power-off charging mode with a custom 8-frame battery animation, Roboto percentage display, and RGB charging LED indicator (charging limit automatically resets on shutdown so power-off charging works normally, and re-engages on boot).
- GrapheneOS App Store, including system app updates (such as Vanadium) protected by active `ext4` `fs-verity` (`CONFIG_FS_VERITY=y`, `sha256-ce`).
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

### Partially verified (not yet field-tested in all real-world scenarios)

The following features initialize and pass HAL/framework tests on hardware, but have **not** yet been tested in full real-world scenarios:

- **Wi-Fi Hotspot (client data tethering):** SoftAP (`hostapd` v3 + `IpServer`) starts and stops cleanly on `wlan0`, but connecting an external client device over mobile-data tethering has not been tested yet.
- **Bluetooth (device pairing / audio):** Controller and all 13 Bluetooth profiles start/stop cleanly, but pairing an external headset/speaker and streaming audio have not been tested yet.
- **NFC (HCE / contactless payment apps):** PN548 AIDL HAL init, toggle, and physical tag/card detection work, but real-world HCE / contactless payment app flows have not been tested yet.
- **IR Blaster (real receiver):** `consumer_ir` HAL transmits 38 kHz pulses without error on `/dev/lirc0`, but controlling a physical TV/AC receiver has not been tested yet.
- **GPS / GNSS:** Location toggle and GNSS HAL start normally, but outdoor satellite fix has not been tested (the test Mi 5 unit also has a known weak/intermittent GPS antenna).
- **Dual-SIM (simultaneous SIM 1 + SIM 2):** Single-SIM voice/SMS/data are verified (on SIM 2); simultaneous two-SIM operation has not been tested yet.
- **Optional `boot-resukisu.img`:** Live-verified on physical Mi 5 hardware with official **BakaSU v1.0.0** (`v1.0.0-177b0144@BakaSU`, `35354/7`, single-manager `CONFIG_KSU_MULTI_MANAGER_SUPPORT=n`) and `meta-overlayfs` metamodule support.

## Installing prebuilt releases

Prebuilt `recovery.img` and `gemini-ota.zip` files are posted under [Releases](../../releases).

1. Make sure the bootloader is unlocked (never relock it afterwards).
2. Flash GrapheneOS 17 Recovery from fastboot:
   ```bash
   fastboot flash recovery recovery.img
   fastboot reboot recovery
   ```
3. If coming from another ROM **or upgrading from `r13` or earlier (`test-keys` → `release-keys`)**, run **Factory reset → Format data/factory reset** in Recovery (**required; this erases all user data**). *(Note: `r13`'s built-in updater will reject `r15` by design due to the signing key change; wireless OTAs work seamlessly from `r14`/`r15` onward.)*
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
3. Place the required LineageOS QCOM CAF/opensource trees not included in GrapheneOS's default manifest (`hardware/qcom-caf/{common,msm8996/{audio,display,media},thermal-legacy-um,wlan}` and `vendor/qcom/opensource/*`, including `healthd-ext`), then re-run `./apply_patches.sh` so the optional QCOM CAF patches (`audio`, `display`, `healthd-ext`) are applied.
4. Place proprietary vendor blobs in `vendor/xiaomi/gemini` and `vendor/xiaomi/msm8996-common` (from LineageOS / TheMuppets `gemini` and `msm8996-common` trees).
5. Build and sign with your own private `release-keys`:
   ```bash
   cd /path/to/grapheneos-17
   source build/envsetup.sh
   lunch gemini-cur-user
   m target-files-package
   # Then sign APKs/APEXes/otacerts with sign_target_files_apks -o -d <KEY_DIR>
   # and build the signed OTA with ota_from_target_files -k <KEY_DIR>/releasekey
   ```
6. Before running `repo sync` on a patched tree later, revert the patches first so `repo sync` stays clean, then re-apply:
   ```bash
   ./apply_patches.sh --revert /path/to/grapheneos-17
   cd /path/to/grapheneos-17 && repo sync
   cd - && ./apply_patches.sh /path/to/grapheneos-17
   ```

## What's changed (Patch breakdown & device-tree delta)

If you are porting another legacy MSM8996 / kernel 4.4 device to GrapheneOS 17 — or just want to see what differs from upstream GrapheneOS 17 and LineageOS — here is the exact breakdown of every patch in [`patches/`](patches/):

| Patch | What it fixes / adds |
| --- | --- |
| [`bionic.patch`](patches/bionic.patch) | Enables GrapheneOS's 39-bit VA (`is_VA_39_bit()`) Scudo allocator fallback on `user` builds as a safety net when booted on a 39-bit kernel (on `r17`'s 48-bit VA kernel `is_VA_39_bit()` returns `false` and `hardened_malloc` runs automatically). |
| [`bootable_recovery.patch`](patches/bootable_recovery.patch) | Fixes AOSP Android 17 A-only Recovery `@/cache/recovery/block.map` installation by mounting `/cache` before canonicalization and resolving `/dev/block/bootdevice/by-name/userdata` symlinks safely; shows the Recovery menu automatically on `user` builds without the unlabeled "No command" screen. |
| [`build_make.patch`](patches/build_make.patch) | Adds `BOARD_RAMDISK_USE_XZ` (`RamdiskFormat.XZ` + `bsdiff` fallback in `releasetools/common.py` so `sign_target_files_apks` preserves XZ compression and keeps recovery ramdisk ~7.75 MB well below Mi 5's `cont_splash_mem` boundary), strips unused recovery animation PNGs, and bypasses build-time VINTF matrix check (`return True`) for legacy MSM8996 HALs. |
| [`frameworks_av.patch`](patches/frameworks_av.patch) | Maps legacy Xiaomi `com.xiaomi.cameraid.role` (`cameraId`) camera vendor tag for newer clients. |
| [`frameworks_base.patch`](patches/frameworks_base.patch) | Enables `SELinuxFlags.kernelSupportsSELinuxFlags()` fallback (`0L`) on `user` builds when `/proc/self/attr/grapheneos_flags` is absent on Linux 4.4; disables `fs-verity` (`isFsVeritySupported()` returns `false`) on kernel 4.4 so GrapheneOS App Store can update system apps (e.g. Vanadium); fixes Android 17's broken binary flashlight QS tile; adds `Mi5HardwareController` (button backlight, Back/Recents swap, FP home/wake, Home click wake, Power-torch, Volume-music); adds hardware charge limit (`battery_charging_enabled`) with clean shutdown reset, shield status icon, temporary override, custom RGB battery/notification LEDs, and SystemUI lockscreen/AOD charge-limit strings (EN/TR) + empty-indication guard to prevent Doze crashes. |
| [`frameworks_native.patch`](patches/frameworks_native.patch) | Restores `additional_gralloc_10_usage_bits` / `legacy_gralloc`, `LegacyVirtualDisplaySurface`, and `GpuWork` compatibility for Adreno 530 / MSM8996. |
| [`hardware_interfaces_wifi.patch`](patches/hardware_interfaces_wifi.patch) | Disables broken QCA6174 `LINK_LAYER_STATS` in `WifiStaIface` AIDL HAL so Android's `ClientModeImpl` uses real kernel `wlan0` TX/RX counters instead of bogus firmware stats that caused false low-score disconnects. |
| [`hardware_qcom-caf_msm8996_audio.patch`](patches/hardware_qcom-caf_msm8996_audio.patch) | Optional QCOM CAF patch: builds `audio.primary.msm8996.so` under GrapheneOS 17 without LineageOS `project-path-for` / `KERNEL_OBJ` macros (`hardware/qcom-caf/common/kernel-headers/include`). |
| [`hardware_qcom-caf_msm8996_display.patch`](patches/hardware_qcom-caf_msm8996_display.patch) | Optional QCOM CAF patch: guards `HWC_DISPLAY_BUILTIN_{2,3,4}` in `hwc_session_services.cpp` for Android 17 headers. |
| [`packages_apps_Settings.patch`](patches/packages_apps_Settings.patch) | Adds native Material 3 **Buttons & LED** (`Mi5HardwareFragment`), enables **Charging optimization** with stop/resume sliders (`SliderPreference`), and fixes the Battery Defender card ("Learn more" opens Charging Optimization instead of crashing; "Charge to 100% once" triggers the override). |
| [`packages_modules_Bluetooth.patch`](patches/packages_modules_Bluetooth.patch) | Disables `LE_ADV_FILTER` because QCA6174 firmware returns corrupted opcode `0x0157` for `0xfd57`. |
| [`packages_modules_Connectivity.patch`](patches/packages_modules_Connectivity.patch) | Adds `ro.bpf.kver_override` support and downgrades non-critical legacy BPF self-tests/queries/map-lock checks from `abort()` to warnings (with `BPF_CGROUP_INET_EGRESS`/`INGRESS` and the boot loopback self-test enabled alongside the kernel BPF verifier precision fix). |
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

- [`patches/`](patches/) — Unified patches for GrapheneOS 17 and optional QCOM CAF repositories
- [`apply_patches.sh`](apply_patches.sh) — Clones the device/hardware trees below and applies all patches
- [`Kaan-M/android_device_xiaomi_gemini`](https://github.com/Kaan-M/android_device_xiaomi_gemini/tree/grapheneos-17) (`grapheneos-17`, forked from LineageOS `lineage-22.2`) — Mi 5 device tree and clean root-free prebuilt `4.4.302-cip112-perf` kernel
- [`Kaan-M/android_device_xiaomi_msm8996-common`](https://github.com/Kaan-M/android_device_xiaomi_msm8996-common/tree/grapheneos-17) (`grapheneos-17`, forked from Inkypen79 `lineage-24.0`) — Common MSM8996 tree, SELinux policies, init scripts, `Mi5Updater`, and keylayouts
- [`Kaan-M/android_kernel_xiaomi_msm8996`](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/grapheneos-17) (`grapheneos-17` root-free & `resukisu` clean optional ReSukiSU, forked from Inkypen79) — Matching GPLv2 Linux `4.4.302-cip112-perf` kernel source (`mi8996_defconfig` + `gemini.config`)
- [`LineageOS/android_hardware_xiaomi`](https://github.com/LineageOS/android_hardware_xiaomi/tree/lineage-23.2) (`lineage-23.2`, upstream directly; `EsimSwitcher` & `Euicc` removed by `apply_patches.sh`)

## Credits & attribution

Almost all of the heavy lifting behind this port comes from upstream open-source projects and long-time device maintainers:

- **GrapheneOS** — Base operating system, hardening, Recovery, and App Store.
- **LineageOS & CyanogenMod contributors** — Original `android_device_xiaomi_gemini`, `android_device_xiaomi_msm8996-common`, `android_hardware_xiaomi`, and MSM8996 kernel/bring-up work.
- **Inkypen79** — Upstream `android_device_xiaomi_msm8996-common` (`lineage-24.0`) tree that our common device fork is based on.
- **Xiaomi Mi 5 (`gemini`) / MSM8996 community developers** — Every independent developer and maintainer who has kept this 2016 device alive across a decade of Android versions; this port would not exist without their groundwork.
- **AOSP & CodeLinaro / CAF** — Android 17 platform and Snapdragon 820 (MSM8996) HAL foundations.
- **KernelSU & ReSukiSU / BakaSU** — Optional kernel-level root implementation provided in the separate `boot-resukisu.img` image (not included in the default root-free `gemini-ota.zip` kernel).
- **TheMuppets / Xiaomi** — Proprietary vendor blobs required at build time (not hosted in this source repository, though compiled vendor files are bundled inside the prebuilt `gemini-ota.zip` releases).

## Türkçe özet

Xiaomi Mi 5 (`gemini`) için GrapheneOS 17 kaynakları temel alınarak hazırlanmış kişisel, resmi olmayan Android 17 portu (resmi GrapheneOS değildir ve resmi güvenlik garantilerini sağlamaz). Sürümler özel `release-keys` imzalı `user` derleme, varsayılan root'suz temiz çekirdek, tek resmi yöneticili isteğe bağlı BakaSU/ReSukiSU `boot-resukisu.img` modeli, **48-bit VA + aktif `hardened_malloc` bellek koruması** (`MADV_DONTNEED_LOCKED` backportu ve `msm_ion` 64-bit düzeltmesiyle), **`r18` ile gelen aktif donanım hızlandırmalı `ext4` `fs-verity` koruması** (`sha256-ce` + gerçek `readpage` Merkle doğrulaması), düzeltilmiş PN548 NFC HAL, `tcpi_count` Wi-Fi düzeltmesi ve çalışan cgroup eBPF ağ güvenlik duvarı ile gelir; EOL Linux 4.4 çekirdeği ve 2018 vendor güvenlik yaması nedeniyle üstteki güvenlik uyarılarını okuyarak kullanınız. Kernel GPLv2 kaynak kodu [`Kaan-M/android_kernel_xiaomi_msm8996`](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/grapheneos-17) reposundadır. Bootloader'ı kesinlikle tekrar kilitlemeyin.
