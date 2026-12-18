<p align="center">
  <img src="images/kuu-logo.png" alt="Kuu logo" width="140">
</p>

# Kuu

Kuu is a custom Android 17 ROM for the **original Microsoft Surface Duo (Surface Duo 1)**. It is built from AOSP as a GSI and tuned specifically for the Duo's dual screens, hinge, and hardware, with a native Linux 5.4 kernel.

> [!WARNING]
> Kuu supports **Surface Duo 1 only**. Do not flash it on Surface Duo 2 or any other device.

## Highlights

- Android 17 with Google apps
- Dual-screen workspace with posture-aware rotation, taskbar, split screen, nested multi-split panes, and floating windows
- Native Linux 5.4.302 kernel port with ongoing fixes for display, camera, audio, power, charging, and connectivity hardware
- Signed release images with over-the-air updates

## Download and install

Release images are available on the [Releases](https://github.com/draumaz/kuu/releases) page.

1. Download the latest `system` image and verify its SHA-256 checksum.
2. Back up your data and read the matching release notes before flashing.
3. Reboot to fastbootd and confirm the device is in userspace fastboot:

   ```bash
   adb -s <serial> reboot fastboot
   fastboot -s <serial> getvar is-userspace
   ```

4. Decompress the image if needed, then flash `system` and reboot:

   ```bash
   fastboot -s <serial> flash system aosp-arm64-ab-gapps-17.0-<release>.img
   fastboot -s <serial> reboot
   ```

Flashing `system` normally preserves your data. Current images bundle the matching 5.4 boot image and install it automatically on first boot. Do not flash `dtbo`, and do not wipe data unless you explicitly intend to perform a clean flash.

For full flash, recovery, kernel, and troubleshooting instructions, see the [documentation](docs/README.md).

## Documentation

- [Documentation index](docs/README.md)
- [Release notes](docs/releases/)
- [Surface Duo 1 Linux 5.4 kernel port handoff](docs/kernel-port/HANDOFF.md)
- [Kernel port history](docs/kernel-port/PORT_HISTORY.md)
- [Build workflow](skills/duo-de-system-image-build/SKILL.md)

## Contributing and issues

Please report bugs with a clear description, steps to reproduce, and logs or screenshots where possible using [Issues](https://github.com/draumaz/kuu/issues).

## Credits and license

Kuu is built on AOSP and the work of the Treble/TrebleDroid community, including phhusson, ponces, and thai-ng, as well as contributions from the former Duo-DE project and Kuu contributors. See the repository history for full attribution.

Kuu is licensed under the [Apache License 2.0](LICENSE.txt). Bundled third-party components remain under their respective licenses.

## Disclaimer

This ROM is provided **as is**, without warranty of any kind. Flashing custom software is done **at your own risk**; the authors are not responsible for device damage, data loss, or other issues resulting from its use. Back up your data before proceeding.
