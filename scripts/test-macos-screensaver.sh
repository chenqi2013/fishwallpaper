#!/bin/zsh
# Preview the independent native screen saver without installing it or locking the Mac.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${POND_MACOS_TEST_OUTPUT:-$ROOT/output/macos-screensaver-tests}"
[[ -d "$ROOT/dist/LivingFish.saver" ]] || { print -u2 'Build the screen saver first: ./scripts/build-macos-screensaver.sh'; exit 1; }
mkdir -p "$OUT" "$ROOT/build/macos-module-cache"
swiftc -swift-version 5 -module-cache-path "$ROOT/build/macos-module-cache" \
  "$ROOT/native/macos-tests/ScreenSaverHost.swift" -o "$OUT/screen-saver-test"
"$OUT/screen-saver-test" "$ROOT/dist/LivingFish.saver" "$OUT" "$@"
python3 - "$OUT/saver-results.json" <<'PY'
import json,sys
result=json.load(open(sys.argv[1]))
assert result['ready'] and result['frames']>20 and result['time']>0.5,result
print('PASS: native screen saver loads assets, draws fish, and keeps swimming')
PY
