# Implementation Plan: Built-in Hinge Veil (0° ↔ 145° Glassy Gaussian Blur) for Kuu

## Goal

Integrate the hardware-verified **HingeVeil** effect directly into the **Kuu** Android 17 GSI ROM for Surface Duo 1:
- **Opening (`5° → 145°`)**: immediately covers the display in a solid black + heavy glassy Gaussian blur (`300 px` default) as the lid opens (masking the brief panel wake-up flash), then smoothly and progressively un-blurs (`inv^2.3`) and undarkens (`inv^1.8`) tied directly to the hinge angle until `145°` (`≥ 142°`) or movement stops (`600 ms`).
- **Closing (`145° → 0°`)**: detects active downward closing below `143°` (`≥ 4°` drop within `500 ms`), seamlessly frosts/blurs/darkens to pure black toward `0°`, and holds dark near closed (`≤ 12°`) until the hall sensor turns the display off (or clears back to sharp if stopped mid-close or reopened).
- **Rotation blocking while hinge is in motion**: suppress screen rotation throughout the entire hinge motion sweep (`0° ↔ 355°`, including slow opens/closes) without modifying the user's `ACCELEROMETER_ROTATION` setting, resuming rotation cleanly once the hinge stops moving.

Unlike the standalone prototype (`<workspace>/hingeveil`), building this into `PostureProcessor` requires **zero Root, zero Shizuku, zero AccessibilityService, and zero third-party dependencies**.

---

## 1. Architecture & Why `PostureProcessor` Is the Right Home

`aosp/packages/thain/services/PostureProcessor` is already shipped in Kuu (`device/phh/treble/base.mk:286`, `vendor/surface/config.mk:3`) and already has every privilege and hardware signal needed:

1. **Privileged overlay above Keyguard with zero AccessibilityService**:
   - `PostureProcessor` is `privileged: true`, `certificate: "platform"`, `platform_apis: true`, `persistent="true"`, `sharedUserId="android.uid.system"`, and holds `SYSTEM_ALERT_WINDOW` + `INTERNAL_SYSTEM_WINDOW`.
   - Use `WindowManager.LayoutParams.TYPE_DISPLAY_OVERLAY` (or `TYPE_SECURE_SYSTEM_OVERLAY`) with `PRIVATE_FLAG_TRUSTED_OVERLAY` + `FLAG_DIM_BEHIND` + `FLAG_BLUR_BEHIND`. This renders above Keyguard/lockscreen, status bar, nav bar, and all apps.
2. **Pre-wake attachment (eliminates even a 1-frame wake flash)**:
   - `PostureProcessorService.HallSensorListener` calls `powerManager?.wakeUp(..., PowerManager.WAKE_REASON_LID, "hall opened")` directly (`PostureProcessorService.kt:760`).
   - Attaching the veil **immediately before** `powerManager?.wakeUp(...)` guarantees the solid-black + 300 px blur layer is already present before the display backlight lights up.
3. **Single-pass SurfaceFlinger compositing (`Dimmer` fast path)**:
   - Verified in AOSP `WindowState.java:5688–5723` and `DimmerAnimationHelper.java:192–202`: using `FLAG_DIM_BEHIND` + `FLAG_BLUR_BEHIND` with a `Color.TRANSPARENT` view drives both `dimAmount` and `blurBehindRadius` on `mDimSurface` in one RenderEngine (`KawaseDualFilterV2`) pass.
   - Keeping a tiny non-zero floor (`blur ≥ 1 px`, `dim ≥ 0.005f`) while actively `TRACKING` (including frame 0 of `beginClosing()`) guarantees `mDimState` stays live and hits `DimmerAnimationHelper`'s direct zero-latency `setCurrentState()` path on every frame in both directions.
4. **Zero extra dependencies**:
   - Uses only core Android framework classes (`View`, `WindowManager`, `Choreographer`, `Color`, `Handler`, `SystemProperties`) — no AndroidX or Kotlin coroutines needed in `Android.bp`.

---

## 2. Scope & Guardrails

### Repositories & Patch Numbers

