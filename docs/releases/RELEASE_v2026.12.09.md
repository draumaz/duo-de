# Duo-DE AOSP 17 (`v2026.12.09`)

Updated **Android 17 (`android-17.0.0_r2` / `CP4A.261205.010`, SDK 37)** release of Duo-DE for the **Microsoft Surface Duo** with a critical cgroup/scheduler fix for the 4.14 kernel.

## What's New Since `v2026.12.07`
- **Fixed cgroup v2 / `cpuctl` / `cpuset` mounting on Linux 4.14 (`libprocessgroup`):**
  - AOSP 17's `MountV2CgroupController` passed the `memory_recursiveprot` mount option (added in Linux 5.7) with no fallback, causing `CgroupSetup()` to abort with `EINVAL` right after mounting `blkio` — leaving `/sys/fs/cgroup`, `/dev/cpuctl`, and `/dev/cpuset` completely unmounted.
  - Added an `EINVAL` fallback to mount `cgroup2` without `memory_recursiveprot`, restoring full cgroup hierarchy (`/sys/fs/cgroup/apps` & `/system`, `/dev/cpuctl`, and `/dev/cpuset` with `background`/`system-background` pinned to little cores `0-3` and `top-app`/`foreground` on `0-7`).
  - Eliminates continuous `libprocessgroup` errors on process launch/task-profile updates and fixes major UI contention and screen-on battery drain caused by background apps running unconstrained on big/prime cores.
- **Build Fix:** Added `BUILD_BROKEN_VINTF_PRODUCT_COPY_FILES := true` in `device/phh/treble/board-base.mk` so legacy VINTF compatibility matrices (`5` & `6`) build cleanly from source.

## Base & Included Features
- **Base:** AOSP 17 (`CP4A.261205.010`, `user` build, SELinux **Enforcing**, `ro.adb.secure=1`) with integrated GApps (`arm64-ab-gapps`).
- **Full Duo-DE Feature Parity:** Dual-screen posture handling (`PostureProcessor`), `DisplayMask` / `PaneManager` (`com.microsoft.device` + `-private`), Surface Duo overlays, `Launcher3QuickStep` Duo modifications, `libms_pen_charger`, and `TrebleApp`.
- **Legacy 4.14 Kernel / API 30 Vendor Compatibility:** Legacy `/vendor/ueventd.rc` & `/odm/ueventd.rc`, `/dev/ion` SELinux label, `29.0`/`30.0` SELinux compat mappings, VINTF compatibility matrices `5` & `6`, non-EROFS APEX compatibility, BPF-less kernel workarounds, and binder freeze-state `-ENOSYS` handling.

## Flashing Notes
1. Decompress `aosp-arm64-ab-gapps-17.0-20261209.img.xz`.
2. *(Optional — only needed for a clean install from A16 or stock)* In **bootloader**: `fastboot -w`
3. Reboot to **fastbootd**: `fastboot reboot fastboot`
4. Flash system: `fastboot flash system aosp-arm64-ab-gapps-17.0-20261209.img`
5. Reboot: `fastboot reboot`

> **Note:** Dirty flashing over `v2026.12.07` works without wiping data.
