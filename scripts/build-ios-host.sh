#!/bin/sh
# Compiles the engine host (JDK + pack loader, bytecode interpreter, no JIT, no XMage classes) and packages
# app/Frameworks/XMageHost.xcframework. "mac" builds the same host for this Mac with a small C driver instead.
# Needs scripts/setup-graalvm.sh first.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$ROOT/scripts/java-env.sh"
T="$ROOT/vendor/toolchains"
GRAAL="$(ls -d "$T"/graalvm-community-*/Contents/Home | head -1)"
[ -x "$GRAAL/bin/native-image" ] || { echo "Run scripts/setup-graalvm.sh first"; exit 1; }
OUT="$ROOT/vendor/ios-build-host"
[ $# -gt 0 ] || set -- device sim
CLASSES="$OUT/classes-$1"

rm -rf "$CLASSES"
mkdir -p "$CLASSES"
"$GRAAL/bin/javac" -d "$CLASSES" --add-modules org.graalvm.nativeimage "$ROOT"/host/src/main/java/xmagemobile/host/*.java

PRESERVE=""
for module in java.base java.logging java.xml java.management java.naming java.sql java.rmi jdk.unsupported; do
  PRESERVE="$PRESERVE,module=$module"
done

# jboss-remoting needs java.beans, but all of java.desktop can't link on iOS: register just these classes.
rm -rf "$CLASSES.metadata"
mkdir -p "$CLASSES.metadata"
"$GRAAL/bin/jimage" list --include 'regex:/java.desktop/(java/beans|com/sun/beans|java/awt/geom)/.*\.class' "$GRAAL/lib/modules" |
  sed -n 's/^ *\(.*\)\.class$/\1/p' | tr / . |
  awk 'BEGIN { printf "{\"reflection\":[" }
       { printf "%s{\"type\":\"%s\",\"allDeclaredConstructors\":true,\"allDeclaredMethods\":true,\"allDeclaredFields\":true}", (NR > 1 ? "," : ""), $0 }
       END { print "]}" }' > "$CLASSES.metadata/reachability-metadata.json"

build() {
  target="$1"; shift
  rm -rf "$OUT/$target"
  mkdir -p "$OUT/$target/headers"
  nice "$GRAAL/bin/native-image" --parallelism="${THREADS:-5}" -cp "$CLASSES" \
    -H:+UnlockExperimentalVMOptions -H:+RuntimeClassLoading -H:-JITEnableCompilation -H:Preserve="${PRESERVE#,}" -H:-PreserveIncludesJNI \
    -H:ConfigurationFileDirectories="$ROOT/host/native,$CLASSES.metadata" -H:EnableURLProtocols=jar \
    $OPENS -Dfile.encoding=UTF-8 -R:MaxHeapSize=768m \
    -H:+SharedLibrary "$@" -o "$OUT/$target/xmagehost"
}

headers() {
  cp "$OUT/$1/xmagehost.h" "$OUT/$1/graal_isolate.h" "$OUT/$1/headers/"
  cat > "$OUT/$1/headers/module.modulemap" <<'MAP'
module XMageHost {
    header "xmagehost.h"
    export *
}
MAP
}

apple=""
for target in "$@"; do
  if [ "$target" = mac ]; then
    build mac
    headers mac
    cc -O2 -I "$OUT/mac/headers" "$ROOT/host/macos/driver.c" "$OUT/mac/xmagehost.dylib" -rpath "$OUT/mac" -o "$OUT/mac/driver"
    echo "Built vendor/ios-build-host/mac/driver"
    continue
  fi
  KIT="$T/kit-$target"
  prop() { sed -n "s/^$1=//p" "$KIT/graalvm-mobile.properties"; }
  build "$target" -Dsvm.platform="$(prop native-image.platform)" $(prop native-image.flags) \
    -H:+ExitAfterRelocatableImageWrite -H:TempDirectory="$OUT/$target/tmp"
  OBJ="$(find "$OUT/$target/tmp" -name xmagehost.o | head -1)"
  if [ "$target" = sim ]; then SDK=iphonesimulator; TRIPLE=arm64-apple-ios27.0-simulator; else SDK=iphoneos; TRIPLE=arm64-apple-ios27.0; fi
  xcrun --sdk "$SDK" clang -target "$TRIPLE" -O2 -c "$ROOT/host/ios/stubs.c" -o "$OUT/$target/tmp/stubs.o"
  libtool -static -o "$OUT/$target/libXMageHost.a" "$OBJ" "$OUT/$target/tmp/stubs.o" "$KIT"/lib/*.a 2>/dev/null
  headers "$target"
  rm -rf "$OUT/$target/tmp"
  apple="yes"
done

[ -n "$apple" ] && [ -f "$OUT/device/libXMageHost.a" ] && [ -f "$OUT/sim/libXMageHost.a" ] || exit 0
rm -rf "$ROOT/app/Frameworks/XMageHost.xcframework"
mkdir -p "$ROOT/app/Frameworks"
xcodebuild -create-xcframework \
  -library "$OUT/device/libXMageHost.a" -headers "$OUT/device/headers" \
  -library "$OUT/sim/libXMageHost.a" -headers "$OUT/sim/headers" \
  -output "$ROOT/app/Frameworks/XMageHost.xcframework"
echo "Built app/Frameworks/XMageHost.xcframework"
