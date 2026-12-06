# Unofficial GrapheneOS 17 for Xiaomi Mi 5 (`gemini`)

Unofficial port of **GrapheneOS 17** (Android 17, `CP2A.260605.016`) for the **Xiaomi Mi 5 (`gemini` / `msm8996`, Linux `4.4.302-cip112-perf`)** with SELinux **Enforcing**, native GrapheneOS 17 Recovery, working GrapheneOS App Store, and custom native Material 3 Settings controls for Mi 5 hardware.

> **Disclaimer:** This is an **unofficial community port** not affiliated with or supported by the GrapheneOS project. Because the Xiaomi Mi 5 runs a legacy 4.4 kernel and unlocked bootloader, hardware-backed Verified Boot and modern kernel security mitigations available on officially supported Pixel devices do not apply here. Flash at your own risk, and **never relock the bootloader** (`fastboot flashing lock` / `fastboot oem lock` will brick the device on an unofficial build).

---

## What Works

- **Boot & Security:** SELinux **Enforcing**, GrapheneOS App Store (including system app updates like Vanadium via `fs-verity` graceful fallback on kernel 4.4), native GrapheneOS 17 Recovery with ADB sideload.
- **Core Hardware:** Wi-Fi, Bluetooth, Cellular/RIL, Audio, Camera, Flashlight (includes Android 17 AOSP binary flashlight tile fix), Fingerprint sensor, GPS, Vibration, Sensors, USB MTP/ADB.
- **Native Mi 5 Hardware Controls (`Settings → System → Buttons & LED`):**
  - Capacitive button backlight (enable/disable, illuminate only on key press, timeout, live brightness slider)
  - Live **Back ↔ Recents** swap & option to disable capacitive keys (for gesture navigation)
  - Fingerprint sensor **capacitive tap-to-home** & **screen-off fingerprint wakeup**
  - Physical **Home button click wakes lockscreen** (toggleable, default ON)
  - Screen-off **long-press Power for flashlight** (0 ms wake delay when disabled)
  - Screen-off **long-press Volume to skip music tracks**
  - Customizable **RGB Battery & Notification LED** colors and pulse behavior
- **Native Charging Optimization (`Settings → Battery → Charging optimization`):**
  - Hardware USB charging bypass (`/sys/class/power_supply/battery/battery_charging_enabled`)
  - Customizable **Stop charging at** (`50%–95%`) and **Resume charging below** (`30%–90%`) Material 3 sliders
  - SystemUI Shield/Defender battery icon & LED off while paused at limit
  - Working Battery Defender card (**Learn more** opens Charging Optimization; **Charge to 100% once** temporarily overrides the limit until unplugged)
- **3 GB RAM & Fluidity Tuning:** `lz4` ZRAM (100% RAM, `swappiness=85`), tuned `interactive` CPU governor & UFS read-ahead, removed unused NFC daemon loop.

---

## Flashing Prebuilt Releases (OTA Sideload)

Prebuilt `recovery.img` and `gemini-ota.zip` are available on the **[Releases](../../releases)** page.

1. Unlock your Mi 5 bootloader (do **not** relock it afterwards).
2. Flash the GrapheneOS 17 Recovery from fastboot:
   ```bash
   fastboot flash recovery recovery.img
   fastboot reboot recovery
   ```
3. *(First-time install / coming from another ROM)* In Recovery, select **Factory reset → Format data/factory reset**.
4. In Recovery, select **Apply update → Apply from ADB**, then on your computer run:
   ```bash
   adb sideload gemini-ota.zip
   ```
5. When sideload finishes, select **Reboot system now** (or run `adb reboot`).

> **Note:** On Xiaomi Mi 5, avoid `adb reboot sideload-auto-reboot` — the LK bootloader can boot-loop on that `/misc` BCB command. Always use plain `adb reboot recovery` and choose *Apply from ADB* in Recovery.

---

## Building from Source

1. Sync the **GrapheneOS 17** (`17` branch, `CP2A.260605.016`) source tree following the official GrapheneOS build documentation.
2. Clone this repository and apply the device trees + patches:
   ```bash
   git clone https://github.com/Kaan-M/grapheneos-17-xiaomi-gemini.git
   cd grapheneos-17-xiaomi-gemini
   ./apply_patches.sh /path/to/grapheneos-17
   ```
3. Provide the proprietary vendor blobs in:
   - `vendor/xiaomi/gemini`
   - `vendor/xiaomi/msm8996-common`
   *(Extracted from stock/LineageOS 22.x `gemini` & `msm8996-common` vendor trees.)*
4. Build the OTA package:
   ```bash
   cd /path/to/grapheneos-17
   source build/envsetup.sh
   lunch gemini-cur-userdebug
   m otapackage
   ```

---

## Repository Layout

- `device/xiaomi/gemini/` — Xiaomi Mi 5 device tree & prebuilt `4.4.302-cip112-perf` kernel
- `device/xiaomi/msm8996-common/` — Common Qualcomm MSM8996 device tree, SELinux policies, init scripts, and keylayouts
- `hardware/xiaomi/` — Xiaomi HIDL/AIDL hardware interfaces
- `patches/` — Minimal unified patches for 14 GrapheneOS 17 repositories (legacy kernel 4.4 BPF/ION/cgroups/fs-verity compatibility, Mi 5 hardware controller, charge limit, and Android 17 binary flashlight fix)
- `apply_patches.sh` — One-command installer for the trees and patches

---

## Türkçe Özet

**Xiaomi Mi 5 (`gemini`)** için resmi olmayan **GrapheneOS 17 (Android 17)** portu. SELinux **Enforcing**, çalışan GrapheneOS App Store, **Ayarlar → Sistem → Tuşlar ve LED** (kapasitif tuş ışığı, Geri/Son Uygulamalar değişimi, parmak izi dokunmatik Home, orta tuşla uyandırma, güç tuşuyla fener, ses tuşlarıyla şarkı değiştirme, RGB LED renkleri) ve **Ayarlar → Pil → Şarj optimizasyonu** (donanımsal şarj durdurma/başlatma sınırı ve tek seferlik %100 şarj) özelliklerini içerir.

Hazır kurulabilir `recovery.img` ve `gemini-ota.zip` dosyalarını **[Releases](../../releases)** bölümünden indirip Recovery üzerinden `adb sideload` ile kurabilirsiniz. **Bootloader'ı kesinlikle tekrar kilitlemeyin.**
