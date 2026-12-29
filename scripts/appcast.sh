#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/sparkle.sh
version=${1:?Expected stable version}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
dir=$(mktemp -d "$PWD/.build/feed.XXXXXX")
cp .build/NoonGgamSwi.dmg "$dir/"
if [[ -f "notes/$version.html" ]]; then
    cp "notes/$version.html" "$dir/NoonGgamSwi.html"
fi
args=(--maximum-deltas 0 --embed-release-notes --download-url-prefix "https://github.com/gwondoo/NoonGgamSwi/releases/download/v$version/" "$dir")
if [[ -n "${GITHUB_ACTIONS:-}" ]]; then
    printf '%s' "${SPARKLE_PRIVATE_KEY:?}" | env -u SPARKLE_PRIVATE_KEY "$sparkle/bin/generate_appcast" --ed-key-file - "${args[@]}"
else
    "$sparkle/bin/generate_appcast" --account com.gwondoo.NoonGgamSwi "${args[@]}"
fi
grep -q "sparkle:version>$version<" "$dir/appcast.xml"
grep -q 'sparkle:edSignature=' "$dir/appcast.xml"
cp "$dir/appcast.xml" .build/appcast.xml
unset SPARKLE_PRIVATE_KEY
swift scripts/verify-feed.swift .build .build/ReleaseInfo.plist
