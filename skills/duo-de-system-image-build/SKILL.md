---
name: duo-de-system-image-build
description: Build, verify, and flash the Duo-DE AOSP 17 system image from a fresh duo-de clone. Use when asked to build system.img, fix GApps/GMS or EROFS problems, rebuild SystemUI, or flash the Surface Duo.
---

# Duo-DE system image build

This skill assumes you have a **fresh clone of `duo-de`** and no AOSP tree yet. `duo-de`
is the build/patch repo, not the AOSP tree. Clone it wherever you like, then create a
separate AOSP workspace:

```bash
DUODE=/path/to/duo-de          # the clone this skill lives in
AOSP=/path/to/aosp             # empty directory, will become the AOSP root
```

Everything below uses those two variables. Run commands from the AOSP root unless
stated otherwise.

## Non-negotiables

- A **dirty** flash writes only `system`; `/data` is preserved. Never run `fastboot -w`,
  `fastboot erase userdata`, or delete logical partitions unless the human picked
  **clean** in the mandatory `question` pop-up *and* confirmed a second pop-up.
- Do not flash until the artifact verification passes.
- If `fastboot getvar unlocked` is not `yes`, stop. Never attempt to unlock anything.
- Never report "built" from logs alone. Prove the image contents with `debugfs` /
  `aapt2` / `apksigner` and, after flashing, on-device checks.
- Do not `xz` the image during the dev loop. Compression is publish-time only, after
  the human accepts the flashed image.
- Do not use `git commit -a` in the AOSP tree. It intentionally has thousands of
  trimmed test files; stage only the paths you changed.
- The branch may not contain the later Duo split/status-bar patches. Do not claim
  those behaviors were built unless the tree actually has them.

## Host prerequisites

AOSP 17 needs a lot of RAM; 30 GB plus swap is a practical minimum. Use `-j6`, not
the core count, on a 30 GB machine.

```bash
free -h; swapon --show
# if needed:
sudo fallocate -l 16G /swapfile-duo
sudo chmod 600 /swapfile-duo
sudo mkswap /swapfile-duo
sudo swapon /swapfile-duo
```

Host packages (Ubuntu/Debian; adjust for your distro):

```bash
sudo apt-get install -y git git-lfs bc bison build-essential curl flex \
  g++-multilib gcc-multilib gnupg gperf imagemagick jq libncurses5 \
  libssl-dev libxml2-utils lzop m4 python3 rsync unzip zip zlib1g-dev \
  e2fsprogs adb fastboot
# repo:
mkdir -p ~/.local/bin
curl -s https://storage.googleapis.com/git-repo-downloads/repo > ~/.local/bin/repo
chmod a+x ~/.local/bin/repo
export PATH="$HOME/.local/bin:$PATH"
```

