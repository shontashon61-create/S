#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for test in tests vision_tests; do
    xcrun --sdk macosx clang++ -O2 -std=c++17 "$test.cpp" -o "$work/$test"
    "$work/$test"
done
app="$work/Payload/Hod.app"
mkdir -p "$app"
cp Info.plist "$app/Info.plist"
cp panel.js "$app/panel.js"
plutil -lint "$app/Info.plist"
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
compile=(xcrun --sdk iphoneos clang++ -isysroot "$sdk" -target arm64-apple-ios16.0 -O2 -fobjc-arc -fblocks -std=c++17 -framework Foundation -framework WebKit -framework CoreVideo -framework CoreMedia -framework UIKit -framework CoreGraphics -framework QuartzCore -framework AVFoundation -framework AVKit -framework AVFAudio -Wl,-no_adhoc_codesign)
"${compile[@]}" Client.mm -o "$app/Hod"
for binary in "$app/Hod"; do
    xcrun otool -L "$binary"
done
output="$PWD/Hod-unsigned.ipa"
rm -f "$output"
(cd "$work"; zip -qr "$output" Payload)
unzip -t "$output"
python3 verify_ipa.py "$output"
shasum -a 256 "$output"

