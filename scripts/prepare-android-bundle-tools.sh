# Sourced by build-android.sh; official, pinned tools cached outside android/build.
TOOLS="$ROOT/build/android-tools"
mkdir -p "$TOOLS"
BUNDLETOOL_JAR="$TOOLS/bundletool-all-1.18.3.jar"
AAPT2_VERSION=9.5.3-16666295
AAPT2_JAR="$TOOLS/aapt2-$AAPT2_VERSION-osx.jar"
BUNDLE_AAPT2="$TOOLS/aapt2-$AAPT2_VERSION/aapt2"
verify_tool() {
  [[ -f "$1" && "$(shasum -a "$2" "$1" | cut -d ' ' -f1)" == "$3" ]]
}
if ! verify_tool "$BUNDLETOOL_JAR" 256 a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29; then
  curl -fLsS --connect-timeout 15 --max-time 300 \
    https://github.com/google/bundletool/releases/download/1.18.3/bundletool-all-1.18.3.jar \
    -o "$BUNDLETOOL_JAR.download" || \
  curl -fLsS -H 'Accept: application/octet-stream' --connect-timeout 15 --max-time 300 \
    'https://api.github.com/repos/google/bundletool/releases/assets/329035725?download=1' \
    -o "$BUNDLETOOL_JAR.download"
  verify_tool "$BUNDLETOOL_JAR.download" 256 a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29 || {
    print -u2 'bundletool checksum mismatch'; exit 1
  }
  mv "$BUNDLETOOL_JAR.download" "$BUNDLETOOL_JAR"
fi
if ! verify_tool "$AAPT2_JAR" 1 37a458ae8d938461d5ab3a707d5989af4ac79051; then
  curl -fLsS --connect-timeout 15 --max-time 180 \
    "https://dl.google.com/dl/android/maven2/com/android/tools/build/aapt2/$AAPT2_VERSION/aapt2-$AAPT2_VERSION-osx.jar" \
    -o "$AAPT2_JAR.download"
  verify_tool "$AAPT2_JAR.download" 1 37a458ae8d938461d5ab3a707d5989af4ac79051 || {
    print -u2 'AAPT2 checksum mismatch'; exit 1
  }
  mv "$AAPT2_JAR.download" "$AAPT2_JAR"
fi
mkdir -p "${BUNDLE_AAPT2:h}"
unzip -oq "$AAPT2_JAR" aapt2 -d "${BUNDLE_AAPT2:h}"
chmod +x "$BUNDLE_AAPT2"
