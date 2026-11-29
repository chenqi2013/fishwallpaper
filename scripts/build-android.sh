#!/bin/zsh
# LivingFish · build the Android live-wallpaper APK into android/build/LivingFish.apk (copied to dist/ as well)
# Uses the standard Android SDK (ANDROID_SDK_ROOT / ANDROID_HOME, or ~/Library/Android/sdk)
# and JDK 17. Also supports the legacy toolchain under ~/android-build (ANDROID_BUILD):
#   dl/jdk.tar.gz        Temurin JDK 17 (macOS aarch64)   → jdk/
#   dl/build-tools.zip   https://dl.google.com/android/repository/build-tools_r34-macosx.zip → bt/
#   dl/platform-34.zip   https://dl.google.com/android/repository/platform-34-ext7_r03.zip   → plat/
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [[ -n "${ANDROID_BUILD:-}" || -d "$HOME/android-build/bt/android-14" ]]; then
  SDK_ROOT="${ANDROID_BUILD:-$HOME/android-build}"
  JAVA_HOME="${JAVA_HOME:-$SDK_ROOT/jdk/Contents/Home}"
  BT="$SDK_ROOT/bt/android-14"
  AJ="$SDK_ROOT/plat/android-34/android.jar"
else
  SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Library/Android/sdk}}"
  JAVA_HOME="${JAVA_HOME:-$(/usr/libexec/java_home -v 17 2>/dev/null || true)}"
  [[ -x "$JAVA_HOME/bin/javac" ]] || JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
  BT="$SDK_ROOT/build-tools/34.0.0"
  [[ -x "$BT/aapt2" ]] || BT="$(find "$SDK_ROOT/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)"
  AJ="$SDK_ROOT/platforms/android-34/android.jar"
fi
[[ -x "$JAVA_HOME/bin/javac" && -x "$BT/aapt2" && -f "$AJ" ]] || { print -u2 '缺少 JDK 17、Android SDK Platform 34 或 Build Tools 34.0.0'; exit 1; }
export PATH="$JAVA_HOME/bin:$PATH"
mkdir -p "$ROOT/build/icon-module-cache"
swift -module-cache-path "$ROOT/build/icon-module-cache" "$ROOT/scripts/prepare-icons.swift"
node "$ROOT/scripts/generate-localizations.mjs"
node "$ROOT/scripts/embed.mjs"
cd "$ROOT/android"

# Package the current pond, never a stale copy: assets/ is rebuilt from the web sources every time.
rm -rf assets && mkdir -p assets/assets
for f in index.html i18n.js app.js core.js themes.js art.js gl.js scene.js audio.js style.css; do cp "$ROOT/$f" assets/; done
cp "$ROOT/assets/pond.jpg" "$ROOT/assets/pond-data.js" "$ROOT/assets/themes-data.js" "$ROOT/assets/favicon.png" assets/assets/
cp -R "$ROOT/assets/backgrounds" assets/assets/
node "$ROOT/scripts/prepare-android-native.mjs"

# Keep the signing key between builds, so a new APK installs over the old one without losing the pond.
[[ -f build/bichi.keystore ]] && cp build/bichi.keystore "$ROOT/android/.bichi.keystore.keep"
rm -rf build && mkdir -p build/gen build/classes build/dex
[[ -f "$ROOT/android/.bichi.keystore.keep" ]] && mv "$ROOT/android/.bichi.keystore.keep" build/bichi.keystore

"$BT/aapt2" compile --dir res -o build/res.zip
"$BT/aapt2" link -o build/unsigned.apk -I "$AJ" --manifest AndroidManifest.xml -A assets build/res.zip \
  --min-sdk-version 24 --target-sdk-version 34
javac --release 11 -Xlint:all -Xlint:-options -classpath "$AJ" -d build/classes java/com/anyukang/fishpet/*.java
"$BT/d8" --release --min-api 24 --lib "$AJ" --output build/dex $(find build/classes -name '*.class')
(cd build/dex && zip -q -X ../unsigned.apk classes.dex)
"$BT/zipalign" -f 4 build/unsigned.apk build/aligned.apk

if [[ ! -f build/bichi.keystore ]]; then
  keytool -genkeypair -keystore build/bichi.keystore -alias bichi -keyalg RSA -keysize 2048 \
    -validity 10000 -storepass bichipond -keypass bichipond -dname "CN=Bichi Koi Pond" 2>/dev/null
fi
"$BT/apksigner" sign --ks build/bichi.keystore --ks-pass pass:bichipond --key-pass pass:bichipond \
  --out "build/LivingFish.apk" build/aligned.apk
"$BT/apksigner" verify "build/LivingFish.apk"
mkdir -p "$ROOT/dist" && cp "build/LivingFish.apk" "$ROOT/dist/LivingFish.apk"
echo "✓ build/LivingFish.apk ($(du -h "build/LivingFish.apk" | cut -f1)), also at dist/LivingFish.apk — transfer to a phone and install"
