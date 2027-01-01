# Technical Reference — Patch Breakdown & Device-Tree Delta

Detailed changelog of kernel modifications, platform patches in [`patches/`](../patches/), and device-tree changes relative to upstream GrapheneOS 17 (`CP2A.260605.016`) and LineageOS `msm8996`.

---

## Kernel Highlights (`4.4.302-cip112-perf`)

Built from source with `clang-r563880c` (`arch/arm64/configs/vendor/xiaomi/mi8996_defconfig` + `gemini.config`):

- **Root-free default (`grapheneos-17` branch):** [`Kaan-M/android_kernel_xiaomi_msm8996`](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/grapheneos-17) — zero KernelSU/SUSFS code (`CONFIG_KSU` disabled).
- **Optional root (`resukisu` branch):** [`Kaan-M/android_kernel_xiaomi_msm8996`](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/resukisu) — upstream BakaSU `v1.0.0` (`177b0144`) + SUSFS, `CONFIG_KSU_MULTI_MANAGER_SUPPORT=n` (single official manager cert `d3469712...`, no `testkey` bypass).

### Key kernel changes shared by both branches
- **48-bit Virtual Addressing + GrapheneOS `hardened_malloc` (`r17+`):**
  - Enabled `CONFIG_ARM64_VA_BITS_48=y` (`CONFIG_PGTABLE_LEVELS=4`).
  - Backported Linux 5.18 `MADV_DONTNEED_LOCKED` (`24`) in `mm/madvise.c` & `include/uapi/asm-generic/mman-common.h` (required by `hardened_malloc`'s `memory_purge()`).
  - Fixed signed 32-bit `int npages_to_vmap` overflow in `drivers/staging/android/ion/msm/msm_ion.c` (`msm_ion_heap_pages_zero()`) under 48-bit `vmalloc`.
- **Active `ext4` `fs-verity` with hardware `sha256-ce` (`r18+`):**
  - Implemented Qualcomm ICE-compatible `bio_post_read_ctx` (`STEP_DECRYPT` → `STEP_VERITY` → `fsverity_verify_bio()` / `fsverity_verify_page()`) in `fs/ext4/readpage.c`, disabled `O_DIRECT` bypass on verity inodes in `fs/ext4/inode.c`, wired init/exit in `fs/ext4/super.c`, and enabled `CONFIG_FS_VERITY=y`.
  - Live-verified on physical Mi 5 with both loopback 1-byte tamper returning `EIO` and real ICE-encrypted `/data` (`EXT4_ENCRYPT_FL | EXT4_VERITY_FL`).
- **Restored cgroup eBPF firewalling (`r14+`):**
  - Backported upstream verifier precision-tracking commits `a3ce685dd01a` (`propagate_precision()`) + `52c2b005a3c1` to `kernel/bpf/verifier.c` so Android 17's `BPF_CGROUP_INET_EGRESS`/`INGRESS` programs pass verification and run cleanly (`NetBpfLoad: success`, active `Background`/`Lockdown` chains, live per-UID `netstats`).
- **Wi-Fi TCP data-stall ABI fix (`r14+`):**
  - Removed non-standard CAF `tcpi_count` field from `struct tcp_info` (`include/uapi/linux/tcp.h`, `net/ipv4/tcp.c`) which shifted `tcpi_segs_in` by 4–8 bytes and caused Android NetworkStack to read `0`.
- **Hardening & misc fixes:**
  - `ARM64_SW_TTBR0_PAN=y`, `HARDEN_BRANCH_PREDICTOR=y`, `BPF_UNPRIV_DEFAULT_OFF=y`, `SYN_COOKIES=y`, `MODULES=n`, `SECURITY_SELINUX_DEVELOP=n`.
  - Fixed `/proc/config.gz` in `kernel/Makefile` to embed `$(KCONFIG_CONFIG)` instead of stale `msmcortex-perf_expanded_defconfig`.
  - EROFS `generic_readlink` symlink fix on Linux 4.4 and LLD LTO thread cap.

---

## Platform Patches (`patches/`)

| Patch | What it fixes / adds |
| --- | --- |
| [`bionic.patch`](../patches/bionic.patch) | Keeps GrapheneOS's 39-bit VA (`is_VA_39_bit()`) Scudo fallback on `user` builds as a safety net (on `r17+`'s 48-bit VA kernel `is_VA_39_bit()` returns `false` and `hardened_malloc` runs automatically). |
| [`bootable_recovery.patch`](../patches/bootable_recovery.patch) | Fixes A-only Recovery `@/cache/recovery/block.map` installation (mounts `/cache` before canonicalization and resolves `userdata` symlinks safely); shows the Recovery menu automatically on `user` builds without the unlabeled "No command" screen. |
| [`build_make.patch`](../patches/build_make.patch) | Adds `BOARD_RAMDISK_USE_XZ` (`RamdiskFormat.XZ` + `bsdiff` fallback in `releasetools/common.py` so `sign_target_files_apks` preserves XZ compression and keeps recovery ramdisk ~7.75 MB below Mi 5's `cont_splash_mem` boundary), strips unused recovery animation PNGs, and bypasses build-time VINTF matrix check for legacy MSM8996 HALs. |
| [`frameworks_av.patch`](../patches/frameworks_av.patch) | Maps legacy Xiaomi `com.xiaomi.cameraid.role` (`cameraId`) camera vendor tag for newer clients. |
| [`frameworks_base.patch`](../patches/frameworks_base.patch) | Enables `SELinuxFlags.kernelSupportsSELinuxFlags()` fallback (`0L`) on `user` builds when `/proc/self/attr/grapheneos_flags` is absent on Linux 4.4; wires `VerityUtils.cpp` to fall through to `FS_IOC_GETFLAGS` (`FS_VERITY_FL`) when `statx()` returns `ENOSYS` on Linux 4.4 (restoring full `fs-verity` across `PackageInstallerSession`, `PackageVerityExt`, and `FileIntegrity`); fixes Android 17's binary flashlight QS tile; adds `Mi5HardwareController` (button backlight, Back/Recents swap, FP home/wake, Home click wake, Power-torch, Volume-music); adds hardware charge limit (`battery_charging_enabled`) with clean shutdown reset, shield status icon, temporary override, custom RGB battery/notification LEDs, and SystemUI lockscreen/AOD charge-limit strings (EN/TR) + empty-indication guard. |
| [`frameworks_native.patch`](../patches/frameworks_native.patch) | Restores `additional_gralloc_10_usage_bits` / `legacy_gralloc`, `LegacyVirtualDisplaySurface`, and `GpuWork` compatibility for Adreno 530 / MSM8996. |
| [`hardware_interfaces_wifi.patch`](../patches/hardware_interfaces_wifi.patch) | Disables broken QCA6174 `LINK_LAYER_STATS` in `WifiStaIface` AIDL HAL so Android uses real kernel `wlan0` TX/RX counters. |
| [`hardware_qcom-caf_msm8996_audio.patch`](../patches/hardware_qcom-caf_msm8996_audio.patch) | Optional QCOM CAF patch: builds `audio.primary.msm8996.so` under GrapheneOS 17 without LineageOS `project-path-for` / `KERNEL_OBJ` macros. |
| [`hardware_qcom-caf_msm8996_display.patch`](../patches/hardware_qcom-caf_msm8996_display.patch) | Optional QCOM CAF patch: guards `HWC_DISPLAY_BUILTIN_{2,3,4}` in `hwc_session_services.cpp` for Android 17 headers. |
| [`packages_apps_Settings.patch`](../patches/packages_apps_Settings.patch) | Adds Material 3 **Buttons & LED** (`Mi5HardwareFragment`), enables **Charging optimization** stop/resume sliders, and fixes the Battery Defender card actions. |
| [`packages_modules_Bluetooth.patch`](../patches/packages_modules_Bluetooth.patch) | Disables `LE_ADV_FILTER` because QCA6174 firmware returns corrupted opcode `0x0157` for `0xfd57`. |
| [`packages_modules_Connectivity.patch`](../patches/packages_modules_Connectivity.patch) | Adds `ro.bpf.kver_override` support and downgrades non-critical legacy BPF checks (`queryProgram`, `getsockoptTest`, `mapLockTest`) to warnings while keeping `BPF_CGROUP_INET_EGRESS`/`INGRESS` and the boot loopback self-test active. |
| [`packages_modules_Wifi.patch`](../patches/packages_modules_Wifi.patch) | Retries `NL80211_CMD_TRIGGER_SCAN` without `scanFlags` when the 4.4 Wi-Fi driver returns `EOPNOTSUPP`. |
| [`system_bpf.patch`](../patches/system_bpf.patch) | Honors `ro.bpf.kver_override` in Rust `bpfloader` on kernel 4.4. |
| [`system_core.patch`](../patches/system_core.patch) | Restores legacy `cgroups` / `task_profiles` (API 28–30), `vendor_init`, and optional `schedboost` support for kernel 4.4. |
| [`system_memory_libion.patch`](../patches/system_memory_libion.patch) | Restores legacy `ion_legacy.c` / `include_legacy/ion/ion.h` behind Soong `libion:legacy_impl`. |
| [`system_memory_lmkd.patch`](../patches/system_memory_lmkd.patch) | Adds Linux 4.4 compatibility for `/proc/zoneinfo`, `/proc/vmstat`, and `/proc/<pid>/status` + `kill()` fallback so Android 17's PSI `lmkd` reclaims cached apps properly. |
| [`system_netd.patch`](../patches/system_netd.patch) | Removes `reboot_on_failure` on `netd1shot` so legacy BPF warnings do not trigger a bootloop. |
| [`system_sepolicy.patch`](../patches/system_sepolicy.patch) | Allows `gpuservice` to access `fs_bpf` files without denials. |
| [`system_zygote.patch`](../patches/system_zygote.patch) | Prevents GrapheneOS's Rust zygote from panicking when dropping newer Linux capabilities unknown to kernel 4.4 (`unwrap_or(false)`). |
| [`vendor_qcom_opensource_healthd-ext.patch`](../patches/vendor_qcom_opensource_healthd-ext.patch) | Adds RGB charging LED control (`<15%` red, `15%–89%` amber, `>=90%`/full green) in `--charger` offline charging mode. |

---

## Device-Tree Delta (`device/xiaomi/{gemini,msm8996-common}`)

Key differences compared to standard LineageOS MSM8996 trees:

- **GrapheneOS 17 bring-up:** `gemini.mk`, `BoardConfig.mk`, XZ recovery ramdisk (`BOARD_RAMDISK_USE_XZ`), `ro.bpf.kver_override`, and `/data` `fsverity` flag in `fstab.qcom` (auto-runs `tune2fs -O verity` in place without wiping).
- **Wireless OTA updater (`updater/Mi5Updater`):** `app.seamlessupdate.client` wired into *Settings → System → System update*, fail-closed SHA-256 + downgrade/URL checks, `RecoverySystem.verifyPackage`, automatic post-install `/data/ota_package/gemini-ota.zip` cleanup, `allocateSpaceForUpdate` + `uncrypt`, `OtaDownloadService`, 24h `UpdateCheckJobService`, high-contrast Light/Dark Markdown UI.
- **Native Android 17 AIDL NFC HAL (`nfc/android.hardware.nfc-service.pn548`):** Replaces legacy NFC stack for `/dev/pn548`, loads vendor NXP RF/clock configs, and fixes `PN548_SET_PWR(3)` `cancel_read` close deadlock under SELinux Enforcing.
- **Extcon-aware USB 1.3 HAL (`usb/android.hardware.usb@1.3-service.msm8996`):** Monitors real `/sys/class/extcon/extcon0/state` uevents (fixes stuck "Charging via USB" notification when unplugged).
- **Audio & Telephony:** Qualcomm `audio.primary.msm8996.so` (`32/64-bit`) + `Earpiece` `AUDIO_CHANNEL_OUT_MONO` fix, multilib `TrichromeWebViewDualArch`, GrapheneOS `Messaging`, `/product/etc/apns-conf.xml`, `IRadioConfig@1.0` (`manifest.xml`), and QCA6174 V1 dual-mode Wi-Fi HAL (`kV1Sta` / `kV1Ap`).
- **Offline charging & hardware controls:** 8-frame `battery_scale.png` + Roboto `percent_font.png`, `sys.shutdown.requested` charge-enable reset, dedicated SELinux `sysfs_xiaomi_charge_control` + `lirc_device` types, and `WAKE` flag on `key 102 HOME` in `gpio-keys.kl`.
- **3 GB RAM & fluidity tuning:** `lz4` ZRAM (100% RAM, `swappiness=85`), PSI LMKD (`kill_heaviest_task=true`, `bg_apps_limit=16`), 8 MB `madvise` cap, 2-thread / 256 MB `dex2oat` + single-job `bg-dexopt` pinned to LITTLE cores (`0,1`), triple-buffered SurfaceFlinger with blur disabled, responsive `interactive` + 120 ms input boost, and balanced `43/45/48°C` thermal limits.
