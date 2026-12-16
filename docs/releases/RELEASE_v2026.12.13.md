# Duo-DE AOSP 17 (`v2026.12.13`)

**Android 17 (`android-17.0.0_r2` / `CP4A.261205.010`, SDK 37)** release of Duo-DE for the **Microsoft Surface Duo**, with native dual-screen taskbar/split-screen polish, posture-aware power & brightness fixes, standalone privileged GMS for 4.14 kernels, and built-in Circle to Search.

## What's New Since `v2026.12.09`
- **Dual-Screen Home, Dock, Taskbar & Split-Screen Polish:**
  - **Symmetric dual-panel workspace & dock padding:** In unfolded horizontal (spanned landscape) mode, workspace columns, widgets, Hotseat dock icons, and the search bar are symmetrically centered on each panel with balanced outer margins and a matching center gap around the physical hinge gutter. In two-panel portrait mode, workspace rows split cleanly above and below the horizontal hinge gutter.
  - **Hinge-aware taskbar:** In unfolded horizontal mode, taskbar icons automatically part around the physical hinge band so no icon or divider is cut off beneath the hinge.
  - **Native all-icons taskbar scaling:** Integrates `duo-de-taskbarallicons` natively into `Launcher3QuickStep` — all pinned dock apps stay visible and uniformly scale to fit single-panel portrait without Xposed.
  - **Split-screen handles & unfold snap:** Restores split handles/status bar visibility and snaps unfold transitions cleanly to the hinge.
- **Native GPU Touch Boost (Surface Duo 1):**
  - Integrates `duo-gsi-touch-boost` natively as a system service (`duo_touch_boost`), raising Adreno 640's minimum GPU clock (`585 MHz`) and GPU↔DDR bus floor (`5161`) while fingers/pen are touching the screen (with a 2s release hold) to eliminate portrait dual-pane frame drops. Controlled via **Settings → DUO-DE Treble Settings → DUO-DE Features → Performance → GPU Touch Boost** (default **ON**).
- **Surface Pen Support (forward-ported from upstream `#323` & `#328`):**
  - Includes the built-in **Surface Pen** settings app and single-screen floating Pen Menu (`DuoPen`), plus native tail-button shortcut routing (single/double/hold press + screenshot) on both Surface Duo 1 and Surface Duo 2, while retaining the wireless pen-charger boot preference on Duo 2.
- **Posture-Aware Power & Brightness Fixes:**
  - **Auto-brightness pause when ALS panel is off:** `PostureProcessor` publishes `duo_display_composition`; when folded to Left-panel-only (Right panel with `PA22A Ambient-Light_0` off/covered), `AutomaticBrightnessController` pauses ALS updates without altering your Adaptive Brightness setting and resumes seamlessly when switching back to Right or Both panels.
  - **Folded-flat sleep fix:** `FaceDownDetector` inverts the Z-axis of `Accelerometer_0` (mounted in the Right panel) while in Left-panel-only mode, fixing rapid false flip-to-sleep when laying the folded Duo face-up on a desk while keeping real face-down sleep working.
- **Native Circle to Search (no Xposed/root required):**
  - Integrates `cts-enabler` natively: grants `ACCESS_CONTEXTUAL_SEARCH` to `Launcher3QuickStep` via manifest + privapp allowlist, defaults `search_all_entrypoints_enabled` on, and applies Pixel 9 (`tokay`) device identity exclusively inside `com.google.android.googlequicksearchbox`.
- **Standalone Privileged GMS for 4.14 Kernel:**
  - Unpacks Google's EROFS `com.google.android.gmssystem.prodvic.apex` into privileged `/system/product/priv-app/DuoGmsCoreVic` so Play Services updates retain `SYSTEM UPDATED_SYSTEM_APP PRIVILEGED` flags on 4.14 kernels without EROFS.
- **Security Patch & System Info:**
  - Preserves the real **December 5, 2026** (`2026-12-05`) AOSP 17 system security patch level (while keeping Keymaster isolated on the vendor patch date) instead of overwriting it with the 2023 vendor date at boot.
  - Updated **About device** attribution to `draumaz/duo-de v2026.12.13`.

## Flashing Notes
1. Decompress `aosp-arm64-ab-gapps-17.0-20261213.img.xz`.
2. **Dirty flash (from `v2026.12.07` / `v2026.12.09`, preserves `/data`):**
   ```bash
   adb reboot bootloader
   fastboot reboot fastboot
   fastboot flash system aosp-arm64-ab-gapps-17.0-20261213.img
   fastboot reboot
   ```
3. **Clean flash (optional, wipes `/data`):** run `fastboot -w` in **bootloader** before `fastboot reboot fastboot`.

> **Note:** If you previously installed the `dev.duo.taskbarallicons`, `dev.local.ctsenabler`, or `duo-gsi-touch-boost` Xposed/Magisk modules, disable or uninstall them after updating — all three are now built natively into the ROM.
