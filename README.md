<p align="center"><img src="docs/icon.png" width="128" alt="Drift icon"></p>

<h1 align="center">Drift</h1>

<p align="center">
  Change your iPhone's GPS location <b>on the iPhone itself</b>, with no jailbreak, no cable and no subscription.<br>
  <a href="https://github.com/Leo3ing/drift/releases/latest"><b>⬇ Download</b></a> ·
  <a href="docs/INSTALL.md">Install guide</a> ·
  <a href="README.de.md">Deutsch</a>
</p>

---

## Features

- 🌍 **One-tap teleport**: search any place, tap a city chip or drag the pin
- ✈️ **City quick picks**: Dubai, Paris, New York, Tokyo, Bali, London, Miami, Monaco, …
- 🕹️ **Joystick**: walk, run, cycle or drive (5–50 km/h)
- ⭐ **Favorites** for your go-to spots
- 🛑 **Stop button**: get your real GPS back instantly
- 📶 **Works on mobile data** with a guided Airplane-Mode handoff
- 🧭 **Setup assistant** on first launch
- 🌙 Dark, glassy design

## Requirements

| | |
|---|---|
| iPhone | iOS **17.4 or newer** (tested on iOS 26) |
| Computer | Windows PC, needed **once** to install (and every 7 days with a free Apple ID) |
| Apple ID | A free Apple ID that can be used for development (see [FAQ](docs/INSTALL.md#faq)) |
| On the iPhone | [LocalDevVPN](https://apps.apple.com/app/id6755608044) (free, App Store), Developer Mode |
| App language | German (English UI planned) |

## Quick install (Windows)

1. Download **`Drift-Installer.zip`** from the [latest release](https://github.com/Leo3ing/drift/releases/latest) and unzip it.
2. Double-click **`Install Drift.bat`**. It checks the Apple driver, installs [iloader](https://iloader.app) if needed and downloads the latest `Drift.ipa`.
3. In iloader: sign in → **Import IPA** → choose `Drift.ipa`.
4. Open Drift on your iPhone and follow the setup assistant.

Full step-by-step guide: **[docs/INSTALL.md](docs/INSTALL.md)**

## How it works

iOS has a built-in developer feature for simulating locations (the same one Xcode uses).
Drift talks to it **on the device** through a local loopback VPN (LocalDevVPN) and a pairing
record for your own iPhone, using the open-source [idevice](https://github.com/jkcoxson/idevice) library.
Nothing is sent to any server. Your pairing record stays on your iPhone.

## Building

Every push to `main` builds an unsigned IPA on GitHub Actions (macOS runner), see
[`.github/workflows/build-ipa.yml`](.github/workflows/build-ipa.yml). To publish a release, push a commit whose
message starts with `release:` or run the workflow manually with *publish_release*.

## Disclaimer

Apps and games can detect simulated locations and may ban accounts that use them. Use Drift
responsibly and at your own risk. Respect the terms of the apps you use.

## License & credits

Drift is a modified fork of [Waypoint](https://github.com/ykondury/WaypointApp) and, like the original,
is licensed under the **GNU AGPL-3.0** (see [LICENSE](LICENSE)). Device communication by
[idevice](https://github.com/jkcoxson/idevice). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
