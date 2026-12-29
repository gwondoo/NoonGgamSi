#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/sparkle.sh
mkdir -p .build
swiftc Sources/Clock.swift Tests/main.swift -o .build/tests
.build/tests
name=NoonGgamSi
version=${VERSION:-1.3.1}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
release=${RELEASE_VERSION:-$version}
build=$version
if [[ "$release" != "$version" ]]; then
    [[ "${release%%-*}" == "$version" && "${release#*-}" =~ ^(beta|rc)\.([1-9][0-9]?)$ ]]
    suffix=b
    if [[ "$release" == *-rc.* ]]; then suffix=fc; fi
    build="$version$suffix${release##*.}"
fi
stage=$(mktemp -d "$PWD/.build/stage.XXXXXX")
app="$stage/$name.app"
mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.gwondoo.NoonGgamSwi</string>
<key>CFBundleExecutable</key><string>$name</string>
<key>CFBundleIconFile</key><string>Eye.icns</string>
<key>CFBundleName</key><string>$name</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>NGSVersion</key><string>$release</string>
<key>CFBundleVersion</key><string>$build</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>SUFeedURL</key><string>https://github.com/gwondoo/NoonGgamSi/releases/latest/download/appcast.xml</string>
<key>SUPublicEDKey</key><string>5ckjSNyhJIHd4JJNyI64ez4jj3u63eDLmRJiMBHM5lg=</string>
<key>SUEnableAutomaticChecks</key><true/>
<key>SUScheduledCheckInterval</key><integer>86400</integer>
<key>SUAllowsAutomaticUpdates</key><false/>
<key>SURequireSignedFeed</key><true/>
<key>SUVerifyUpdateBeforeExtraction</key><true/>
<key>LSUIElement</key><true/>
<key>LSMultipleInstancesProhibited</key><true/>
<key>CFBundleLocalizations</key><array><string>ko</string><string>en</string></array>
</dict></plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
cp "$app/Contents/Info.plist" .build/ReleaseInfo.plist
for arch in arm64 x86_64; do
    swiftc -F "$sparkle" -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks -O -target "$arch-apple-macos13.0" -import-objc-header Sources/Idle.h Sources/*.swift -o ".build/$arch"
done
lipo -create .build/arm64 .build/x86_64 -output "$app/Contents/MacOS/$name"
architectures=$(lipo -archs "$app/Contents/MacOS/$name")
echo "App architectures: $architectures"
for arch in arm64 x86_64; do
    [[ " $architectures " == *" $arch "* ]] || exit 1
done
mkdir -p .build/Eye.iconset "$app/Contents/Resources"
mkdir -p "$app/Contents/Frameworks"
ditto "$sparkle/Sparkle.framework" "$app/Contents/Frameworks/Sparkle.framework"
cp "$sparkle/LICENSE" "$app/Contents/Resources/Sparkle-LICENSE"
cp LICENSE "$app/Contents/Resources/LICENSE"
cat Sources/EyeArtwork.swift scripts/art.swift > "$stage/art.swift"
swift "$stage/art.swift"
iconutil -c icns .build/Eye.iconset -o "$app/Contents/Resources/Eye.icns"
codesign --force --options runtime --entitlements scripts/adhoc.entitlements --sign - "$app"
codesign --verify --strict "$app"
dmg=".build/$name.dmg"
if python3 -c "import sys; sys.exit(sys.version_info < (3, 11))"; then
    python3 -m venv .build/dmg-env
else
    uv venv --allow-existing --seed --python 3.12 .build/dmg-env
fi
.build/dmg-env/bin/python -m pip install dmgbuild==1.6.7 ds-store==1.3.4 mac-alias==2.2.4
.build/dmg-env/bin/dmgbuild -s scripts/dmg.py -D app="$app" "$name" "$dmg"
hdiutil verify "$dmg"
(cd .build && shasum -a 256 "$name.dmg" > "$name.dmg.sha256")
