# Kairos

Free, open-source Connect IQ watch face. Built first for the Forerunner 165, then current Forerunner, fēnix/epix, Venu, vívoactive, Enduro and Instinct models (including the 2-color MIP Instinct screens). Instinct Crossover models are excluded: their physical hands cover the centered time.

"Kairos" is a working name.

## Features

- **Six configurable slots** around the time (top, above time, three tiles below, bottom). Each one can show any of:
  - date, battery %, battery days left
  - steps, heart rate, Body Battery, stress, calories, floors, intensity minutes (week)
  - distance, altitude, weather and temperature, next sunrise or sunset
  - today's high/low, chance of precipitation, UV index
  - notifications
- **Goal ring** on the bezel: steps, battery, Body Battery, intensity minutes or floors.
- **Status icons**: Bluetooth (dimmed when disconnected), Do Not Disturb, alarm.
- **Themes**:
  - Liquid glass (dark, default): glass-style tiles on AMOLED; MIP and Instinct screens fall back to the plain dark look.
  - Midnight, Ember, Moss, Sand, Paper.
  - Custom accent color as `RRGGBB`.
- **Display and units**:
  - 12/24 h from the watch settings.
  - Date in the watch language.
  - Units: watch setting, metric or imperial.
  - Large-text option, also enabled automatically when the watch's enhanced-readability mode is on.
  - Long values step down to a smaller font instead of overflowing.
- **Settings**: from the phone (Connect IQ app) and from the watch (*Watch face → Customize*).
- **Complications** (API 4.2+ touch watches): touch and hold a slot to open the matching native complication.
- **Always-on**:
  - AMOLED: low-power layout with only a dim time and an optional date. It measures 2.9% lit pixels on the fr165 against the 10% burn-in limit, and shifts position every minute.
  - MIP: optional seconds through `onPartialUpdate`, limited to a small region with `setClip`. They stop cleanly when the power budget is exceeded.
- **Battery**:
  - Values are computed once per minute (heart rate every refresh).
  - Icons are vector drawings, so there are no bitmaps.
  - Weather comes from `Toybox.Weather` by default, with no web requests.
  - Sunrise and sunset are computed on the watch from the last known position.

## Weather source