| AOSP Repo | Current HEAD | Patch Dir (`kuu/patches/duo/...`) | Next Patch |
|---|---|---|---|
| `aosp/packages/thain/services/PostureProcessor` | `e8db56a` | `packages_thain_services_PostureProcessor/` | Next available (`0002`+) |
| `aosp/packages/thain/rro_overlays` | `6c35fde` | `packages_thain_rro_overlays/` | `0002` |
| `aosp/frameworks/base` *(only if stationary hinge jitter blocks rotation)* | `9620bc1fb` | `platform_frameworks_base/` | Next available (`0030`+) |
| `aosp/treble_app` *(optional settings toggle)* | `7f11f22` | `treble_app/` | Next available (`0005`+) |
| `aosp/vendor/hardware_overlay` *(build artifact)* | `bb0bbb9` | *(copy rebuilt `TrebleApp.apk` to `TrebleApp/app.apk`)* | — |

### Files to Add / Modify

1. **Add** `aosp/packages/thain/services/PostureProcessor/src/main/kotlin/com/thain/duo/controllers/HingeVeilController.kt` (ported cleanly from `<workspace>/hingeveil/app/src/main/java/xyz/draumaz/hingeveil/VeilOverlayController.java`).
2. **Modify** `aosp/packages/thain/services/PostureProcessor/src/main/kotlin/com/thain/duo/PostureProcessorService.kt`.
3. **Modify** `aosp/packages/thain/rro_overlays/DuoDisplayFeaturesOverlay/res/values/config.xml` (tune `DisplayRotation.FoldController` hinge rotation-pause thresholds).
4. **Modify** *(optional, only if needed)* `aosp/frameworks/base/services/core/java/com/android/server/wm/DisplayRotation.java` (`FoldController.onHingeAngleChanged` motion-delta guard).
5. **Modify** *(optional UI toggle)*:
   - `aosp/treble_app/app/src/main/res/xml/pref_duo.xml`
   - `aosp/treble_app/app/src/main/java/me/phh/treble/app/DuoSettings.kt`
   - `aosp/treble_app/app/src/main/java/me/phh/treble/app/Duo.kt`

### Off-limits / Critical Guardrails

- **GSI safety**: gate activation on Surface Duo (`!isDuo2` or `Build.DEVICE == "duo"`, plus `persist.sys.phh.duo.hinge_veil` defaulting to `"1"` on Duo) so non-Duo GSI devices are completely untouched.
- **No wakeups while closed**: keep `hingeSensor` unregistered when the lid is closed (`MSG_TURN_OFF_SENSORS` / `ACTION_SCREEN_OFF`). Use `SENSOR_DELAY_FASTEST` on the default `TYPE_HINGE_ANGLE` sensor **only while the screen is interactive** so closing/opening tracks smoothly with zero idle battery drain.
- **Do not break Touch HAL or Hall sleep/wake**: keep `touchHalAngleSet(angle)`, `ScreenStateBroadcastReceiver` (`touchHalSetInteractive`), and `HallSensorListener` sleep/wake intact.
- **Do NOT use `IWindowManager.freezeRotation()`**: `freezeRotation()` writes `Settings.System.ACCELEROMETER_ROTATION = 0`, toggling the user's Quick Settings auto-rotate tile and risking stuck rotation on crash. Use WindowManager's native `DisplayRotation.FoldController` (`config_windowManagerPauseRotationWhenUnfolding`) instead.
- **Kuu hard rules**: always pass `-s <serial>` to `adb`/`fastboot`; never `git add -A` in `aosp/`; never push to `upstream` (`origin` only); verify with `verify-image.sh` (`IMAGE_OK`) before dirty-flashing `system` via `fastbootd`; never flash `dtbo` or `fastboot -w`.

---

## 3. Ordered Edit Steps

### Step 1 — Add `HingeVeilController.kt` in `PostureProcessor`

Create `aosp/packages/thain/services/PostureProcessor/src/main/kotlin/com/thain/duo/controllers/HingeVeilController.kt` porting the verified logic from `<workspace>/hingeveil/.../VeilOverlayController.java` with these exact tuned parameters:

- **Angle & motion constants**:
  - `START_ANGLE_DEG = 5f`
  - `END_ANGLE_DEG = 145f`
  - `COMPLETE_ANGLE_DEG = 142f`
  - `SKIP_IF_ALREADY_OPEN_DEG = 140f`
  - `CLOSE_TRIGGER_ANGLE_DEG = 143f`
  - `CLOSE_ARM_DROP_DEG = 4f`
  - `NEAR_CLOSED_HOLD_DEG = 12f`
  - `MOTION_THRESHOLD_DEG = 0.5f`
  - `MOTION_ARM_DELTA_DEG = 4f`
  - `NO_MOTION_FALLBACK_MS = 2200L`
  - `IDLE_WINDOW_RESET_MS = 500L`
  - `SMOOTHING_RATE = 8.5f`
