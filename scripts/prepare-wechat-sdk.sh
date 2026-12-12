# Sourced by the Android builder for the domestic channel only.
WX_TOOLS="$ROOT/build/wechat-sdk"
WX_AAR="$WX_TOOLS/wechat-sdk-android-6.8.0.aar"
mkdir -p "$WX_TOOLS"
if [[ ! -f "$WX_AAR" ]]; then
  WX_CACHED="$(find "$HOME/.gradle/caches/modules-2/files-2.1/com.tencent.mm.opensdk/wechat-sdk-android/6.8.0" -name '*.aar' -print -quit 2>/dev/null || true)"
  if [[ -n "$WX_CACHED" ]]; then cp "$WX_CACHED" "$WX_AAR";
  else curl -fLSs https://repo.maven.apache.org/maven2/com/tencent/mm/opensdk/wechat-sdk-android/6.8.0/wechat-sdk-android-6.8.0.aar -o "$WX_AAR"; fi
fi
[[ "$(shasum -a 256 "$WX_AAR" | cut -d ' ' -f1)" == abfea1a88844b0be00c9d6d6b1a54b70da5375abbbc10ac32a9960628e2624cf ]] || { print -u2 'WeChat SDK checksum mismatch'; exit 1; }
unzip -oq "$WX_AAR" classes.jar -d "$WX_TOOLS"
WXSDK_JAR="$WX_TOOLS/classes.jar"
