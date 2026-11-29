#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
node --test "$ROOT/tests/localization.test.cjs" "$ROOT/tests/native-ui.test.cjs"
swiftc -module-cache-path "$WORK/module-cache" "$ROOT/native/apple/Shared/PondL.swift" "$ROOT/native/apple/Tests/PondLocalizationTests.swift" -o "$WORK/localization-tests"
"$WORK/localization-tests"
POND_JDK="${JAVA_HOME:-$(/usr/libexec/java_home -v 17 2>/dev/null || true)}"
[[ -x "$POND_JDK/bin/javac" ]] || POND_JDK="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
"$POND_JDK/bin/javac" --release 11 -d "$WORK/classes" "$ROOT/android/java/com/anyukang/fishpet/PondL.java" "$ROOT/android/tests/PondLTest.java"
"$POND_JDK/bin/java" -cp "$WORK/classes" com.anyukang.fishpet.PondLTest
