#!/bin/zsh
# Independent system screen saver: native SpriteKit fish, with no WebKit or audio.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SAVER="$ROOT/dist/LivingFish.saver"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$ROOT/build/macos-module-cache" "$SAVER/Contents/MacOS" "$SAVER/Contents/Resources/assets"
SOURCES=("$ROOT/native/macos-screensaver/LivingFishScreenSaver.swift" "$ROOT/native/apple/Companion/PondInteractionSettings.swift" \
 "$ROOT/native/apple/Shared/PondL.swift" "$ROOT/native/apple/Watch/WatchPond.swift" "$ROOT/native/apple/Watch/WatchSchool.swift" \
 "$ROOT/native/apple/Watch/WatchPondScene.swift" "$ROOT/native/apple/Watch/WatchSurfaceEffects.swift" \
 "$ROOT/native/apple/Watch/WatchSurfaceLayer.swift" "$ROOT/native/apple/Watch/WatchWaterShader.swift")
for ARCH in arm64 x86_64; do
 swiftc -O -swift-version 5 -D LIVINGFISH_SCREENSAVER -emit-library -module-name LivingFishSaver \
  -module-cache-path "$ROOT/build/macos-module-cache" -target "$ARCH-apple-macos13.0" \
  -o "$WORK/LivingFishSaver-$ARCH" "${SOURCES[@]}"
done
lipo -create "$WORK/LivingFishSaver-arm64" "$WORK/LivingFishSaver-x86_64" -output "$SAVER/Contents/MacOS/LivingFishSaver"
cp -R "$ROOT/assets/watch-fish" "$SAVER/Contents/Resources/"
cp "$ROOT/assets/pond.jpg" "$SAVER/Contents/Resources/assets/"
cp -R "$ROOT/assets/backgrounds" "$SAVER/Contents/Resources/assets/"
cat > "$SAVER/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.bichi.koipond.screensaver</string>
<key>CFBundleName</key><string>LivingFish</string>
<key>CFBundleDisplayName</key><string>LivingFish</string>
<key>CFBundleExecutable</key><string>LivingFishSaver</string>
<key>CFBundlePackageType</key><string>BNDL</string>
<key>CFBundleShortVersionString</key><string>1.3.0</string>
<key>CFBundleVersion</key><string>6</string>
<key>NSPrincipalClass</key><string>LivingFishScreenSaver</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hans</string><string>zh-Hant</string></array>
</dict></plist>
PLIST
codesign --force --sign - "$SAVER"
codesign --verify --strict "$SAVER"
echo "✓ Built $SAVER (native SpriteKit, arm64 + x86_64)"
