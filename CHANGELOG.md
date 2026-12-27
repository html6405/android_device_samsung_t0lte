# Galaxy Note II LTE (GT-N7105) — LineageOS 21

## 2026-12-26

[Release](https://github.com/html6405/android_device_samsung_t0lte/releases/tag/21.0-20261226-t0lte) · [ROM](https://github.com/html6405/android_device_samsung_t0lte/releases/download/21.0-20261226-t0lte/21.0-20261226-HTML6405-t0lte.zip) · [SHA-256](https://github.com/html6405/android_device_samsung_t0lte/releases/download/21.0-20261226-t0lte/21.0-20261226-HTML6405-t0lte.zip.sha256)

LineageOS 21 (Android 14) for the Samsung Galaxy Note II LTE **GT-N7105**, build `eng.html64.20261226.144957`. Android security patch level: **2024-08-05**. Other t0lte variants were not tested.

### Changes since December 15

- Adjusted the analog dock call path to use the phone microphone. The audio HAL saves the secondary microphone controls and restores them on route changes. Dock headphones and volume steps worked during a call. Microphone gain was not measured.
- Moved legacy LTE modem startup and APN setup to the shared Exynos4 Qualcomm implementation. Bluetooth calls use the shared narrowband SCO setting.
- The system updater now links to this device’s GitHub releases and issue tracker.
- The ROM advertises restricted microG signing information support for compatible installers.

### Tested on GT-N7105

- LTE data, SMS in both directions, earpiece, speaker, Bluetooth earbuds during a second call and analog dock audio. LTE returned after the call.
- With SELinux Enforcing, the Wi-Fi sleep switch disabled Wi-Fi on screen off and re-enabled it on wake. Two Wi-Fi metadata denials remain in this package.
- microG self-check and app installation from the original Play Store passed after manual restoration.

### Before installing

Back up your data, including internal storage. This is the standard **1536 MiB SYSTEM** package. It does not repartition the device. The test phone had a 2 GiB SYSTEM partition. After flashing, we expanded the filesystem to use that space and restored the add-on manually before booting Android.

**Do not rely on automatic microG, Play Store or Magisk preservation.** These apps are not bundled. The tested microG + Play Store combination does not fit the free space in the stock 1536 MiB image. If you depend on it, plan a compatible recovery restore before updating. A fresh-install ZIP can reject existing app data.

An extended unplugged sleep test with SIM and a fresh outdoor GPS fix remain unverified on this build. A call may switch to 2G depending on network availability. This release does not add VoLTE.

## 2026-12-15

[Previous release](https://github.com/html6405/android_device_samsung_t0lte/releases/tag/21.0-20261215-t0lte)

- Enabled access to app-owned OBB directories and manual selection of analog dock audio during calls.
- Configured 1 GiB zRAM, shared MTP support and optional Wi-Fi sleep control.
- Verified that an existing adopted microSD volume mounted after the update.
