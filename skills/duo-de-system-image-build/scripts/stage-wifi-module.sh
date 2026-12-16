#!/bin/bash
# Stage the matched 5.4 qcacld WLAN module into the AOSP vendor/surface tree.
#
# Usage: stage-wifi-module.sh [AOSP_ROOT] [DUODE_ROOT]
#   AOSP_ROOT  default: $PWD
#   DUODE_ROOT default: the duo-de clone containing this skill
#
# The module is tracked in duo-de/prebuilts/modules/5.4.302-duo-de-5.4+/ so a
# fresh sync + patch flow is reproducible (vendor/surface cannot carry it).

set -euo pipefail

AOSP="${1:-$PWD}"
DUODE="${2:-$(cd "$(dirname "$0")/../../.." && pwd)}"
VER=5.4.302-duo-de-5.4+
EXPECTED_SHA=8e9de1bf3b2fc2fda5f117198ab59e0ed6f22bcd3b38955e2f78bbe00500800b

SRC="$DUODE/prebuilts/modules/$VER/qca_cld3_wlan.ko"
DST_DIR="$AOSP/vendor/surface/prebuilts/modules/$VER"
DST="$DST_DIR/qca_cld3_wlan.ko"

[ -f "$SRC" ] || { echo "error: missing tracked module $SRC" >&2; exit 1; }
[ -d "$AOSP/vendor/surface" ] || { echo "error: $AOSP/vendor/surface missing (apply patches / sync first)" >&2; exit 1; }

sha="$(sha256sum "$SRC" | awk '{print $1}')"
if [ "$sha" != "$EXPECTED_SHA" ]; then
    echo "error: module hash mismatch: $sha != $EXPECTED_SHA" >&2
    exit 1
fi

mkdir -p "$DST_DIR"
cp -f "$SRC" "$DST"
echo "staged $DST"
sha256sum "$DST"
