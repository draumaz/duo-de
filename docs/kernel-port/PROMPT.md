# Starting a fresh Kuu session

Kuu is an Android 17 GSI ROM + Linux 5.4 kernel port for the **Surface Duo 1**
(Surface Duo 2 / other devices are unsupported). This workspace has the patch
repo at `kuu/`, the AOSP tree at `aosp/`, and the kernel tree at
`kernel_sm8150_54/` (see `HANDOFF.md` §1 for live paths and build machines).

## 1. Read these first (in order)

1. **`docs/kernel-port/HANDOFF.md`** — canonical current state. Read:
   - **§0 Hard Rules / Safety** (do not skip),
   - **§1 / §1.1** workspace paths, build recipes, 5.4 kernel packaging and
     first-boot auto-install,
   - the **"Kuu ... system image" bullets under "Key paths"** for the latest
     built/flashed image, hashes and verified behaviour,
   - **§5 ROM commits** for recent patches/commits,
   - **§11 Suggested Next Action** for what was pending at last update.
2. **`skills/duo-de-system-image-build/SKILL.md`** — the exact build, verify,
   flash, patch-export and publish workflow (use its helper scripts, not
   `kuu/build.sh` end-to-end).
3. **`docs/kernel-port/PORT_HISTORY.md`** — chronological history and dead
   ends; read the **latest § only** for overview, older sections only when
   chasing a specific subsystem's history.
4. **`docs/README.md`** and `docs/releases/` — doc index and published
   release notes.

## 2. How to read the docs effectively

- The docs are continuously appended. **Recency wins**: the top of
  `HANDOFF.md` "Key paths" image list and the newest entries in §5, plus the
  last section of `PORT_HISTORY.md`, describe current state; older sections
  (e.g. §2 "final state 2026-12-15", old release image bullets) are historical.
- Always cross-check the real tree and device before trusting a note:
  ```bash
  git -C kuu log --oneline -8
  git -C aosp/frameworks/base log --oneline -5
  git -C aosp/packages/apps/Launcher3 log --oneline -5
  ls -lat kuu/patches/duo/platform_frameworks_base/ | head
  ```
  Check whether the latest patch is actually in the image on the device
  (image in `kuu/builds/`, or a local `aosp/out/target/product/.../system.img`
  flash that may not have been exported yet).
- `HANDOFF.md` has hard safety rules and proven recipes; `SKILL.md` has the
  non-negotiable build/flash/publish rules. Treat both as authoritative.

## 3. Working rules (non-negotiable)

- **Always pass `-s <serial>`** to every `adb`/`fastboot` command. Other
  devices (Pixel 9, watch, another adb device) are connected; get the Duo's
  serial first and never touch the others.
- **Boot images**: prefer non-destructive `fastboot -s <serial> boot` for
  kernel tests; persistent installs use **fastbootd** (`adb -s ... reboot
  fastboot` → `fastboot -s ... flash ...`). Bootloader-mode
  `fastboot flash boot_a` fails/wedges. **Never flash `dtbo`, never
  `fastboot -w` / erase userdata** unless explicitly requested and confirmed.
- **Verify before flashing**: run
  `skills/duo-de-system-image-build/scripts/verify-image.sh <aosp>` and confirm
  `IMAGE_OK`. Dirty-flash `system` only; `/data` is preserved.
- **Never push to `upstream`** (`Archfx/duo-de`); push only `origin`
  (`draumaz/kuu`).
- **Never `git add -A`/`commit -a` in `aosp/`**: the tree intentionally has
  trimmed `tests/`; stage only the files you changed.
- Do not run `kuu/build.sh` end-to-end (GMS unpack step is stale); use the
  `SKILL.md` helper scripts with `--local_jobs 4` / `-j4` and `nice`.
- No `xz` during the dev loop; compress only at publish time after device
  verification.

## 4. How to do a fix end-to-end

1. **Investigate read-only first on the live device**: `adb -s <serial>
   shell dumpsys ...`, `logcat -d`, `screencap`/`screenrecord`, pull
   screenshots; confirm reproduction and find the root cause in the relevant
   AOSP project (`frameworks/base` Shell/SystemUI/WM, Launcher3, etc.) or the
   kernel. Check existing Duo patches under `kuu/patches/duo/` so you extend
   rather than duplicate.
2. **Edit in the AOSP/kernel tree**, keeping changes minimal and gated to
   Duo/feature where appropriate. Build incrementally (`build-image.sh <aosp>
   fast` for system image, or the kernel `make` recipe in `HANDOFF.md` §1).
3. **Verify on hardware** after flashing: confirm the fix and relevant
   regressions with `dumpsys`, logs, screenshots or recordings. Don't claim
   verified unless you actually saw it on the device.
4. **Export and commit**:
   - Kernel/ROM changes: commit in the AOSP project, export a git-format patch
     to `kuu/patches/duo/<project>/NNNN-<slug>.patch` (check the highest number
     first; use `patch.sh`/the skill's export loop conventions).
   - `kuu` repo commit message summarizes each patch and any image/hash;
     commit AOSP and `kuu` separately unless one change spans both (normally
     the patch file + docs live in `kuu`).
5. **Record it in the docs**: add/update the image/commit bullet in
   `HANDOFF.md` "Key paths" (plus §5 for the `kuu` commit), append a section to
   `PORT_HISTORY.md` for milestones, update `_Last updated_`, and state
   pending verification honestly. If you built an image, copy it to
   `kuu/builds/` with a `.sha256` and record the hash.
6. **Push `dev-17` to `origin`** (never `upstream`); leave the device in a
   sane state (restore rotation/settings/home if you changed them).

## 5. Useful facts

- Duo 1 kernel: `5.4.302-kuu-5.4+`, branch `duo-5.4`; boot image is bundled in
  `system.img` and auto-installed to `boot_a` on first boot (see HANDOFF
  §1.1). Update `prebuilts/boot/5.4/boot.img`, `EXPECTED_SHA` in
  `stage-boot-image.sh`, `EXPECTED_BOOT` in `verify-image.sh`, and docs when
  changing the kernel.
- Duo nested multi-split is gated by `persist.sys.phh.duo.multisplit=1`; debug
  command `wm shell splitscreen moveToDuoPane <taskId> <basePosition>
  [extraFirst]`.
- Local scratch/outputs often live in `/tmp/opencode/`; AOSP build output is
  `aosp/out/target/product/tdgsi_arm64_ab/system.img`.
- Keep user-facing text/screenshots sanitized in tracked docs (`<serial>`,
  `<workspace>`, `<wifi-ssid>`).
