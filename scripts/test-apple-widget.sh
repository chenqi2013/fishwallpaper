#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
node --test "$ROOT/tests/widget.test.cjs"
swiftc -module-cache-path "$WORK/module-cache" \
  "$ROOT/native/apple/Shared/PondWidgetStore.swift" \
  "$ROOT/native/apple/Shared/PondWidgetMotion.swift" \
  "$ROOT/native/apple/Tests/PondWidgetStoreTests.swift" -o "$WORK/store-tests"
"$WORK/store-tests"
