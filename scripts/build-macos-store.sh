#!/bin/zsh
# --archive-only creates an archive for Xcode distribution; export needs Apple credentials.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MODE="${1:---export}"
[[ "$MODE" == --export || "$MODE" == --archive-only ]] || { print -u2 'Usage: build-macos-store.sh [--export|--archive-only]'; exit 1; }
"$ROOT/scripts/prepare-macos.sh"
mkdir -p "$ROOT/dist"
ARCHIVE="$ROOT/dist/LivingFish-MacAppStore.xcarchive"
# Build without provisioning, then embed the sandbox entitlements in a local
# signature. Xcode's exporter reads these when applying distribution signing.
xcodebuild archive -project "$ROOT/native/macos/LivingFish.xcodeproj" -scheme LivingFish \
  -configuration Release -destination 'generic/platform=macOS' \
  -derivedDataPath "$ROOT/build/macos-store-xcode" -archivePath "$ARCHIVE" CODE_SIGNING_ALLOWED=NO
python3 "$ROOT/scripts/macos-bundle-attributes.py" --clean "$ARCHIVE/Products/Applications/LivingFish.app"
python3 "$ROOT/scripts/macos-bundle-attributes.py" "$ARCHIVE/Products/Applications/LivingFish.app"
codesign --force --sign - --options runtime --entitlements "$ROOT/native/macos-store/LivingFish.entitlements" \
  "$ARCHIVE/Products/Applications/LivingFish.app"
if [[ "$MODE" == --export ]]; then
  xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$ROOT/native/macos-store/ExportOptions.plist" \
    -exportPath "$ROOT/dist/mac-app-store" -allowProvisioningUpdates
  python3 - "$ROOT/dist/mac-app-store/DistributionSummary.plist" <<'PY'
import plistlib, sys
with open(sys.argv[1], 'rb') as f:
    summary = plistlib.load(f)
apps = [app for group in summary.values() for app in group if app.get('name') == 'LivingFish.app']
assert len(apps) == 1, 'Missing exported app'
entitlements = apps[0]['entitlements']
assert entitlements.get('com.apple.security.app-sandbox') is True, 'Export lost App Sandbox'
assert entitlements.get('com.apple.security.network.client') is True, 'Export lost network access'
assert entitlements.get('com.apple.security.files.user-selected.read-write') is True, 'Export lost file picker access'
assert not entitlements.get('com.apple.security.get-task-allow'), 'Export allows debugging'
print('PASS: distribution export retains sandbox entitlements and disables debugging')
PY
  python3 "$ROOT/scripts/verify-macos-store-package.py" "$ROOT/dist/mac-app-store/LivingFish.pkg"
fi
