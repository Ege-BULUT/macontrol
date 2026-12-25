#!/bin/bash
# Signs the Windows zip with the key that signs the Mac app, into <zip>.sig beside it. mctl.exe installs an update only
# with this signature (Sources/Safety/Windows/AppReplacement+Windows.swift).
#
#   scripts/sign-windows.sh dist/mctl-<version>-windows-x86_64.zip
set -euo pipefail
ZIP="$1"
cd "$(dirname "$0")/.."
CONFIG="$HOME/.config/macontrol"
. "$CONFIG/signing.env"
export MACONTROL_SIGNING_PASSWORD="${MACONTROL_SIGNING_PASSWORD:?not in signing.env}"
# The key goes from one openssl to the other and never to a file.
openssl dgst -sha256 -sign <(openssl pkcs12 -in "$CONFIG/macontrol-signing.p12" -nocerts -nodes -passin env:MACONTROL_SIGNING_PASSWORD 2>/dev/null) -out "$ZIP.sig" "$ZIP"
# With the public half that mctl.exe carries, so a zip that no mctl.exe would take is noticed here.
KEY="$(sed -n 's/.*static let key = Data(base64Encoded: "\(.*\)")!/\1/p' "Sources/Safety/Windows/AppReplacement+Windows.swift" | base64 -d | xxd -p | tr -d '\n' | tr a-f A-F)"
CERTIFICATE="$(openssl pkcs12 -in "$CONFIG/macontrol-signing.p12" -nokeys -clcerts -passin env:MACONTROL_SIGNING_PASSWORD 2>/dev/null)"
[ "$(openssl x509 -noout -modulus <<< "$CERTIFICATE")" = "Modulus=$KEY" ] || { echo "mctl.exe carries another key" >&2; exit 1; }
openssl dgst -sha256 -verify <(openssl x509 -pubkey -noout <<< "$CERTIFICATE") -signature "$ZIP.sig" "$ZIP"
