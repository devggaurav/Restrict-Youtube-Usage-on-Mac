#!/bin/bash
# Builds StopYouTube.app (menu-bar app) and the root enforcement daemon using swiftc.
# No Xcode project or extra tooling required.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD="$DIR/build"
APP="$BUILD/StopYouTube.app"
ARCH="$(uname -m)"
TARGET="${ARCH}-apple-macosx14.0"

echo "==> Cleaning build dir"
rm -rf "$BUILD"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

SHARED=("$DIR"/Shared/*.swift)

echo "==> Building daemon (stopyoutube-helperd)"
swiftc -swift-version 5 -O -target "$TARGET" \
    "${SHARED[@]}" "$DIR"/Daemon/*.swift \
    -o "$BUILD/stopyoutube-helperd"

echo "==> Building app (StopYouTube)"
swiftc -swift-version 5 -O -target "$TARGET" \
    "${SHARED[@]}" "$DIR"/App/*.swift \
    -o "$APP/Contents/MacOS/StopYouTube"

echo "==> Assembling app bundle"
cp "$DIR/App/Info.plist" "$APP/Contents/Info.plist"
# The daemon binary ships inside the app and is copied into place at install time.
cp "$BUILD/stopyoutube-helperd" "$APP/Contents/Resources/stopyoutube-helperd"
chmod 755 "$APP/Contents/Resources/stopyoutube-helperd"

echo "==> Ad-hoc code signing"
codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || \
    echo "   (codesign skipped/failed — app still runs locally)"

echo ""
echo "Done. Built: $APP"
echo "Run it with:  open \"$APP\""
echo "On first launch it asks for your admin password once to install the daemon."