- **Tunable system properties (with verified defaults)**:
  - `persist.sys.phh.duo.hinge_veil` (default `true` on Duo 1): master enable toggle.
  - `persist.sys.phh.duo.hinge_veil_blur` (default `300`, clamped `20..500`): max Gaussian blur radius in px.
  - `persist.sys.phh.duo.hinge_veil_stop_ms` (default `600`, clamped `120..1200`): stop-motion dismiss timeout in ms.
  - `persist.sys.phh.duo.hinge_veil_fade_ms` (default `260`, clamped `80..800`): final cubic ease-out fade duration in ms.
- **Visual curves (`applyVisuals` + `HingeVeilView`)**:
  - `inv = 1f - clamp01(progress)`
  - `baseDim = inv.pow(2.6f) * 0.45f` (light base dim on `mDimSurface`)
  - `blurPx = (maxBlurPx * inv.pow(2.1f)).roundToInt()` (perceptually linear Gaussian de-blur counteracting logarithmic human blur perception)
  - Live `TRACKING` floor: `blurPx = max(1, blurPx)`, `baseDim = max(0.005f, baseDim)`
  - `SMOOTHING_RATE = 8.5f`, dim update threshold `0.001f` (silky continuous updates across discrete hinge sensor steps)
  - Directional hinge-emanating `HingeVeilView` (`LinearGradient` symmetric around `0.5f`, automatically vertical in landscape and horizontal in portrait):
    - 5-stop dark gradient (`edgeAlpha = inv^3.0`, `midAlpha = inv^1.85`, `hingeAlpha = inv^1.15`, shoulder `spread = 0.08 + 0.40 * inv^0.85`, colors `rgb(0,0,0)` / `rgb(2,3,5)`).
    - Concentrated pure-black hinge crease shadow (`creaseAlpha = inv^0.9 * 0.55`, span `0.04 + 0.22 * inv`) so the frosted blur visually emanates outward from the hinge on close and pulls back into the hinge seam on open.
  - Commit via `windowManager.updateViewLayout(veilView, lp)` when `blurPx != lastAppliedBlurPx || abs(baseDim - lastAppliedDim) >= 0.001f`.
- **Privileged WindowManager params**:
  - `type = WindowManager.LayoutParams.TYPE_DISPLAY_OVERLAY` (fallback `TYPE_APPLICATION_OVERLAY` if needed)
  - `flags = FLAG_NOT_FOCUSABLE or FLAG_NOT_TOUCHABLE or FLAG_LAYOUT_IN_SCREEN or FLAG_LAYOUT_NO_LIMITS or FLAG_DIM_BEHIND or FLAG_BLUR_BEHIND`
  - `privateFlags = WindowManager.LayoutParams.PRIVATE_FLAG_TRUSTED_OVERLAY`
  - `format = PixelFormat.TRANSLUCENT`
  - `layoutInDisplayCutoutMode = LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS`
  - `view.setBackgroundColor(Color.TRANSPARENT)` (all blur + dim composited on `mDimSurface`).

### Step 2 — Wire `HingeVeilController` into `PostureProcessorService.kt`

Edit `aosp/packages/thain/services/PostureProcessor/src/main/kotlin/com/thain/duo/PostureProcessorService.kt`:

1. **Field & init in `onCreate()`**:
   - Add `private var hingeVeilController: HingeVeilController? = null` and `private var lastHingeAngle: Float = -1f`.
   - Instantiate `hingeVeilController = HingeVeilController(this, userWm!!)` when `!isDuo2` (or on all Duo models if desired).
   - Register `hingeSensor` using `sensorManager!!.getDefaultSensor(Sensor.TYPE_HINGE_ANGLE)` with `SensorManager.SENSOR_DELAY_FASTEST` while the screen is interactive (and keep it unregistered while screen is off / lid closed).
2. **Pre-wake hook in `HallSensorListener.onSensorChanged()`**:
   - In the lid-open branch (`else if (currentHallValue == 0)`), call `hingeVeilController?.onScreenOn(lastHingeAngle)` **immediately before** `powerManager?.wakeUp(...)` so the solid-black + 300 px blur veil is already attached before the panel backlight illuminates.