`rsync` matters: the AOSP install/dexpreopt rules call it, and a missing `rsync`
fails the build with `exit=127`. If you cannot install it on the host, run `m` inside
a builder container that has it (the repo's Dockerfile installs it).

## Step 1 — Sync AOSP

```bash
mkdir -p "$AOSP" && cd "$AOSP"
repo init -u https://android.googlesource.com/platform/manifest \
  -b android-17.0.0_r2 --git-lfs
mkdir -p .repo/local_manifests
cp "$DUODE/build/default.xml" .repo/local_manifests/default.xml
cp "$DUODE/build/remove.xml"   .repo/local_manifests/remove.xml
repo sync -c --force-sync --no-clone-bundle --no-tags -j"$(nproc)"
```

Verify the GApps APEX is a real file, not an LFS pointer (a pointer is ~132 bytes):

```bash
ls -l "$AOSP/vendor/gapps/common/proprietary/product/apex/"*.apex
# If it is tiny, run inside vendor/gapps:
#   git lfs install && git lfs pull
```

## Step 2 — Apply the repo patches

Apply in the same order as `build.sh`: trebledroid, personal, duo. `patch.sh` pushes
into relative project directories, so **run it from the AOSP root**:

```bash
cd "$AOSP"
bash "$DUODE/patch.sh" "$DUODE" trebledroid
bash "$DUODE/patch.sh" "$DUODE" personal
bash "$DUODE/patch.sh" "$DUODE" duo
```

If a group fails, stop and report the exact project/patch. Do not `git am --skip`
silently.

## Step 3 — Fix GMS for the 4.14 kernel (GApps builds only)

The Surface Duo kernel is 4.14 and has **no EROFS support**. The branch ships GMS as
`com.google.android.gmssystem.prodvic.apex`, whose payload is EROFS, so `apexd` fails:

```
apexd: Mounting failed ... fs_type: erofs ... No such device
```

The bundled GMS then never becomes a system package; the Play-updated `/data` copy is
not privileged and crashes with `INTERACT_ACROSS_USERS`.

The branch's `build.sh` tries to handle this in `unpackGmsApex`, but as written it
expects `priv-app/PrebuiltGmsCoreVic/…` while the payload contains a versioned
`priv-app/PrebuiltGmsCoreVic@CP4A…/PrebuiltGmsCoreVic.apk`, and the build image has
no usable erofs-utils.

> **Do not run `duo-de/build.sh` end-to-end on this branch** unless you fix
> `unpackGmsApex` first: `setupEnv` will abort in `unpackGmsApex` before compiling.
> Use the manual steps in this skill (they do not modify the repo's `build.sh`).

Use the verified helper instead:

```bash
bash "$DUODE/skills/duo-de-system-image-build/scripts/unpack-gms.sh" "$AOSP" "$DUODE"
```

It extracts the APK from the APEX, installs it as the privileged `DuoGmsCoreVic`
product app, removes the APEX from `PRODUCT_PACKAGES`, and verifies the APK hash.
It needs `fsck.erofs` from **erofs-utils >= 1.6**; the script prints exact build
instructions if the host has an older/missing version. Ubuntu 22.04's 1.4 cannot
extract; build 1.7.1 from source or run the helper in a newer container.

For a non-GApps (vanilla) variant (`treble_arm64_bvN-cp4a-user`), skip this step and use that lunch
target in Step 4.

## Step 4 — Build

```bash
cd "$AOSP"
source build/envsetup.sh
lunch treble_arm64_bgN-cp4a-user        # GApps; use treble_arm64_bvN-cp4a-user for vanilla

export ALLOW_MISSING_DEPENDENCIES=true
export JAVA_HOME="$AOSP/prebuilts/jdk/jdk25/linux-x86"
export ANDROID_JAVA_HOME="$JAVA_HOME"
export PATH="$JAVA_HOME/bin:$PATH"
export OUT_DIR=out
export ANDROID_BUILD_TOP="$AOSP"
export TARGET_PRODUCT=treble_arm64_bgN
export TARGET_BUILD_VARIANT=user

m -j6 systemimage
```

A fresh AOSP tree can take hours to compile. Run the build detached (or in a builder
container) and track it through a log/status file; do not poll it in the foreground.

- JDK 25 is required by the AOSP 17 `kotlinc` invocation
  (`--sun-misc-unsafe-memory-access=allow`); JDK 17/21 rejects it.
- `OUT_DIR` must be set for `gen_build_prop.py` when using the cached ninja graph
  directly.
- For a clean **product** rebuild without rebuilding all objects:
  ```bash
  m -j6 installclean
  rm -rf "$AOSP/out/target/product/tdgsi_arm64_ab/system" \
         "$AOSP/out/target/product/tdgsi_arm64_ab/system.img" \
         "$AOSP/out/target/product/tdgsi_arm64_ab/obj/PACKAGING/system_intermediates" \
         "$AOSP/out/target/product/tdgsi_arm64_ab/installed-files."*
  m -j6 systemimage
  ```
  Soong does **not** prune removed `PRODUCT_PACKAGES` from staging. If you remove a
  module (RRO, GMS APEX), delete its staging path or use `installclean`; otherwise the
  old file silently stays in the image.

Output: `$AOSP/out/target/product/tdgsi_arm64_ab/system.img`.

### Fast repack without a full `m`

The combined graph is the one that works (the kati-only graph fails on
`unknown pool name "highmem_pool"`):

```bash
rm -f "$AOSP/out/target/product/tdgsi_arm64_ab/system.img"
cd "$AOSP"
OUT_DIR=out ANDROID_BUILD_TOP="$AOSP" TARGET_PRODUCT=treble_arm64_bgN \
  TARGET_BUILD_VARIANT=user \
  prebuilts/siso/linux-x86/siso ninja \
    -f out/combined-treble_arm64_bgN.ninja --local_jobs 6 systemimage
```

If you changed a product package, run `m -j6 systemimage` instead so the install rules
and `file_list.txt` are regenerated.

## Step 5 — Verify the artifact

Use the helper, or the same checks by hand:

```bash
bash "$DUODE/skills/duo-de-system-image-build/scripts/verify-image.sh" "$AOSP" [IMAGE_PATH]
```

It checks:
- image size vs the system partition (`4,509,954,048` bytes);
- `build.prop` metadata (`ro.build.id`, `ro.build.type`, `ro.adb.secure=1`);
- SystemUI APK inside the image and its signer (`c8a2e9bc…`);
- 4.14 kernel / API 30 vendor boot invariants (`30.0.cil`, `/dev/ion` -> `ion_device`, `import /vendor/ueventd.rc`, VINTF `compatibility_matrix.5.xml`, and `com.android.virt.apex` `ext4` payload);
- the expected GMS path (`/system/product/priv-app/DuoGmsCoreVic/DuoGmsCoreVic.apk`)
  and APK hash (`36fc946e…` for the current APEX);
- absence of the unmountable `gmssystem.prodvic.apex`;
- whether a `DuoNavHandles` RRO is present.

Manual equivalents:

```bash
IMG=$AOSP/out/target/product/tdgsi_arm64_ab/system.img
stat -c '%y %s %n' "$IMG"
$AOSP/out/host/linux-x86/bin/apksigner verify --print-certs \
  "$AOSP/out/target/product/tdgsi_arm64_ab/system/system_ext/priv-app/SystemUI/SystemUI.apk" | head -5
debugfs -R "dump /system_ext/priv-app/SystemUI/SystemUI.apk /tmp/SystemUI.img.apk" "$IMG" 2>/dev/null
debugfs -R "dump /product/priv-app/DuoGmsCoreVic/DuoGmsCoreVic.apk /tmp/GMS.img.apk" "$IMG" 2>/dev/null
sha256sum /tmp/GMS.img.apk
debugfs -R "ls -p /product/apex" "$IMG" 2>/dev/null | grep -i gmssystem || echo "no GMS APEX"
```

The image must fit `4,509,954,048` bytes. The GMS fix runs about 70 MB larger than a
build that keeps the APEX; if it is over, grow the logical partition on flash
(`fastboot resize-logical-partition system <bytes>`, data-safe) or stop and report.

## Step 6 — Stage and flash

```bash
DATE=$(date +%Y%m%d)
# Release naming (matches build.sh): aosp-arm64-ab-gapps-17.0-$DATE.img
# Dev/topic naming: system-treble_arm64_bgN-$DATE-<topic>.img
OUTIMG="$DUODE/builds/aosp-arm64-ab-gapps-17.0-$DATE.img"
cp "$IMG" "$OUTIMG"
sha256sum -b "$OUTIMG" > "$OUTIMG.sha256"
```

Do not xz yet. Then ask the human for the flash mode (dirty / clean / don't flash) unless they already specified it explicitly. Dirty is the default.

> **Multi-device safety:** Always pass `-s "$S"` (the Surface Duo's serial) to every `adb` and `fastboot` command when other devices (e.g., wireless ADB) may be attached.

Pre-flight:

```bash
S=<duo-serial>
adb devices -l
adb -s "$S" reboot bootloader
fastboot devices
fastboot -s "$S" getvar unlocked          # must be yes
fastboot -s "$S" getvar current-slot      # must be a
fastboot -s "$S" reboot fastboot
fastboot -s "$S" getvar partition-size:system_a
```

- `getvar partition-size:system_a` fails in the bootloader (and requires the `_a`/`_b` slot suffix on A/B devices); run it after `reboot fastboot`.
- `fastboot flash system` automatically resizes `system_a` in `fastbootd`; if a manual resize is ever needed:
  `fastboot -s "$S" resize-logical-partition system_a <image-size-bytes>` (data-safe).
- Raw `.img` flashing prints `Invalid sparse file format at header magic`; harmless.

Dirty flash:

```bash
fastboot -s "$S" flash system "$OUTIMG"
fastboot -s "$S" reboot
```

Clean flash only after both confirmations:

```bash
fastboot -s "$S" -w
fastboot -s "$S" reboot fastboot
fastboot -s "$S" flash system "$OUTIMG"
fastboot -s "$S" reboot
```

## Step 7 — Post-flash verification

```bash
S=<serial>
adb -s "$S" wait-for-device
adb -s "$S" shell getprop sys.boot_completed          # 1
adb -s "$S" shell getprop ro.boot.slot_suffix         # _a
adb -s "$S" shell sha256sum /system/system_ext/priv-app/SystemUI/SystemUI.apk
adb -s "$S" shell 'pm list packages -s | grep "^package:com.google.android.gms$"'
adb -s "$S" shell 'dumpsys package com.google.android.gms | grep -E "codePath=|pkgFlags=|privatePkgFlags="'
adb -s "$S" logcat -d -b crash | grep -E 'Process:|FATAL' | tail
```

Expected for GApps:
- `com.google.android.gms` is a system package;
- `/data` update flags include `SYSTEM UPDATED_SYSTEM_APP PRIVILEGED`;
- the system base codePath is `/system/product/priv-app/DuoGmsCoreVic`;
- no `INTERACT_ACROSS_USERS` crash.

If the update is still non-privileged:

```bash
adb -s "$S" shell pm uninstall-system-updates com.google.android.gms
adb -s "$S" reboot
```

Then let Play Store update it again.

## Duo-specific knowledge (hard-won)

- **No EROFS on 4.14.** `/proc/filesystems` has no erofs; the GMS APEX cannot mount.
  This is why the standalone privileged APK is used. Do not "fix" it by removing the
  APK; first verify `pm list packages -s` and the package flags.
- **R8 strips inlined Shell methods in `user` builds.** A `strings SystemUI.apk`
  probe proves nothing. Check the pre-R8 merged jar:
  `out/soong/.intermediates/frameworks/base/packages/SystemUI/SystemUI/android_common/withres/SystemUI.jar`.
- **RROs are inert until enabled.** A flashed RRO shows `[ ]`; run
  `cmd overlay enable --user 0 <pkg>` (su) and restart SystemUI. RRO dimens also beat
  code everywhere; only override a resource when it should be wrong in every
  configuration. `PRODUCT_PACKAGE_OVERLAYS` was a no-op on this target; use a
  `runtime_resource_overlay`.
- **Duo fold detection.** `isLargeScreen` (`smallestScreenWidthDp >= 600`) cannot
  distinguish folded from unfolded; the half panel is 900x675 dp. Use
  `DuoPanelGeometry.mode(spec, w, h)`: `MODE_SINGLE` folded, `MODE_SPANNED` /
  `MODE_GAPLESS` both panels.
- **`wm size` override.** A `display_size_forced` setting (`settings get global
  display_size_forced`) can make an unfolded device look single-panel. Reset with
  `wm size reset` before testing fold behavior.
- **Split testing.** `am start --windowingMode 3` is not proof on this build; tasks can
  report `visible=false`. Ask the human to open a real split pair.
- **Signer.** SystemUI must be signed by `c8a2e9bc…`; verify before flashing.

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `soong_build` exit 137 | Android.bp analysis OOM | 16 GB swap, `-j6`, or cached graph |
| `kotlinc` rejects `--sun-misc-unsafe-memory-access` | Wrong JDK | `JAVA_HOME=prebuilts/jdk/jdk25/linux-x86` |
| `gen_build_prop.py` `TypeError ... NoneType` | `OUT_DIR` unset | Export `OUT_DIR=out` |
| `unknown pool name "highmem_pool"` | Wrong graph | Use `out/combined-treble_arm64_bgN.ninja` |
| `rsync: command not found` / `exit=127` | Host lacks rsync | Install `rsync`; or build in a builder container |
| `fsck.erofs: option '--extract' doesn't allow an argument` | erofs-utils 1.4 (Ubuntu 22.04) | Build erofs-utils >= 1.6 (1.7.1 source) |
| GMS APEX mount failure in `dmesg` | EROFS on 4.14 | Run the GMS helper; do not keep the APEX in `PRODUCT_PACKAGES` |
| `com.google.android.gms` has no `SYSTEM`/`PRIVILEGED` | No privileged system base | Install `DuoGmsCoreVic`; `pm uninstall-system-updates` if needed |
| Image builds but a removed package is still present | Stale staging | `m installclean` or delete `out/.../system/<path>` |
| `fastboot flash` out of space | Image > logical partition | `fastboot resize-logical-partition system <bytes>` |
| `getvar partition-size:system` fails | Asked in bootloader | `fastboot reboot fastboot` first |
| `Invalid sparse file format at header magic` | Raw image | Harmless |
| `fastboot` says bootloader locked | Real lock | Stop; do not flash |
| xz "hangs" for minutes | Publish step only; `-9` on a 4.5 GB image | Normal; wait, don't restart |

## Scripts

- `scripts/unpack-gms.sh AOSP [DUODE]` — extract the GMS APK from the EROFS APEX and
  install it as `DuoGmsCoreVic` (verified path). Idempotent.
- `scripts/build-image.sh AOSP [clean]` — lunch, export the toolchain, optionally
  `installclean`, and run `m -j6 systemimage`.
- `scripts/verify-image.sh AOSP` — size, signer, SystemUI/GMS extraction, APEX/RRO
  checks. Prints `IMAGE_OK` on success.
