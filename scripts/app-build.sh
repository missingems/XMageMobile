#!/bin/sh
# Builds the app for the simulator (or "device") one build at a time, with one shared DerivedData for every worktree.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode 27.1 Public.app/Contents/Developer}"
DD="$HOME/Library/Developer/Xcode/DerivedData/XMageMobile-claude"
CONFIG="${CONFIG:-Debug}"
if [ "$1" = device ]; then DEST="generic/platform=iOS"; else DEST="generic/platform=iOS Simulator"; fi
mkdir -p "$DD"
if [ -z "$XM_LOCKED" ]; then XM_LOCKED=1 exec lockf -k "$DD/.build-lock" "$0" "$@"; fi
[ -f "$ROOT/app/EnginePack/engine.jar" ] || "$ROOT/scripts/build-engine-pack.sh"
cd "$ROOT/app" && xcodegen generate --quiet
LOG="$ROOT/app/.build.log"
if xcodebuild build -project XMageMobile.xcodeproj -scheme XMageMobile -configuration "$CONFIG" -destination "$DEST" \
  -derivedDataPath "$DD" ARCHS=arm64 -quiet > "$LOG" 2>&1; then
  PRODUCT="$DD/Build/Products/$CONFIG-$([ "$1" = device ] && echo iphoneos || echo iphonesimulator)/XMage.app"
  OUT="$ROOT/app/.product/$([ "$1" = device ] && echo device || echo sim)"
  rm -rf "$OUT" && mkdir -p "$OUT" && cp -Rc "$PRODUCT" "$OUT/"
  echo "BUILD OK $OUT/XMage.app"
else
  grep -E "error:|warning: unre|Undefined|ld:" "$LOG" | sort -u | head -40; echo "BUILD FAILED (log: $LOG)"; exit 1
fi
