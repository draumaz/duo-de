# Duo-DE AOSP 17 (`v2026.12.15`)

**Android 17 (`android-17.0.0_r2` / `CP4A.261205.010`, SDK 37)** release of Duo-DE for the **Microsoft Surface Duo**, continuing the native 5.4 kernel port and dual-screen polish from `v2026.12.13`.

## What's New Since `v2026.12.13`
- **Surface Duo 5.4 kernel integration (system side):**
  - **5.4 kernel bundled in the image and installed automatically:** the matched 5.4 boot image is packed at `/system/etc/duo/boot.img`; on first boot after flashing the system image, `rw-system.sh` writes it to the active `boot<slot>` partition, records its SHA-256 in `/metadata/duo_boot_sha256`, and triggers one automatic reboot into 5.4. No secondary `fastboot flash boot_a` step is needed. Devices already running the matching 5.4 boot image simply record the marker; a manually flashed stock 4.14 fallback or custom boot image is preserved after installation.
  - **Matched 5.4 `qca_cld3_wlan.ko` staging:** installs the 5.4-built Wi-Fi module into `/system/etc/modules/5.4.302-duo-de-5.4+/qca_cld3_wlan.ko` and exposes it early via the `/system/lib/modules/<uname -r>` bind-mount, avoiding `module_layout` failures from the stock 4.14 module.
  - **Reproducible module staging:** the WLAN module is now tracked in `duo-de/prebuilts/modules/` with a hash-verified staging script for fresh builds.
- **Dual-screen / UI fixes:**
  - **Stock 400 dpi default restored:** removed the custom 320 dpi product density default.
  - **Quick Settings Flashlight tile:** Click now toggles the binary rear torch state (previously ignored when torch strength was binary).
  - **GPU Touch Boost on 5.4:** init service no longer exits on the missing KGSL `gpubw` sysfs node and no longer uses `getevent -q`; swipes/fingers raise GPU min/cur frequency on 5.4.
  - **Surface Camera PaneManager fix:** reports stock pane IDs and unfolded pane geometry so the Surface Camera app opens correctly.
  - **Folded-left camera viewfinder fixed:** folded single-panel detection now uses the short display side (forced `1350x1800` / `1800x1350`) and selects the active left/right pane from `duo_display_composition`. Folded-left rear-camera preview is no longer mirrored while the folded-right selfie preview stays mirrored; visible preview orientation now matches the saved photo.
  - **Legacy media directory permissions:** fixed shared-storage directory permissions at boot for camera/photo/video saves.
- **Stability / platform:**
  - **SLPI restart level:** set to `RELATED` instead of resetting the SoC on a fatal SLPI error.
  - **SELinux permissive boot flag:** user-build init honors `androidboot.selinux=permissive`.
  - **H2B queueBuffer compatibility:** restored legacy HIDL 1.0 buffer queue conversion for camera/video paths.
  - **GMS / 4.14 compatibility:** standalone privileged `DuoGmsCoreVic` remains installed from the Google APEX payload (no EROFS dependency); its patch is now synced with the `duo-de` patch set.

## 5.4 Kernel Boot Image Notes (`boot_54_live_android.img`)
This release embeds the 5.4 kernel boot image directly in the system image at `/system/etc/duo/boot.img` (same bytes as `boot_54_live_android.img`) and installs it automatically on first boot:
- **SHA-256:** `5ee04c04a28011f180c172b18c141a21754a1ec282f2b4e17b9baf825b06f56b`
- **Kernel:** `5.4.302-duo-de-5.4+`, HEAD `2f72bb9ce` (`surfaceduo: add MSE dual-pack charging/battery protection and quiet boot log spam`)
- **DTB SHA-256:** `2b10269970b1e35d7cfd88050f8ef4c37a398052ceb51ee0568e473e64694435` (`sm8150-v2.dtb`)
- **WLAN module SHA-256:** `8e9de1bf3b2fc2fda5f117198ab59e0ed6f22bcd3b38955e2f78bbe00500800b` (`5.4.302-duo-de-5.4+` vermagic)
- **Included kernel fixes since `v2026.12.13`:**
  - Volume Up PMIC GPIO IRQ fix (`2ca981b22`).
  - Thermal ADC-TM legacy `"thr-int-en"` IRQ fallback so brightness reaches 100% and thermal zones report real temperatures (`06da1ff4e`).
  - FG error-spam cleanup and dual bq27742 gauge aggregation (`7eac96593`, `acd671814`).
  - Hardware video/screenrecord and camera video compatibility fixes: legacy VIDC control translation/flags/ION/bytesused, HEVC profile/level, H2B, legacy media permissions (`631fd37f1`, `f53187781`, `b9cf0c19e`, `3a92294e8`, `b13890037`, `ec465d8a4`, `a56a94f`).
  - Audio machine-microphone routes for non-silent camera video audio (`4605219da`).
  - MSE dual-pack charging and battery protection (`ms-chg`, `ms-battery-protection`, bq27742 HVT/manufacturer/protector/SOH properties), quiet OF `qcom,num-gpios` `#gpio-cells` log spam, silenced pre-probe battery error lines, and `xbl_hlos_hob` deinit fix (`2f72bb9ce`).
- **Persistent install:** dirty-flash only `system_a` via fastbootd (`adb reboot fastboot`) — the embedded 5.4 boot image installs itself to `boot_a` on first boot. Never flash `dtbo_a`, never run `fastboot -w`; keep stock 4.14 fallback (`kernel_backups/stock_boot_a.img`) intact.

## Flashing Notes
1. Decompress `aosp-arm64-ab-gapps-17.0-20261215.img.xz`.
2. **Dirty flash (from `v2026.12.13`, preserves `/data`):**
   ```bash
   adb -s <serial> reboot fastboot
   fastboot -s <serial> flash system aosp-arm64-ab-gapps-17.0-20261215.img
   fastboot -s <serial> reboot
   ```
   On Surface Duo 1 the 5.4 kernel is installed automatically from the system image on first boot (the device may reboot once by itself). No separate boot image flash is required.
3. **Clean flash (optional, wipes `/data`):** run `fastboot -w` in **bootloader** only when a clean flash is explicitly intended.

## Build Artifact Checksums
- `aosp-arm64-ab-gapps-17.0-20261215.img`: `c6066d10efd992498a135eb414b4880a6f56b77e60f86a324f900b6ab1e91056`
- `aosp-arm64-ab-gapps-17.0-20261215.img.xz`: `9ed25c9fd235721039fd24e818b5f7cec0a1ada1a83247b44206ceb027d4e08f`
