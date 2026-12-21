#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=$(mktemp -d "${TMPDIR:-/tmp}/aagam-mac.XXXXXXXX")
trap 'rm -rf "$out"' EXIT
app="$out/Aagam Mac Privacy.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp native/Info.plist.in "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist"
cp native/Aagam.icns setup.sh guide.html "$app/Contents/Resources/"
chmod 644 "$app/Contents/Resources/"*
for arch in arm64 x86_64; do
    xcrun swiftc -O -swift-version 5 -target "$arch-apple-macos14.0" -module-name AagamPrivacy \
        native/Privacy.swift native/Actions.swift native/Tests.swift -o "$out/$arch"
done
xcrun lipo -create "$out/arm64" "$out/x86_64" -output "$app/Contents/MacOS/AagamPrivacy"
archs=$(xcrun lipo -archs "$app/Contents/MacOS/AagamPrivacy")
for arch in arm64 x86_64; do
    grep -qw "$arch" <<< "$archs"
done
codesign --force --sign - --options runtime "$app"
codesign --verify --strict "$app"
"$app/Contents/MacOS/AagamPrivacy" --self-test
mkdir -p native/build
if [[ -d "native/build/Aagam Mac Privacy.app" ]]; then
    mv "native/build/Aagam Mac Privacy.app" "$out/old.app"
fi
ditto "$app" "native/build/Aagam Mac Privacy.app"
