#!/bin/bash
# 研究タイマー.app と dmg を作る（macOS で実行）
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf build && mkdir -p build
SDK=$(xcrun --sdk macosx --show-sdk-path)
for ARCH in arm64 x86_64; do
  xcrun swiftc -parse-as-library -O -sdk "$SDK" -target ${ARCH}-apple-macos13.0 Sources/*.swift -o build/ResearchTimer-$ARCH
done
APP="build/研究タイマー.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
lipo -create build/ResearchTimer-arm64 build/ResearchTimer-x86_64 -output "$APP/Contents/MacOS/ResearchTimer"
cp scripts/Info.plist "$APP/Contents/Info.plist"
xcrun swiftc -sdk "$SDK" scripts/make_icon.swift -o build/make_icon
build/make_icon build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
codesign --force --deep -s - "$APP"
mkdir -p build/dmg && cp -R "$APP" build/dmg/ && ln -s /Applications build/dmg/Applications
hdiutil create -volname "ResearchTimer" -srcfolder build/dmg -ov -format UDZO build/ResearchTimer.dmg
echo "完成: build/ResearchTimer.dmg"
