# Duo-DE AOSP 17 (`v2026.12.07`)

First hardware-verified **Android 17 (`android-17.0.0_r2` / `CP4A.261205.010`, SDK 37)** release of Duo-DE for the **Microsoft Surface Duo**!

## What's Included
- **Base:** AOSP 17 (`CP4A.261205.010`, `user` build, SELinux **Enforcing**, `ro.adb.secure=1`) with integrated GApps (`arm64-ab-gapps`).
- **Full Duo-DE Feature Parity:** Dual-screen posture handling (`PostureProcessor`), `DisplayMask` / `PaneManager` (`com.microsoft.device` + `-private`), Surface Duo overlays, `Launcher3QuickStep` Duo modifications, `libms_pen_charger`, and `TrebleApp`.
- **Android 17 Compatibility Fixes for Legacy 4.14 Kernel / API 30 Vendor:**
  - Restored legacy `/vendor/ueventd.rc` & `/odm/ueventd.rc` imports (`system/core`).
  - Restored `/dev/ion` (`ion_device`) SELinux label, `29.0`/`30.0` SELinux compat mappings, and VINTF compatibility matrices `5` & `6`.
  - Switched `com.android.virt` APEX to `ext4` and unpacked EROFS `com.google.android.gmssystem.prodvic.apex` for kernels without EROFS support.
  - Resolved BPF boot hangs (`netbpfload.rc` / `netd.rc`) and BPF ringbuf crashes (`LocalNetEventHandler`, `LoopbackEventHandler`, `TcpMetricsLogger`) on 4.14 kernels.
  - Handled `-ENOSYS` from binder freeze-state notifications in `CameraService` on kernels < 5.10.

## Flashing Notes
1. Decompress `aosp-arm64-ab-gapps-17.0-20261207.img.xz`.
2. In **bootloader** (for a clean install): `fastboot -w`
3. Reboot to **fastbootd**: `fastboot reboot fastboot`
4. Flash system: `fastboot flash system aosp-arm64-ab-gapps-17.0-20261207.img`
5. Reboot: `fastboot reboot`

> **Note:** First boot after a clean wipe takes ~2–3 minutes on the boot animation while ART runs initial `dexopt` across GApps and vendor apps. Subsequent boots are normal (~20–30s).
