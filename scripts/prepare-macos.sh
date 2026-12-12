#!/bin/bash
# Regenerate shared translations/offline assets and the macOS Xcode project.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
node "$ROOT/scripts/generate-localizations.mjs"
node "$ROOT/scripts/embed.mjs"
xcodegen generate --spec "$ROOT/native/macos/project.yml"
echo "Open $ROOT/native/macos/LivingFish.xcodeproj, select LivingFish / My Mac, then press Command-R."
