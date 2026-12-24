#!/bin/bash
# Builds the Android app, signs it with the release key and puts it in dist/ with its SHA-256.
#
#   scripts/release-apk.sh
#
# The key is ~/.config/macontrol/android-signing.p12, its password is in android-signing.env beside it. The first
# run makes both. Android installs an update only when it is signed with the same key as the app on the phone, so a
# lost key means that everyone has to uninstall first: back both files up (docs/RELEASING.md).
# Needs: a JDK (keytool) and the Android SDK, in ANDROID_HOME or ~/Library/Android/sdk.
set -euo pipefail
cd "$(dirname "$0")/.."
CONFIG="$HOME/.config/macontrol"
KEY="$CONFIG/android-signing.p12"
SECRET="$CONFIG/android-signing.env"
SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
APKSIGNER="$(ls -d "$SDK"/build-tools/*/apksigner | sort -V | tail -1)"

if [ ! -f "$KEY" ]; then
    [ ! -f "$SECRET" ] || { echo "$SECRET is there, but $KEY is not. Restore it from your backup" >&2; exit 1; }
    umask 077
    mkdir -p "$CONFIG"
    echo "ANDROID_SIGNING_PASSWORD=$(openssl rand -hex 24)" > "$SECRET"
    . "$SECRET"
    export ANDROID_SIGNING_PASSWORD
    keytool -genkeypair -keystore "$KEY" -storetype PKCS12 -storepass:env ANDROID_SIGNING_PASSWORD \
        -alias macontrol -keyalg RSA -keysize 4096 -validity 10950 -dname "CN=macontrol"
    echo "made a new release key. Back up $KEY and $SECRET" >&2
fi
. "$SECRET"
export ANDROID_SIGNING_PASSWORD

(cd android && ./gradlew --console=plain -q clean :app:testDebugUnitTest :app:assembleRelease)
VERSION="$(sed -n 's/.*versionName = "\(.*\)"/\1/p' android/app/build.gradle.kts)"
APK="dist/macontrol-android-$VERSION.apk"
mkdir -p dist
"$APKSIGNER" sign --ks "$KEY" --ks-key-alias macontrol --ks-pass env:ANDROID_SIGNING_PASSWORD \
    --out "$APK" android/app/build/outputs/apk/release/app-release-unsigned.apk
/bin/rm -f "$APK.idsig"
"$APKSIGNER" verify --print-certs "$APK" | grep "SHA-256"
(cd dist && shasum -a 256 "$(basename "$APK")" | tee "$(basename "$APK").sha256")