3. **Screen on/off hooks in `ScreenStateBroadcastReceiver.onReceive()`**:
   - On `Intent.ACTION_SCREEN_ON`: re-register `hingeSensor` (`SENSOR_DELAY_FASTEST`) and call `hingeVeilController?.onScreenOn(lastHingeAngle)` (no-op if already attached by `HallSensorListener`, and handles power-button wake while partially open; skips if `lastHingeAngle >= 140f`).
   - On `Intent.ACTION_SCREEN_OFF`: call `hingeVeilController?.onScreenOff()` and unregister `hingeAngleSensorListener` (zero idle power draw).
4. **Live angle forwarding in `HingeAngleSensorListener.onSensorChanged()`**:
   - Capture raw float `val angle = sensorEvent.values[0]`, store `lastHingeAngle = angle`, call `hingeVeilController?.onHingeAngle(angle)`, and keep `setHingeAngle(angle.toInt())` for Touch HAL.
5. **Cleanup in `onDestroy()`**:
   - Call `hingeVeilController?.destroy()` and unregister `hingeAngleSensorListener`.

Commit in `aosp/packages/thain/services/PostureProcessor` (stage only the added/modified files).

### Step 3 — Block Screen Rotation While Hinge Is in Motion (`packages/thain/rro_overlays` + `DisplayRotation.FoldController`)

Kuu already enables WindowManager's native `DisplayRotation.FoldController` via `packages_thain_rro_overlays/0001` (`DuoDisplayFeaturesOverlay/res/values/config.xml`), which pauses sensor rotation in `DisplayRotation.java:2017–2029` (`onHingeAngleChanged`) without touching `Settings.System.ACCELEROMETER_ROTATION`. However, its current thresholds (`maxHingeAngle = 330`, `hingeEventTimeout = 400 ms`) leave two gaps:
- Motion between `330°` and `355°` (folding/unfolding near single-screen) is unblocked.
- Slow opens/closes (gaps `> 400 ms`) can still trigger a rotation mid-motion before HingeVeil's `600 ms` stop-motion timeout.

1. **Tune `aosp/packages/thain/rro_overlays/DuoDisplayFeaturesOverlay/res/values/config.xml`**:
   ```xml
   <bool name="config_windowManagerPauseRotationWhenUnfolding">true</bool>
   <integer name="config_pauseRotationWhenUnfolding_maxHingeAngle">355</integer>
   <integer name="config_pauseRotationWhenUnfolding_hingeEventTimeout">700</integer>
   <integer name="config_pauseRotationWhenUnfolding_displaySwitchTimeout">1000</integer>
   ```
   - `355°` covers the full active hinge sweep while still allowing normal rotation when resting folded-back (`356°–360°`).
   - `700 ms` aligns with HingeVeil's `600 ms` stop-motion timeout (+ `100 ms` margin) so rotation never fires mid-unfold/mid-close and resumes right after the hinge comes to rest.
2. **Optional motion-delta guard in `DisplayRotation.java:2017–2029` (only if stationary hinge jitter blocks rotation)**:
   - On hardware, verify whether the Duo hinge sensor emits micro-jitter events (`< 0.5°`) while held still at `90°` or `180°`. If stationary jitter keeps `mShouldIgnoreSensorRotation = true`, gate `onHingeAngleChanged(float hingeAngle)` in `DisplayRotation.FoldController` on `Math.abs(hingeAngle - mLastHingeAngle) >= 0.5f` so only real hinge motion refreshes `mLastHingeAngleEventTime`.

Commit in `aosp/packages/thain/rro_overlays` (and `aosp/frameworks/base` only if the jitter guard is needed).

### Step 4 — Add Treble Settings Toggle (`aosp/treble_app`, optional)

1. **`app/src/main/res/xml/pref_duo.xml`**: add a `SwitchPreference` under Surface Duo settings:
   - `android:key="key_duo_hinge_veil"`
   - `android:defaultValue="true"`
   - `android:title="Hinge Blur Veil"`
   - `android:summary="Smoothly de-blur and reveal the display while opening or closing the hinge (0°–145°)."`
