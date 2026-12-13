#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
OUTPUT="$PWD/build/Sprout Diary.app"
ICONSET="$PWD/build/SproutDiary.iconset"
mkdir -p "$OUTPUT/Contents/MacOS" "$OUTPUT/Contents/Resources" "$PWD/build/module-cache" "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" Resources/SproutDiaryIcon.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" Resources/SproutDiaryIcon.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil --convert icns "$ICONSET" --output "$OUTPUT/Contents/Resources/SproutDiary.icns"
xcrun swiftc -swift-version 5 -O -module-cache-path "$PWD/build/module-cache" \
  -target "$(uname -m)-apple-macosx14.0" Sources/*.swift -o "$OUTPUT/Contents/MacOS/Quietleaf"
cp Info.plist "$OUTPUT/Contents/Info.plist"
codesign --force --sign - "$OUTPUT"
printf '%s\n' "$OUTPUT"
