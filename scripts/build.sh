#!/usr/bin/env bash
# Local build. Usage: scripts/build.sh [prg|iq|test|all] [device]
#   prg   bin/Kairos-<device>.prg (default device fr165)
#   iq    bin/Kairos.iq for every manifest device (store upload / sideload package)
#   test  build (:test) code and run it in the simulator
# Signing key, first match wins: $CIQ_KEY_FILE (DER path), $CIQ_DEV_KEY (base64 DER, also read from .env),
# otherwise a throwaway key is generated with a warning (fine for sideloading, not for store updates).
# SDK: the current SDK set by connect-iq-sdk-manager (current-sdk.cfg), or $CIQ_SDK_HOME.
set -euo pipefail
cd "$(dirname "$0")/.."

target="${1:-all}"
device="${2:-fr165}"
ciq_root="${APPDATA:+$APPDATA/Garmin/ConnectIQ}"
ciq_root="${ciq_root:-$HOME/.Garmin/ConnectIQ}"
sdk="${CIQ_SDK_HOME:-$(tr -d '\r\n' < "$ciq_root/current-sdk.cfg")}"
[[ -f "$sdk/bin/monkeybrains.jar" ]] || { echo "Connect IQ SDK not found at '$sdk'" >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

key="${CIQ_KEY_FILE:-}"
if [[ -z "$key" ]]; then
    if [[ -z "${CIQ_DEV_KEY:-}" && -f .env ]]; then
        CIQ_DEV_KEY="$(sed -n 's/^CIQ_DEV_KEY=//p' .env | tr -d '"\r\n ')"
    fi
    key="$tmp/key.der"
    if [[ -n "${CIQ_DEV_KEY:-}" ]]; then
        printf '%s' "$CIQ_DEV_KEY" | base64 -d > "$key"
    else
        echo "WARNING: no CIQ_DEV_KEY, signing with a throwaway key. Store updates need the same key every time." >&2
        openssl genrsa 4096 2>/dev/null | openssl pkcs8 -topk8 -inform PEM -outform DER -nocrypt -out "$key"
    fi
fi

monkeyc() {
    java -Xms1g -Dfile.encoding=UTF-8 -Duser.language=en -cp "$sdk/bin/monkeybrains.jar" \
        com.garmin.monkeybrains.Monkeybrains -f monkey.jungle -y "$key" -w "$@"
}

mkdir -p bin
case "$target" in
    prg)  monkeyc -r -d "$device" -o "bin/Kairos-$device.prg" ;;
    iq)   monkeyc -r -e -o bin/Kairos.iq ;;
    test)
        monkeyc --unit-test -d "$device" -o bin/test.prg
        # The simulator must be running: start it with "$sdk/bin/connectiq" (or "simulator" on Linux).
        shell="$sdk/bin/shell"
        [[ -f "$shell.exe" ]] && shell="$shell.exe"
        java -cp "$sdk/bin/monkeybrains.jar" com.garmin.monkeybrains.monkeydodeux.MonkeyDoDeux \
            -f bin/test.prg -d "$device" -s "$shell" -t | tee bin/test.log || true  # exit code is always 1; the log decides
        grep -Eq 'PASSED *\(passed=[1-9][0-9]*, *failed=0, *errors=0\)' bin/test.log ;;
    all)  "$0" prg "$device" && "$0" iq ;;
    *)    echo "unknown target: $target" >&2; exit 2 ;;
esac
