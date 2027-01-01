# Android 17 (GrapheneOS-based) for Xiaomi Mi 5 (`gemini`)

[![Latest Release](https://img.shields.io/github/v/release/Kaan-M/grapheneos-17-xiaomi-gemini?label=latest%20release&color=2ea44f)](https://github.com/Kaan-M/grapheneos-17-xiaomi-gemini/releases/latest)
[![Android](https://img.shields.io/badge/Android-17%20(CP2A.260605.016)-3ddc84)](#at-a-glance)
[![Kernel](https://img.shields.io/badge/Linux-4.4.302--cip112-blue)](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/grapheneos-17)
[![Build](https://img.shields.io/badge/build-user%20%2F%20release--keys-informational)](#security-notes)

Unofficial community port of **Android 17** built from **GrapheneOS 17** sources for the **Xiaomi Mi 5 (`gemini` / `msm8996`)**, verified on physical hardware.

**Quick jump:** [Download](https://github.com/Kaan-M/grapheneos-17-xiaomi-gemini/releases/latest) · [Install](#install) · [What Works](#what-works) · [Security Notes](#security-notes) · [Optional Root](#optional-root) · [Build from Source](#build-from-source) · [Technical Details](docs/TECHNICAL.md) · [Türkçe](#türkçe-özet)

---

## At a Glance

| | |
| --- | --- |
| **Base OS** | GrapheneOS 17 (`CP2A.260605.016`), `user` build signed with private `release-keys` |
| **Kernel (GPLv2)** | Linux `4.4.302-cip112-perf` — root-free by default ([source](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/grapheneos-17)) |
| **Security Features** | SELinux Enforcing, 48-bit VA + system-wide `hardened_malloc`, hardware-accelerated `ext4` `fs-verity`, cgroup eBPF firewall |
| **Updates** | Built-in wireless OTA updater (**Settings → System → System update**) with SHA-256 & signature checks |
| **Optional Root** | Separate `boot-resukisu.img` with single-manager **BakaSU v1.0.0** ([source](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/resukisu)) |
| **Mi 5 Extras** | Hardware charge limit, capacitive key & RGB LED controls, offline charging UI, 3 GB RAM tuning |

---

## Security Notes

> [!WARNING]
> **Read before installing — this is an unofficial legacy-device port, not official GrapheneOS.**
> - **Not affiliated with GrapheneOS or LineageOS:** Cannot provide official GrapheneOS security guarantees.
> - **Never relock the bootloader:** Running `fastboot flashing lock` or `fastboot oem lock` will brick the device. Hardware-backed Verified Boot does not apply.
> - **Legacy kernel & firmware:** Runs end-of-life **Linux 4.4** and **2018-10-01** proprietary vendor security patch level, regardless of the Android patch date in Settings.
> - **Known Linux 4.4 / legacy limitations:** `SELinuxFlags` falls back to `0L` (4.4 lacks `/proc/self/attr/grapheneos_flags`), build-time VINTF matrix checks are bypassed for legacy MSM8996 HALs, and prebuilt `gemini-ota.zip` releases bundle compiled proprietary vendor blobs needed to boot.
> - **Upgrading from `r13` or older:** Releases `≤ r13` were `userdebug` + `test-keys`. Releases `r14+` are `user` + private `release-keys` (`CN=Mi5-Unofficial-Android17, O=Kaan-M`), so migrating from `≤ r13` requires flashing the new `recovery.img` and doing a factory reset once.

---

## Install

Download `recovery.img` and `gemini-ota.zip` from **[Releases](https://github.com/Kaan-M/grapheneos-17-xiaomi-gemini/releases/latest)**.

### Updating from `r14` or newer
Open **Settings → System → System update** on the device. No data wipe is needed.  
*(If you use optional root, re-flash the matching release's `boot-resukisu.img` after the OTA completes.)*

### Clean install (from another ROM or `≤ r13`)
> [!CAUTION]
> **Factory reset is required** and erases all user data. Make sure the bootloader is unlocked (and never relock it).

1. Boot to fastboot and flash GrapheneOS 17 Recovery:
   ```bash
   fastboot flash recovery recovery.img
   fastboot reboot recovery
   ```
2. In Recovery, select **Factory reset → Format data/factory reset**.
3. Select **Apply update → Apply from ADB**, then sideload the ROM:
   ```bash
   adb sideload gemini-ota.zip
   ```
4. Select **Reboot system now** (or run `adb reboot`).

<details>
<summary>Tip: Hands-free ADB sideload for future manual updates</summary>

Once GrapheneOS 17 Recovery is installed, you can update from Android without touching device buttons:
```bash
adb reboot sideload-auto-reboot
adb sideload gemini-ota.zip
```
</details>

---

## What Works

### Verified on physical 3 GB Mi 5 (`gemini`)
- **Core & Connectivity:** Wi-Fi (2.4/5 GHz), Cellular voice / SMS / mobile data (SIM 2 verified), Audio (speaker, earpiece, 3.5 mm jack), Camera & Flashlight, Fingerprint, NFC (AIDL PN548 HAL), 43/43 sensors, Vibration, USB ADB/MTP
- **Security & System:** `user` + `release-keys`, SELinux Enforcing, file-based encryption (ICE), 48-bit VA + system-wide `hardened_malloc`, active `ext4` `fs-verity` (`sha256-ce`), cgroup eBPF firewall & per-app data stats, Vanadium WebView, GrapheneOS App Store, native Recovery & wireless OTA updater
- **Mi 5 Extras:**
  - **Buttons & LED** (*Settings → System → Buttons & LED*): backlight, Back/Recents swap, fingerprint tap-to-home/wake, Home click wake, screen-off Power torch & Volume track skip, RGB battery/notification LEDs
  - **Charging optimization** (*Settings → Battery*): hardware stop/resume charge limit (`50%–95%`) with one-time 100% override and custom offline charging UI
  - **3 GB RAM tuning:** `lz4` ZRAM, PSI LMKD, LITTLE-core background `dex2oat`, balanced thermals

### Partially verified (HAL works, needs full real-world testing)
- **Wi-Fi Hotspot** (AP starts cleanly; external client tethering not yet field-tested)
- **Bluetooth** (controller + 13 profiles start cleanly; headset/speaker audio streaming not yet field-tested)
- **NFC payments / HCE** (card/tag detection works; payment apps not yet tested)
- **IR Blaster** (38 kHz TX works; physical TV/AC not yet tested)
- **GPS / GNSS** (HAL starts cleanly; outdoor fix not yet tested)
- **Simultaneous Dual-SIM** (single SIM verified on SIM 2)

---

## Optional Root

The default `gemini-ota.zip` is **completely root-free**. If you want kernel-level root, download `boot-resukisu.img` from the same release:

1. Flash in fastboot:
   ```bash
   fastboot flash boot boot-resukisu.img
   fastboot reboot
   ```
2. Install the matching official **BakaSU v1.0.0** Manager APK: [`BakaSU_v1.0.0_35341-arm64-v8a-release.apk`](https://github.com/Baka-SU/BakaSU/releases/tag/v1.0.0). *(Restricted to this single official manager certificate — no `testkey` or multi-manager bypass.)*

<details>
<summary>Notes for KernelSU modules on Linux 4.4</summary>

- To mount modules modifying `/system`, install a metamodule such as `meta-overlayfs` first and reboot once before installing regular modules.
- On Linux 4.4, `meta-overlayfs` v1.3.1 cannot re-bind `/vendor` submounts (`open_tree`/`move_mount` return `ENOSYS`). Modules targeting subdirectories such as `/vendor/lib{,64}/soundfx` should mount them directly via classic `mount -t overlay` in `post-fs-data.sh`.
- After a wireless OTA update, re-flash the new release's `boot-resukisu.img` to keep root.
</details>

---

## Build from Source

Full patch breakdown, kernel changes, and device-tree delta live in **[`docs/TECHNICAL.md`](docs/TECHNICAL.md)**.

### Repositories
- **Hub & patches:** [`grapheneos-17-xiaomi-gemini`](https://github.com/Kaan-M/grapheneos-17-xiaomi-gemini) (`patches/`, `apply_patches.sh`)
- **Device tree (`gemini`):** [`Kaan-M/android_device_xiaomi_gemini`](https://github.com/Kaan-M/android_device_xiaomi_gemini/tree/grapheneos-17) (`grapheneos-17`)
- **Common tree (`msm8996-common`):** [`Kaan-M/android_device_xiaomi_msm8996-common`](https://github.com/Kaan-M/android_device_xiaomi_msm8996-common/tree/grapheneos-17) (`grapheneos-17`)
- **Kernel source (GPLv2):** [`Kaan-M/android_kernel_xiaomi_msm8996`](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/grapheneos-17) (`grapheneos-17` root-free & `resukisu` optional root)
- **Xiaomi hardware:** [`LineageOS/android_hardware_xiaomi`](https://github.com/LineageOS/android_hardware_xiaomi/tree/lineage-23.2) (`lineage-23.2`)

<details>
<summary>Step-by-step build instructions</summary>

1. Sync GrapheneOS 17 (`17` branch, tested on `CP2A.260605.016` / manifest `f750108`).
2. Clone this repo and apply trees & patches:
   ```bash
   git clone https://github.com/Kaan-M/grapheneos-17-xiaomi-gemini.git
   cd grapheneos-17-xiaomi-gemini
   ./apply_patches.sh /path/to/grapheneos-17
   ```
3. Add required LineageOS QCOM CAF trees (`hardware/qcom-caf/{common,msm8996/{audio,display,media},thermal-legacy-um,wlan}` and `vendor/qcom/opensource/*`, including `healthd-ext`), then re-run `./apply_patches.sh` for the optional CAF patches.
4. Place proprietary vendor blobs in `vendor/xiaomi/{gemini,msm8996-common}` (LineageOS / TheMuppets).
5. Build and sign with your own `release-keys`:
   ```bash
   cd /path/to/grapheneos-17
   source build/envsetup.sh
   lunch gemini-cur-user
   m target-files-package
   # Sign with sign_target_files_apks -o -d <KEY_DIR>
   # Build OTA with ota_from_target_files -k <KEY_DIR>/releasekey
   ```
6. Before a future `repo sync`, revert and re-apply cleanly:
   ```bash
   ./apply_patches.sh --revert /path/to/grapheneos-17
   cd /path/to/grapheneos-17 && repo sync
   cd - && ./apply_patches.sh /path/to/grapheneos-17
   ```
</details>

---

## Credits

Built on the shoulders of **GrapheneOS**, **LineageOS / CyanogenMod**, **Inkypen79** (`msm8996-common` & kernel base), **AOSP / CAF**, **BakaSU / ReSukiSU / KernelSU**, **TheMuppets**, and the Xiaomi Mi 5 (`gemini`) community maintainers. Porting and debugging were performed on physical hardware with AI assistance.

---

## Türkçe Özet

Xiaomi Mi 5 (`gemini`) için **GrapheneOS 17** kaynakları temel alınarak hazırlanmış kişisel, resmi olmayan **Android 17** portudur (resmi GrapheneOS değildir).

- **Sürüm modeli:** Özel `release-keys` imzalı `user` derleme, varsayılan **root'suz** temiz çekirdek ve isteğe bağlı ayrı `boot-resukisu.img` (BakaSU v1.0.0).
- **Öne çıkanlar:** 48-bit VA + aktif `hardened_malloc`, donanım hızlandırmalı `ext4` `fs-verity` (`sha256-ce`), çalışan cgroup eBPF ağ güvenlik duvarı, kablosuz OTA güncelleyici, donanımsal şarj limiti ve tuş/LED ayarları.
- **Güvenlik uyarısı:** Cihaz ömrü dolmuş Linux 4.4 çekirdeği ve 2018 vendor yamasıyla çalışır; yüksek güvenlik gerektiren işler için kullanmayın. **Bootloader'ı kesinlikle tekrar kilitlemeyin.**
- **Kurulum:** `r14` ve üzeri sürümlerden **Ayarlar → Sistem → Sistem güncellemesi** üzerinden veri silmeden geçilebilir; başka ROM'dan veya `r13` ve öncesinden geçişte yeni `recovery.img` + fabrika sıfırlaması gerekir.
- **Kaynak kodlar:** Tüm yamalar ve çekirdek (GPLv2) detayları için [`docs/TECHNICAL.md`](docs/TECHNICAL.md) ve [`android_kernel_xiaomi_msm8996`](https://github.com/Kaan-M/android_kernel_xiaomi_msm8996/tree/grapheneos-17) deposuna bakabilirsiniz.
