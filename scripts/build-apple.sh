#!/bin/bash
# Simulator builds need no development team. For devices, open the project and select your team.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
"$ROOT/scripts/prepare-apple.sh"
PLATFORM="${1:-ios}"
case "$PLATFORM" in
  ios) SCHEME=BichiPond; DESTINATION='generic/platform=iOS Simulator' ;;
  watch) SCHEME=BichiPondWatch; DESTINATION='generic/platform=watchOS Simulator' ;;
  *) echo '用法：scripts/build-apple.sh [ios|watch]'; exit 1 ;;
esac
xcodebuild -project "$ROOT/native/apple/BichiPond.xcodeproj" -scheme "$SCHEME" \
  -configuration Debug -destination "$DESTINATION" -derivedDataPath "$ROOT/build/apple" \
  CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- build
