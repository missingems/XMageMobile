#!/bin/sh
# Merges the bridge and XMage's client classes into one engine pack: dist/engine-<xmageTag>-<revision>.jar,
# and copies it to app/EnginePack/ so the app bundles it. The revision orders packs: XMage's jar build time
# followed by engineRevision from bridge/gradle.properties (bump it for a bridge-only fix, 1-99).
# BUILD is the XMage.version string from https://xmage.today/config.json.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$ROOT/scripts/java-env.sh"
LIB="$XMAGE_HOME/mage-client/lib"
MIN_HOST="${MIN_HOST:-1}"
BRIDGE_REVISION="$(grep '^engineRevision=' "$ROOT/bridge/gradle.properties" | cut -d= -f2)"
[ -d "$LIB" ] || { echo "No XMage jars in $LIB: run scripts/fetch-xmage.sh"; exit 1; }

first() {
  for f in "$LIB"/$1-[0-9]*.jar; do
    [ -f "$f" ] && { echo "$f"; return; }
  done
  echo "Missing $1 jar in $LIB" >&2
  return 1
}

COMMON="$(first mage-common)"
JARS=""
for j in mage jspf-core jboss-remoting jboss-common-core jboss-serialization jboss-logging-spi prettytime \
         concurrent trove commons-lang3 guava failureaccess gson jsoup protobuf-java reload4j slf4j-api slf4j-reload4j commons-logging; do
  JARS="$JARS $(first $j)"
done

(cd "$ROOT/bridge" && ./gradlew -q clean jar -PxmageLib="$LIB")

JAVAP="${JAVA_HOME:+$JAVA_HOME/bin/}javap"
constant() { "$JAVAP" -constants -cp "$COMMON:$(first mage)" mage.utils.MageVersion | sed -n "s/.* $1 = \"*\([^\";]*\)\"*;.*/\1/p"; }
TAG="$(constant MAGE_VERSION_MAJOR).$(constant MAGE_VERSION_MINOR).$(constant MAGE_VERSION_RELEASE)$(constant MAGE_VERSION_RELEASE_INFO)"
BUILD_TIME="$(unzip -p "$COMMON" META-INF/MANIFEST.MF | tr -d '\r' | sed -n 's/^Build-Time: //p')"
BUILD="${BUILD:-$TAG ($BUILD_TIME)}"
REVISION="${REVISION:-$(echo "$BUILD_TIME" | tr -cd '0-9' | cut -c1-12)$(printf '%02d' "$BRIDGE_REVISION")}"

mkdir -p "$ROOT/dist" "$ROOT/app/EnginePack"
OUT="$ROOT/dist/engine-$TAG-$REVISION.jar"
python3 -I "$ROOT/scripts/merge-engine-pack.py" "$OUT" "$TAG" "$BUILD" "$REVISION" "$MIN_HOST" \
  "$ROOT/bridge/build/libs/xmage-bridge.jar" "$COMMON" $JARS
cp "$OUT" "$ROOT/app/EnginePack/engine.jar"
python3 -I -c 'import json,sys; print(json.dumps({"tag":sys.argv[1],"build":sys.argv[2],"revision":int(sys.argv[3]),"minHost":int(sys.argv[4])}))' \
  "$TAG" "$BUILD" "$REVISION" "$MIN_HOST" > "$ROOT/app/EnginePack/engine.json"
cp "$ROOT/app/EnginePack/engine.json" "$ROOT/dist/engine-$TAG-$REVISION.json"
echo "Built $OUT ($(wc -c < "$OUT" | tr -d ' ') bytes)"
