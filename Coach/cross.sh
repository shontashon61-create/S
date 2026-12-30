#!/usr/bin/env bash
set -euo pipefail
sdk=$(realpath "$1")
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for test in tests vision_tests; do
    g++ -O2 -std=c++17 "$test.cpp" -o "$work/$test"
    "$work/$test"
done
app="$work/Payload/Hod.app"
ext="$app/PlugIns/Capture.appex"
mkdir -p "$ext"
cp Info.plist "$app/Info.plist"
cp Broadcast.plist "$ext/Info.plist"
CXX=clang++-18
compile=("$CXX" --target=arm64-apple-ios16.0 -isysroot "$sdk" -nostdinc++ -isystem "$sdk/usr/include/c++/v1" -fobjc-arc -fblocks -O2 -std=c++17)
link=(ld64.lld-18 -arch arm64 -platform_version ios 16.0 16.5 -syslibroot "$sdk" -L"$sdk/usr/lib" -F"$sdk/System/Library/Frameworks" -lc++ -lSystem -lobjc -framework Foundation -framework ReplayKit -framework CoreVideo -framework CoreMedia -framework UIKit -framework CoreGraphics -framework QuartzCore -framework AVFoundation -framework AVKit -framework AVFAudio -no_adhoc_codesign)
"${compile[@]}" -fapplication-extension -c Capture.mm -o "$work/Capture.o"
"${compile[@]}" -c Main.mm -o "$work/Hod.o"
"${link[@]}" -application_extension -e _NSExtensionMain "$work/Capture.o" -o "$ext/Capture"
"${link[@]}" "$work/Hod.o" -o "$app/Hod"
for binary in "$app/Hod" "$ext/Capture"; do
    file "$binary" | grep 'Mach-O 64-bit executable arm64'
    llvm-objdump-18 --macho --dylibs-used "$binary"
done
output="$PWD/Hod-unsigned.ipa"
rm -f "$output"
(cd "$work"; zip -qr "$output" Payload)
unzip -t "$output"
sha256sum "$output"
