# Kuu Documentation

Kuu (formerly Duo-DE) is the rebranded Surface Duo Android 17 ROM, merged into the `dev-17` branch. The GitHub repository is `draumaz/kuu` (renamed from `draumaz/duo-de`); live workspace paths use `kuu` (legacy `duo-de` names remain in historical notes, patch contents, and upstream `Archfx/duo-de` references).

## Releases
- `releases/RELEASE_v2026.12.07.md` — initial AOSP 17 release notes.
- `releases/RELEASE_v2026.12.09.md` — release notes.
- `releases/RELEASE_v2026.12.13.md` — release notes.
- `releases/RELEASE_v2026.12.18.md` — current release notes, including the
  Kuu rebrand, nested multi-split, hinge/posture updates, auto-split, app-handle
  removal, and updated 5.4 kernel boot image.
- `releases/RELEASE_v2026.12.15.md` — previous release notes, including the
  5.4 kernel packaging / first-boot auto-install flow and artifact hashes.

## Kernel port
- `kernel-port/PROMPT.md` — starter brief for a fresh, context-less session:
  the short read order (targeted sections only), environment/build-device
  constraints, and the project's working rules.
- `kernel-port/HANDOFF.md` — canonical current reference for the Surface Duo 1
  Linux 5.4.302 port: hard safety rules, workspace/build/flash recipes,
  **§1.1 5.4 kernel packaging & first-boot auto-install**, verified state,
  completed kernel/ROM fixes, debug recipes, and next steps.
- `kernel-port/PORT_HISTORY.md` — sanitized chronological porting log with
  earlier milestones and dead ends (`KERNEL_UPGRADE_HANDOFF.md`).

The older `DEEPSEEK_HANDOFF.md` brief was a shorter summary with stale
remaining-work lists; its useful content is folded into `HANDOFF.md`, so it is
not tracked separately.

## Sanitization
Tracked copies generally replace private details:
- device serial → `<serial>` (exception: the operator starter brief
  `kernel-port/PROMPT.md` records the wired Duo serial intentionally so a
  fresh session never touches other connected devices)
- workstation absolute paths → `<workspace>` (except the copy-paste build
  command in `kernel-port/PROMPT.md`)
- personal Wi-Fi SSID / IP → `<wifi-ssid>` / `<device-ip>`

Raw local handoff files in the workspace root may contain private details and
are intentionally untracked; sanitize before committing updates.

## Related tracked docs
- `prebuilts/boot/5.4/README.md` — tracked 5.4 boot image and packaging chain.
- `skills/duo-de-system-image-build/SKILL.md` — AOSP 17 build/verify/flash/publish
  workflow, including staging the WLAN module and boot image.
