# ROBONOMICS-ESP Installer

This project is the webflasher for devices built by the Robonomics team.
It provides a browser-based installer for supported ESP firmware builds.

## Production

[flasher.cyberpunks.shop](https://flasher.cyberpunks.shop)

## Altruist firmware channels

The installer provides Stable and Testing firmware for Altruist Urban and
Insight. The selected interface language chooses the matching EN or RU
manifest. Testing firmware is intended for validation before promotion to
Stable and is marked with a warning in the installer.
Urban manifests include both ESP32-C3 and ESP32-C6 builds; Insight is ESP32-C6
only.

Legacy `*_DEV.manifest.json` Altruist URLs are kept as compatibility aliases for
the corresponding Testing manifests, but they are no longer shown in the
installer UI.

### Where the Altruist firmware comes from

The application images are not stored in this repository. The Pages workflow
(`.github/workflows/pages.yml`) runs `scripts/fetch_altruist_firmware.sh`, which
downloads them from [altruist-firmware releases](https://github.com/PinoutLimited/altruist-firmware/releases)
and stamps the manifests with the version and source commit:

- **Stable** is the latest published release.
- **Testing** is the rolling pre-release tagged `testing`, rebuilt on every
  push to `esp32-dev`.

altruist-firmware triggers a rebuild with a `repository_dispatch` event
(`altruist-firmware-published`); an hourly scheduled run catches anything
missed. Bootloader, partition table and `boot_app0` images stay in
`firmware/Altruist/` because they belong to the flash layout, not to a
firmware version.

To build the site locally with the current firmware:

```sh
scripts/fetch_altruist_firmware.sh
python3 -m http.server
```

## Device Integration Guides

- English guide: [README_ADD_DEVICE.md](./README_ADD_DEVICE.md)
- Русская инструкция: [README_ADD_DEVICE_RU.md](./README_ADD_DEVICE_RU.md)
