#!/bin/zsh
# LivingFish · native macOS aquarium and dynamic desktop, macOS 13+.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/dist/LivingFish.app"
CONTENTS="$APP/Contents"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$ROOT/native/macos/Info.plist")"
DMG="$ROOT/dist/LivingFish-$VERSION-macOS.dmg"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

rm -rf "$APP" "$DMG"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources/assets"

echo "▸ Compiling Swift wrapper…"
node "$ROOT/scripts/generate-localizations.mjs"
node "$ROOT/scripts/embed.mjs"
SOURCES=("$ROOT"/native/macos/*.swift "$ROOT/native/apple/iOS/PondNativeUI.swift" \
  "$ROOT/native/apple/iOS/PondNativeBridge.swift" "$ROOT/native/apple/Shared/PondL.swift")
mkdir -p "$ROOT/build/macos-module-cache"
swiftc -O -swift-version 5 -module-cache-path "$ROOT/build/macos-module-cache" -target arm64-apple-macos13.0 \
  -o "$WORK/BichiPond-arm64" "${SOURCES[@]}"
# Recent SDKs no longer carry the Intel Swift runtime; add the x86_64 slice only where the toolchain can still link one.
if swiftc -O -swift-version 5 -module-cache-path "$ROOT/build/macos-module-cache" -target x86_64-apple-macos13.0 \
  -o "$WORK/BichiPond-x86_64" "${SOURCES[@]}" 2>"$ROOT/build/macos-intel-build.log"; then
  lipo -create -output "$CONTENTS/MacOS/BichiPond" "$WORK/BichiPond-arm64" "$WORK/BichiPond-x86_64"
else
  echo "  (this toolchain cannot link x86_64; building for Apple silicon only)"
  cp "$WORK/BichiPond-arm64" "$CONTENTS/MacOS/BichiPond"
fi

echo "▸ Bundling web app…"
cp "$ROOT/native/macos/Info.plist" "$CONTENTS/Info.plist"
plutil -lint -s "$CONTENTS/Info.plist"
for f in index.html i18n.js app.js core.js themes.js art.js gl.js scene.js audio.js style.css; do
  cp "$ROOT/$f" "$CONTENTS/Resources/$f"
done
cp "$ROOT/assets/pond.jpg" "$ROOT/assets/pond-data.js" "$ROOT/assets/themes-data.js" "$ROOT/assets/favicon.png" "$CONTENTS/Resources/assets/"

cp -R "$ROOT/assets/backgrounds" "$CONTENTS/Resources/assets/"

echo "▸ Generating app icon…"
# Prepare a macOS tile from the shared full-bleed mobile icon master.
mkdir -p "$ROOT/build/icon-module-cache"
swift -module-cache-path "$ROOT/build/icon-module-cache" "$ROOT/scripts/prepare-icons.swift"
ICONSET="$WORK/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -s format png -z $size $size "$ROOT/assets/app-icon-macos.png" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  sips -s format png -z $((size * 2)) $((size * 2)) "$ROOT/assets/app-icon-macos.png" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns -o "$CONTENTS/Resources/AppIcon.icns" "$ICONSET"

echo "▸ Signing (ad-hoc)…"
"$ROOT/scripts/build-macos-screensaver.sh"
ditto "$ROOT/dist/LivingFish.saver" "$CONTENTS/Resources/LivingFish.saver"
codesign --force --deep --sign - "$APP"
codesign --verify --strict "$APP"

echo "▸ Packing disk image…"
STAGE="$WORK/dmg"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/LivingFish.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -quiet -volname "LivingFish" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov "$DMG"

echo "✓ Built $APP ($(lipo -archs "$CONTENTS/MacOS/BichiPond"))"
echo "✓ Packed $DMG"
echo "  Open LivingFish, then choose Enable Animated Desktop from More or Settings."
echo "  Fish and settings use the same native SwiftUI dialogs as iOS."
