#!/bin/sh
set -e
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LIB="${1:-$ROOT/vendor/xmage/xmage/mage-client/lib}"
if [ -z "$JAVA_HOME" ] && [ -d /opt/homebrew/opt/openjdk@21 ]; then
  JAVA_HOME=/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home
fi
exec "${JAVA_HOME:+$JAVA_HOME/bin/}java" -cp "$LIB/*" "$ROOT/bridge/tools/GenerateCardIndex.java" "$ROOT/bridge/src/main/resources/xmagemobile/bridge/cards.tsv.gz"
