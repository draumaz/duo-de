# Kuu AOSP 17 (`v2026.12.18`)

**Android 17 (`android-17.0.0_r2` / `CP4A.261205.010`, SDK 37)** release of Kuu for the **Microsoft Surface Duo**, continuing the native 5.4 kernel port and dual-screen experience from `v2026.12.15`.

## What's New Since `v2026.12.15`
- **Kuu identity and visual refresh:**
  - Rebranded the ROM from Duo-DE to **Kuu** across Treble Settings, About device (`Kuu, based on Android 17`), icons, README, and build/staging tooling.
  - Added the **Yökuu** and **Päiväkuu** default wallpapers, with Yökuu as the built-in default wallpaper for fresh setups.
  - Added the **V07 Pocket Kuu** boot animation.
  - Updated the 5.4 kernel localversion to `5.4.302-kuu-5.4+` and moved the matched Wi-Fi module to `/system/etc/modules/5.4.302-kuu-5.4+/qca_cld3_wlan.ko`.
- **Dual-screen multi-windowing:**
  - **Nested multi-split:** support for 3-pane and 4-pane layouts (one full panel plus a perpendicular split, or 2x2) with independent per-pane resizing, 25/50/75% magnetic snap points, free divider ratios with stock kinetic fling, and 40dp nested divider handles.
  - **Drag-and-drop pane management:** drag an app onto a nested pane to replace only that half, drag to the center band to replace a whole pane, move/swap apps already open in split panes, and drag a divider to an edge to dismiss a pane and promote the survivor.
  - Nested dividers stay below the system UI (status bar, Quick Settings, IME) and hide while overview/recents is visible; nested split panes keep an opaque black backdrop during taskbar/recents gestures, and Launcher animates nested panes at their real bounds to avoid flashing or stale sizing.
- **Hinge, posture and panels:**
  - **Custom 300°/330° second-panel unfold behavior:** in Automatic mode, Duo 1 promotes Brochure/Flip single-screen postures to dual-screen when opening to <=300° (`persist.sys.phh.duo.dual_on_angle`, default `300`) and keeps the second panel on until folding back reaches 330° (`persist.sys.phh.duo.dual_off_angle`, default `330`).
  - **Peek mode removed** and closed-lid Hall sensor events deduplicated, eliminating repeated close log/sleep/unregister spam while retaining single-event close/open behavior. Relevant Peek settings and stale default notification-listener access were removed.
  - Rotation is paused while the hinge is folding/unfolding, and the framework FoldController state is enabled for Duo.
  - **Default single-app launches span both panels** again; per-panel DisplayArea launch routing/default panel policy was removed.
  - **Drag to the hinge to span:** dropping an app onto the center hinge band exits any split/nested sub-panels and opens that app across both panels.
  - **Auto-split when a second app is summoned:** with one fullscreen app spanning both panels, tapping another app in the Taskbar (new app, deep shortcut, or running single task) opens the current app on the left/main panel and the summoned app on the right/side panel in hinge-pinned split screen. The same auto-split now works for **deep links and external intents** (for example, tapping a link in Kestrel to open Firefox), including when the target browser task already exists; launching from Home stays fullscreen.
  - Removed the redundant top-center **app handle** on Duo app panels (fullscreen and split), avoiding accidental handle menus and long-press conflicts. Nested divider handles are retained for pane resizing.
- **System UI and UX fixes:**
  - Center the cold-start splash icon on the right panel when unfolded.
  - Fixed Quick Settings screen recording: selects a working encoder/size/level from real codec capabilities, cleans up on start failure, and no longer saves empty videos.
  - Smoothed the gesture-navigation overview enter animation.
  - Kept recents focus on Launcher during Duo panel gestures so swipe-up dismissal does not bounce focus back to a panel app.
  - Send Settings -> System -> System updates directly to the TrebleApp updater.
  - Updated the default display density override to `320` while keeping the built-in display's 400 dpi physical density.
- **Repository/build cleanup:** removed the legacy TrebleDroid A16 syncbot workflow and sync script; updated docs and build helpers for Kuu.

## 5.4 Kernel Boot Image Notes
This release embeds the matched 5.4 kernel boot image directly in the system image at `/system/etc/duo/boot.img` and installs it automatically on first boot:
- **SHA-256:** `8029bf6fd53e5b7376e581ca501561342122e6e8ba634c68e9f4b1f68cf1674c`
- **Kernel:** `5.4.302-kuu-5.4+`, HEAD `4a60ad557` (VP9 capture-plane `data_offset` fix; includes Kuu rebrand and prior MSE charging/battery protection)
- **WLAN module SHA-256:** `2c2c4624b81ac80b4b07974093d49def564ef0e536e1b5a5d8e3bf1e4531e225` (`/system/etc/modules/5.4.302-kuu-5.4+/qca_cld3_wlan.ko`)
- **Included 5.4 changes since `v2026.12.15`:**
  - HID-over-SPI output report framing and `HID_REQ_SET_REPORT` status fix for touch/HID feature-report writes and MT-mode switches (`a05ac72f1`).
  - Kuu kernel rebrand to `5.4.302-kuu-5.4+` (`6ec367ee5`).
  - VP9 decode capture-plane `data_offset` copy fix (`4a60ad557`) so the 4.14 OMX IL sees per-buffer extradata planes, eliminating per-frame crop/port-reconfig errors and the associated YouTube battery drain.
  - Retains the `v2026.12.15` dual-pack charging/battery protection, panel/display, camera/video, audio, and quiet-boot fixes.
- **Persistent install:** dirty-flash only `system_a` via fastbootd (`adb reboot fastboot`); when the embedded boot SHA differs, the first boot writes it to the active `boot<slot>`, records `/metadata/duo_boot_sha256`, and triggers one automatic reboot. No separate `fastboot flash boot_a` step is needed. Never flash `dtbo_a`, never run `fastboot -w` for a dirty update.

## Flashing Notes
1. Decompress `aosp-arm64-ab-gapps-17.0-20261218.img.xz`.
2. **Dirty flash (from `v2026.12.15`, preserves `/data`):**
   ```bash
   adb -s <serial> reboot fastboot
   fastboot -s <serial> flash system aosp-arm64-ab-gapps-17.0-20261218.img
   fastboot -s <serial> reboot
   ```
   On Surface Duo 1 the matching 5.4 kernel is installed automatically from the system image on first boot (the device may reboot once by itself). No separate boot image flash is required.
3. **Clean flash (optional, wipes `/data`):** only when a clean flash is explicitly intended, wipe in **bootloader** mode per the project documentation.

## Build Artifact Checksums
- `aosp-arm64-ab-gapps-17.0-20261218.img`: `57e2f2b61c2d3fd04e9ef6d279e090f67aebe2f55a621ffca80019841ed5ed30`
- `aosp-arm64-ab-gapps-17.0-20261218.img.xz`: `9919c86e0cd499ae6d047baab139aeec827fa3b8d8c8db4eb8d6e275eb18551d`
