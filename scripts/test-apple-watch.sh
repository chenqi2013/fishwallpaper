#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
swiftc -module-cache-path "$WORK/module-cache" \
  "$ROOT/native/apple/Shared/PondL.swift" \
  "$ROOT/native/apple/Companion/PondInteractionSettings.swift" \
  "$ROOT/native/apple/Watch/WatchSurfaceEffects.swift" \
  "$ROOT/native/apple/Watch/WatchSchool.swift" \
  "$ROOT/native/apple/Watch/WatchPond.swift" \
  "$ROOT/native/apple/Tests/PondWatchTests.swift" -o "$WORK/watch-tests"
POND_WATCH_CATALOG="$ROOT/assets/watch-fish/manifest.json" "$WORK/watch-tests"
