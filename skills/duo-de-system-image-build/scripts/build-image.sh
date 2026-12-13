#!/bin/bash
# Build the Duo-DE system image.
#
# Usage: build-image.sh [AOSP_ROOT] [clean|installclean]
#   AOSP_ROOT  default: $PWD
#   clean      run 'm installclean' and wipe the product staging/image first
#
# Environment overrides: LUNCH (default treble_arm64_bgN-cp4a-user), JOBS (default 6).

set -euo pipefail

AOSP="${1:-$PWD}"
MODE="${2:-}"

[ -f "$AOSP/build/envsetup.sh" ] || { echo "error: $AOSP is not an AOSP root" >&2; exit 1; }

if ! command -v rsync >/dev/null 2>&1; then
    echo "warning: rsync not found; AOSP install/dexpreopt rules may fail with exit=127." >&2
    echo "         Install rsync or run this build in a builder container that has it." >&2
fi

cd "$AOSP"
source build/envsetup.sh
lunch "${LUNCH:-treble_arm64_bgN-cp4a-user}"

JDK="$AOSP/prebuilts/jdk/jdk25/linux-x86"
[ -x "$JDK/bin/javac" ] || { echo "error: JDK 25 missing at $JDK" >&2; exit 1; }
export JAVA_HOME="$JDK"
export ANDROID_JAVA_HOME="$JDK"
export PATH="$JDK/bin:$PATH"
export ALLOW_MISSING_DEPENDENCIES=true
export OUT_DIR=out
export ANDROID_BUILD_TOP="$AOSP"
export TARGET_PRODUCT=treble_arm64_bgN
export TARGET_BUILD_VARIANT=user

if [ "$MODE" = "clean" ] || [ "$MODE" = "installclean" ]; then
    m -j"${JOBS:-6}" installclean
    rm -rf "$AOSP/out/target/product/tdgsi_arm64_ab/system" \
           "$AOSP/out/target/product/tdgsi_arm64_ab/system.img" \
           "$AOSP/out/target/product/tdgsi_arm64_ab/obj/PACKAGING/system_intermediates" \
           "$AOSP/out/target/product/tdgsi_arm64_ab/installed-files."*
fi

m -j"${JOBS:-6}" systemimage

IMG="$AOSP/out/target/product/tdgsi_arm64_ab/system.img"
stat -c '%y %s %n' "$IMG"