2. **`app/src/main/java/me/phh/treble/app/DuoSettings.kt`**: add `val hingeVeil = "key_duo_hinge_veil"`.
3. **`app/src/main/java/me/phh/treble/app/Duo.kt`**: handle `DuoSettings.hingeVeil` -> `Misc.safeSetprop("persist.sys.phh.duo.hinge_veil", if (b) "1" else "0")`.
4. Commit in `aosp/treble_app`, rebuild `TrebleApp.apk` (`bash build.sh release`), and copy to `aosp/vendor/hardware_overlay/TrebleApp/app.apk`.

---

## 4. Build, Verify & Flash

1. Incremental system image build:
   ```bash
   <workspace>/kuu/skills/duo-de-system-image-build/scripts/build-image.sh <workspace>/aosp fast
   ```
2. Verify image before flashing:
   ```bash
   <workspace>/kuu/skills/duo-de-system-image-build/scripts/verify-image.sh <workspace>/aosp
   ```
   Require `IMAGE_OK`.
3. Dirty-flash `system` via `fastbootd` (always with `-s <serial>`):
   ```bash
   adb -s <serial> reboot fastboot
   fastboot -s <serial> flash system <workspace>/aosp/out/target/product/tdgsi_arm64_ab/system.img
   fastboot -s <serial> reboot
   ```
4. Uninstall the standalone prototype app (`adb -s <serial> uninstall xyz.draumaz.hingeveil`) so it doesn't double-layer over the built-in ROM veil.

---

## 5. Hardware Verification Checklist

1. **Opening (`0° → 145°`)**:
   - Open from closed -> zero bright wake flash; starts solid black + heavy glassy blur and progressively un-blurs/undarkens smoothly to sharp focus at `145°`.
   - Open partway (e.g. `90°` book mode) and stop -> smoothly finishes clearing after `~600 ms`.
2. **Closing (`145° → 0°`)**:
   - Close from flat `180°` -> remains completely clear until crossing `~143°`, then seamlessly frosts/blurs/darkens to pure black as it folds shut into `ACTION_SCREEN_OFF`.
   - Stop mid-close (e.g. `80°`) or reopen -> smoothly clears back to sharp focus.
3. **Power-button wake while flat (`180°`) or folded back (`360°`)**:
   - Veil does NOT trigger (`angle >= 140°`).
4. **Lockscreen coverage**:
   - Works above Keyguard/lockscreen, status bar, and nav bar with zero AccessibilityService enabled.
5. **Rotation blocking while hinge is in motion**:
   - Tilt the Duo 90° while actively opening (`0° → 145°`), closing (`145° → 0°`), or folding (`180° ↔ 355°`) -> screen rotation stays locked throughout the motion.
   - Stop moving the hinge and wait `~700 ms` -> screen rotates normally to match orientation, and resting flat (`180°`) or folded-back (`360°`) rotates freely.
   - Confirm Quick Settings auto-rotate toggle (`Settings.System.ACCELEROMETER_ROTATION`) is never modified, and `adb -s <serial> shell dumpsys window displays | grep -i -E "FoldController|mShouldIgnoreSensorRotation"` shows rotation pause toggling cleanly.
6. **Property & toggle checks**:
   - Toggling **Hinge Blur Veil** off in Treble Settings (or `setprop persist.sys.phh.duo.hinge_veil 0`) disables the veil cleanly.
   - `dumpsys sensorservice` confirms `Hinge Angle` is unregistered while the lid is closed.

---

## 6. Patch Export & Docs

Export git-format patches to:
- `kuu/patches/duo/packages_thain_services_PostureProcessor/NNNN-Duo-add-built-in-hinge-blur-veil-overlay.patch`
- `kuu/patches/duo/packages_thain_rro_overlays/0002-Duo-extend-hinge-motion-rotation-pause-to-355deg-700.patch`
- `kuu/patches/duo/platform_frameworks_base/NNNN-Duo-ignore-sub-degree-hinge-jitter-in-FoldController.patch` *(only if stationary jitter guard is needed)*
- `kuu/patches/duo/treble_app/NNNN-Duo-add-Hinge-Blur-Veil-toggle.patch` *(if Step 4 is included)*

Update `kuu/docs/kernel-port/HANDOFF.md` (Key paths image bullet, §5 ROM commits, `_Last updated_`) and `kuu/docs/kernel-port/PORT_HISTORY.md`, copy the verified image + `.sha256` to `kuu/builds/`, commit in `kuu`, and push `dev-17` to `origin` only.
