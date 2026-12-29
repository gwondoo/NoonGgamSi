#!/bin/bash
set -euo pipefail
: "${P12_BASE64:?}" "${P12_PASSWORD:?}" "${APPLE_ID:?}" "${TEAM_ID:?}" "${APP_PASSWORD:?}" "${VERSION:?}"
dir=$(mktemp -d "${RUNNER_TEMP:?}/sign.XXXXXX")
kc="$dir/sign.keychain-db"
pass=$(openssl rand -hex 32)
security create-keychain -p "$pass" "$kc"
trap 'security delete-keychain "$kc"; rm -f "$dir/cert.p12"' EXIT
security unlock-keychain -p "$pass" "$kc"
security set-keychain-settings -lut 3600 "$kc"
printf %s "$P12_BASE64" | base64 -D > "$dir/cert.p12"
security import "$dir/cert.p12" -k "$kc" -P "$P12_PASSWORD" -T /usr/bin/codesign
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$pass" "$kc" >/dev/null
security list-keychains -d user -s "$kc" "$HOME/Library/Keychains/login.keychain-db"
identity=$(security find-identity -v -p codesigning "$kc" | awk -v team="($TEAM_ID)" '/Developer ID Application:/ && index($0,team) {print $2; exit}')
[[ "$identity" =~ ^[A-Fa-f0-9]{40}$ ]]
xcrun notarytool store-credentials ngs --apple-id "$APPLE_ID" --team-id "$TEAM_ID" --password "$APP_PASSWORD"
unset P12_BASE64 P12_PASSWORD APP_PASSWORD
SIGN_IDENTITY="$identity" NOTARY_PROFILE=ngs bash scripts/build.sh
