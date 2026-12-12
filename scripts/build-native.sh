#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
output=assets/screenocr-native
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

xcrun --sdk macosx swiftc -O -target arm64-apple-macos15.0 swift/Sources/ScreenOCR/*.swift -o "$scratch/arm64"
xcrun --sdk macosx swiftc -O -target x86_64-apple-macos15.0 swift/Sources/ScreenOCR/*.swift -o "$scratch/x86_64"
xcrun lipo -create "$scratch/arm64" "$scratch/x86_64" -output "$scratch/screenocr-native"
codesign --force --sign - "$scratch/screenocr-native"
mv "$scratch/screenocr-native" "$output"