- **Garmin weather** (default): what the watch already receives through Garmin Connect. No extra permission, no extra battery cost.
- **Open-Meteo** (setting, off by default): [open-meteo.com](https://open-meteo.com), free, no API key.
  - Uses high-resolution national models where they exist, e.g. Météo-France AROME (~1.3 km) in France.
  - Fetched in the background every 30 min through the phone. The position is rounded to 0.01° (~1 km) before it is sent.
  - Data older than 3 h, or no phone connection, falls back to Garmin weather.
  - Needs a position the watch already has (GPS activity or Garmin weather); until then it stays on Garmin weather.

## Build locally

Requirements:
- Java 17 or later
- [connect-iq-sdk-manager-cli](https://github.com/lindell/connect-iq-sdk-manager-cli) v0.8.4
- A Garmin account **without two-step verification** (the CLI cannot log in with it)

```bash
connect-iq-sdk-manager agreement accept --agreement-hash=CC737BBBA104D7740D5BBCF27D0F6382
GARMIN_USERNAME=... GARMIN_PASSWORD=... connect-iq-sdk-manager login
connect-iq-sdk-manager sdk set 9.3.0
connect-iq-sdk-manager device download --manifest=manifest.xml --include-fonts

scripts/build.sh prg fr165   # bin/Kairos-fr165.prg (sideload)
scripts/build.sh iq          # bin/Kairos.iq (all devices, store upload)
scripts/build.sh test fr165  # unit tests; start the simulator first ("connectiq")
```

Signing key, first match wins:
1. `CIQ_KEY_FILE`: path to a DER key.
2. `CIQ_DEV_KEY`: base64 DER, from the environment or the gitignored `.env`.
3. Otherwise a throwaway key is generated with a warning.

Store updates must be signed with the same key every time, so keep `CIQ_DEV_KEY` safe.

Generate a key:

```bash
openssl genrsa 4096 | openssl pkcs8 -topk8 -inform PEM -outform DER -nocrypt -out developer_key.der
base64 -w0 developer_key.der   # value for CIQ_DEV_KEY
```

## GitHub Actions

[`.github/workflows/build.yml`](.github/workflows/build.yml) runs on push to `main`, pull requests, `v*` tags, manual trigger and weekly (to catch Garmin login or SDK agreement changes).

- `build`: installs SDK and device files with the pinned SDK manager, builds `Kairos-fr165.prg` and `Kairos.iq`, uploads them as the `kairos` artifact. Skipped with a notice when the Garmin secrets are not set (builds then stay local); a `v*` tag without them fails.
- `test`: runs the unit tests in the simulator inside a pinned [connectiq-tester](https://github.com/matco/connectiq-tester) image. Needs no secrets.
- `release`: on `v*` tags, attaches both files to a GitHub Release.

Secrets, under *Settings → Secrets and variables → Actions* (or `gh secret set -f .env` from a filled `.env`):

| Secret | Value |
|---|---|
| `GARMIN_USERNAME` | Garmin account email (no two-step verification) |
| `GARMIN_PASSWORD` | its password |
| `CIQ_DEV_KEY` | base64 of the DER developer key |

## Download builds from a phone

- Latest build: GitHub app or browser → repository → *Actions* → *build* → latest green run → *Artifacts* → `kairos` (a zip with the `.prg` and `.iq`). Artifacts need a signed-in browser session.
- Releases: push a tag such as `v0.1.0`; the files then appear under *Releases* without unzipping.

## Install on the watch

### Android (sideload over USB-OTG)

1. Connect the watch to the phone with a USB-OTG adapter and the charging cable.
2. Open the watch storage with a file manager that supports MTP devices.
3. Copy `Kairos-fr165.prg` into `GARMIN/APPS/`.
4. Unplug the watch, then pick the face under *Watch face*.

A sideloaded face cannot be configured from the phone app; use *Watch face → Customize* on the watch instead.

### iPhone (beta app)

iOS cannot sideload, so install through Garmin's beta channel:

1. On [apps.garmin.com](https://apps.garmin.com/developer/), sign in with the Garmin account paired to the watch and open the developer dashboard.
2. Choose *Upload a beta app* and upload `bin/Kairos.iq`.
3. In the **Connect IQ Store** app on the iPhone, open *My Device* (or search the app name) and install it. Beta apps are visible only to that account.

## Store publishing checklist

- [ ] App name free on the store, without "Garmin" in the name or icon.
- [ ] `bin/Kairos.iq` built with `-e -r` and signed with the permanent `CIQ_DEV_KEY`.
- [ ] Version number raised on every upload.
- [ ] Screenshots: at least one round AMOLED, one MIP and one Instinct, in light and dark themes.
- [ ] Description lists the permissions and why they are needed:
  - Positioning: sunrise and sunset, Open-Meteo location.
  - SensorHistory: Body Battery, stress, altitude.
  - ComplicationSubscriber: opening complications.
  - Background, Communications: optional Open-Meteo weather, off by default.
- [ ] Tested in the simulator on each screen family, including always-on (*File → View Screen Heat Map*) and on-watch settings.
- [ ] Unit tests pass (`scripts/build.sh test fr165`).
- [ ] Support link points to this repository's issues.

## Notices

- This is an independent project, not affiliated with or endorsed by Garmin. Garmin, Connect IQ, Forerunner, fēnix and the other product names are trademarks of Garmin Ltd. or its subsidiaries.
- Optional weather data by [Open-Meteo.com](https://open-meteo.com/), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Its free API is for non-commercial use.

## License

[MIT](LICENSE)
