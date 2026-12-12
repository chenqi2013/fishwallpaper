#!/bin/bash
# Xcode build phase: copy source assets directly, without depending on dist/ or a prior archive.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RESOURCES="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH"
mkdir -p "$RESOURCES/assets"
cp -X "$ROOT/assets/pond.jpg" "$ROOT/assets/pond-data.js" "$ROOT/assets/themes-data.js" "$ROOT/assets/favicon.png" "$RESOURCES/assets/"
ditto --noextattr --noqtn "$ROOT/assets/backgrounds" "$RESOURCES/assets/backgrounds"
ICONSET="$DERIVED_FILE_DIR/LivingFish.iconset"
mkdir -p "$ICONSET"
for SIZE in 16 32 128 256 512; do
  sips -s format png -z "$SIZE" "$SIZE" "$ROOT/assets/app-icon-macos.png" --out "$ICONSET/icon_${SIZE}x${SIZE}.png" >/dev/null
  sips -s format png -z $((SIZE*2)) $((SIZE*2)) "$ROOT/assets/app-icon-macos.png" --out "$ICONSET/icon_${SIZE}x${SIZE}@2x.png" >/dev/null
done
iconutil -c icns -o "$RESOURCES/AppIcon.icns" "$ICONSET"
