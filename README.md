# Kairos

Free, open-source Connect IQ watch face. Built first for the Forerunner 165, then current Forerunner, fēnix/epix, Venu, vívoactive, Enduro and Instinct models (including the 2-color MIP Instinct screens).

"Kairos" is a working name.

## Features

- **Six configurable slots** around the time (top, above time, three tiles below, bottom). Each one can show any of:
  - date, battery %, battery days left
  - steps, heart rate, Body Battery, stress, calories, floors, intensity minutes (week)
  - distance, altitude, weather and temperature, next sunrise or sunset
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
  - Weather comes from `Toybox.Weather`, with no web requests.
  - Sunrise and sunset are computed on the watch from the last known position.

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

### Secrets for the GitHub Actions pipeline (planned)

Add these under *Settings → Secrets and variables → Actions*:

| Secret | Value |
|---|---|
| `GARMIN_USERNAME` | Garmin account email (no two-step verification) |
| `GARMIN_PASSWORD` | its password |
| `CIQ_DEV_KEY` | base64 of the DER developer key |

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
  - Positioning: sunrise and sunset.
  - SensorHistory: Body Battery, stress, altitude.
  - ComplicationSubscriber: opening complications.
- [ ] Tested in the simulator on each screen family, including always-on (*File → View Screen Heat Map*) and on-watch settings.
- [ ] Unit tests pass (`scripts/build.sh test fr165`).
- [ ] Support link points to this repository's issues.

## License

[MIT](LICENSE)
