#!/bin/zsh
# LivingFish · signed APK (default), Google Play AAB (--aab), or both (--all).
# Uses the standard Android SDK (ANDROID_SDK_ROOT / ANDROID_HOME, or ~/Library/Android/sdk)
# and JDK 17. Also supports the legacy toolchain under ~/android-build (ANDROID_BUILD):
#   dl/jdk.tar.gz        Temurin JDK 17 (macOS aarch64)   → jdk/
#   dl/build-tools.zip   https://dl.google.com/android/repository/build-tools_r34-macosx.zip → bt/
#   dl/platform-34.zip   https://dl.google.com/android/repository/platform-34-ext7_r03.zip   → plat/
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FORMAT="${1:---apk}"
CHANNEL="${2:-$([[ "$FORMAT" == --apk ]] && print domestic || print play)}"
[[ "$CHANNEL" == domestic || "$CHANNEL" == play ]] || exit 1
[[ "$FORMAT" != --aab && "$FORMAT" != --all || "$CHANNEL" == play ]] || { print -u2 "Google Play AAB must use the free play channel"; exit 1; }
[[ "$#" -le 2 && ( "$FORMAT" == --apk || "$FORMAT" == --aab || "$FORMAT" == --all ) ]] || {
  print -u2 'Usage: scripts/build-android.sh [--apk|--aab|--all] [domestic|play]'; exit 1
}
if [[ -n "${ANDROID_BUILD:-}" ]]; then
  SDK_ROOT="${ANDROID_BUILD:-$HOME/android-build}"
  JAVA_HOME="${JAVA_HOME:-$SDK_ROOT/jdk/Contents/Home}"
  BT="$SDK_ROOT/bt/android-14"
  AJ="$SDK_ROOT/plat/android-36/android.jar"
else
  SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Library/Android/sdk}}"
  JAVA_HOME="${JAVA_HOME:-$(/usr/libexec/java_home -v 17 2>/dev/null || true)}"
  [[ -x "$JAVA_HOME/bin/javac" ]] || JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
  BT="$SDK_ROOT/build-tools/34.0.0"
  [[ -x "$BT/aapt2" ]] || BT="$(find "$SDK_ROOT/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)"
  AJ="$SDK_ROOT/platforms/android-36/android.jar"
fi
[[ -x "$JAVA_HOME/bin/javac" && -x "$BT/aapt2" && -f "$AJ" ]] || { print -u2 '缺少 JDK 17+、Android SDK Platform 36 或 Android Build Tools'; exit 1; }
export PATH="$JAVA_HOME/bin:$PATH"
# AAB resources must use Google's Maven AAPT2, and bundles use bundletool + jarsigner.
if [[ "$FORMAT" != --apk ]]; then
  source "$ROOT/scripts/prepare-android-bundle-tools.sh"
fi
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
node "$ROOT/scripts/prepare-android-native.mjs" "$CHANNEL"

# Clean only intermediates: never remove the signing key or the last successful release.
mkdir -p build
rm -rf build/gen build/classes build/dex build/bundle
mkdir -p build/gen build/classes build/dex
# Recover the key if an older build stopped while temporarily moving it.
if [[ ! -f build/bichi.keystore && -f .bichi.keystore.keep ]]; then
  cp .bichi.keystore.keep build/bichi.keystore
fi

python3 "$ROOT/scripts/prepare-android-channel.py" "$CHANNEL"
EXTRA_SOURCES=(build/gen/PondDistribution.java)
DEX_SDK=()
COMPILE_CP="$AJ"
if [[ "$CHANNEL" == domestic ]]; then
  source "$ROOT/scripts/prepare-wechat-sdk.sh"
  EXTRA_SOURCES+=("$ROOT"/android/wechat/com/anyukang/fishpet/*.java "$ROOT"/android/wechat/com/anyukang/fishpet/wxapi/*.java)
  COMPILE_CP="$AJ:$WXSDK_JAR"
  DEX_SDK=("$WXSDK_JAR")
else EXTRA_SOURCES+=(build/gen/PondWechat.java build/gen/PondMembership.java); fi
COMMON_SOURCES=(java/com/anyukang/fishpet/*.java)
if [[ "$CHANNEL" == play ]]; then COMMON_SOURCES=(${COMMON_SOURCES:#java/com/anyukang/fishpet/PondMembership.java}); fi
"$BT/aapt2" compile --dir res -o build/res.zip
javac --release 11 -Xlint:all -Xlint:-options -classpath "$COMPILE_CP" -d build/classes "${COMMON_SOURCES[@]}" "${EXTRA_SOURCES[@]}"
"$BT/d8" --release --min-api 24 --lib "$AJ" --output build/dex $(find build/classes -name '*.class') "${DEX_SDK[@]}"

if [[ ! -f build/bichi.keystore ]]; then
  keytool -genkeypair -keystore build/bichi.keystore -alias bichi -keyalg RSA -keysize 2048 \
    -validity 10000 -storepass bichipond -keypass bichipond -dname "CN=Bichi Koi Pond" 2>/dev/null
fi
mkdir -p "$ROOT/dist/$CHANNEL"
if [[ "$FORMAT" != --aab ]]; then
  "$BT/aapt2" link -o build/unsigned.apk -I "$AJ" --manifest build/AndroidManifest.xml -A assets build/res.zip
  (cd build/dex && zip -q -X ../unsigned.apk classes.dex)
  "$BT/zipalign" -f 4 build/unsigned.apk build/aligned.apk
  "$BT/apksigner" sign --ks build/bichi.keystore --ks-pass pass:bichipond --key-pass pass:bichipond \
    --out "build/LivingFish.apk" build/aligned.apk
  "$BT/apksigner" verify "build/LivingFish.apk"
  cp "build/LivingFish.apk" "$ROOT/dist/$CHANNEL/LivingFish.apk"
  echo "✓ dist/$CHANNEL/LivingFish.apk ($(du -h build/LivingFish.apk | cut -f1)) — install on an Android device"
fi
if [[ "$FORMAT" != --apk ]]; then
  mkdir -p build/bundle
  "$BUNDLE_AAPT2" compile --dir res -o build/bundle/res.zip
  "$BUNDLE_AAPT2" link --proto-format -o build/bundle/resources.apk -I "$AJ" \
    --manifest build/AndroidManifest.xml -A assets build/bundle/res.zip
  python3 "$ROOT/scripts/package-android-bundle.py" build/bundle/resources.apk build/dex build/bundle/base.zip
  java -jar "$BUNDLETOOL_JAR" build-bundle --modules=build/bundle/base.zip --output=build/bundle/unsigned.aab
  jarsigner -keystore build/bichi.keystore -storepass bichipond -keypass bichipond \
    -sigalg SHA256withRSA -digestalg SHA-256 -signedjar build/bundle/LivingFish.aab build/bundle/unsigned.aab bichi
  java -jar "$BUNDLETOOL_JAR" validate --bundle=build/bundle/LivingFish.aab
  jarsigner -verify build/bundle/LivingFish.aab
  cp build/bundle/LivingFish.aab build/LivingFish.aab
  cp build/LivingFish.aab "$ROOT/dist/play/LivingFish.aab"
  echo "✓ dist/play/LivingFish.aab ($(du -h build/LivingFish.aab | cut -f1)) — upload to Google Play Console"
fi
