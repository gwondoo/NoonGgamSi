#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
swiftc Sources/Clock.swift Tests/main.swift -o .build/tests
.build/tests
name=NoonGgamSwi
version=${VERSION:-1.0.0}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
stage=$(mktemp -d "$PWD/.build/stage.XXXXXX")
app="$stage/$name.app"
mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.gwondoo.NoonGgamSwi</string>
<key>CFBundleExecutable</key><string>$name</string>
<key>CFBundleName</key><string>$name</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>$version</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>LSMultipleInstancesProhibited</key><true/>
<key>CFBundleLocalizations</key><array><string>ko</string><string>en</string></array>
</dict></plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
for arch in arm64 x86_64; do
    swiftc -O -target "$arch-apple-macos13.0" -import-objc-header Sources/Idle.h Sources/*.swift -o ".build/$arch"
done
lipo -create .build/arm64 .build/x86_64 -output "$app/Contents/MacOS/$name"
identity=${SIGN_IDENTITY:--}
codesign --force --options runtime --sign "$identity" "$app"
codesign --verify --strict "$app"
ln -s /Applications "$stage/Applications"
dmg=".build/$name.dmg"
hdiutil create -ov -fs HFS+ -format UDZO -volname "$name" -srcfolder "$stage" "$dmg"
if [[ "$identity" != "-" ]]; then
    codesign --timestamp --sign "$identity" "$dmg"
    xcrun notarytool submit "$dmg" --keychain-profile "${NOTARY_PROFILE:?}" --wait
    xcrun stapler staple "$dmg"
    xcrun stapler validate "$dmg"
fi
hdiutil verify "$dmg"
(cd .build && shasum -a 256 "$name.dmg" > "$name.dmg.sha256")
