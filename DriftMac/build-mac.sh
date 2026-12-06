#!/bin/bash
# Builds Drift.app (Apple silicon + Intel) and Drift.dmg into DriftMac/build, and copies the .dmg next to START-HERE.txt.
# Runs on macOS with Xcode installed (Xcode 26 for Liquid Glass; older Xcode builds without it).
#   bash DriftMac/build-mac.sh            build
#   INSTALL=1 bash DriftMac/build-mac.sh  build and install to /Applications
# The app's pages (new tab, settings, docs) come from ../Drift/web, the same files Drift for Windows uses.
set -euo pipefail
cd "$(dirname "$0")"

VERSION="${VERSION:-$(sed -n 's:.*<Version>\(.*\)</Version>.*:\1:p' ../Drift/Drift.csproj | head -1)}"
VERSION="${VERSION:-1.0.0}"
BUILD="${BUILD_NUMBER:-1}"

echo "Building Drift for Mac $VERSION ($BUILD)"
swift build -c release --arch arm64 --arch x86_64
BIN_DIR="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)"

rm -rf build
APP=build/Drift.app
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Drift" "$APP/Contents/MacOS/Drift"
sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD/" Resources/Info.plist > "$APP/Contents/Info.plist"
rsync -a --exclude '.DS_Store' ../Drift/web/ "$APP/Contents/Resources/web/"

# App icon from the same logo as Windows
ICONSET=build/AppIcon.iconset
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s ../Drift/Assets/logo.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) ../Drift/Assets/logo.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# Ad-hoc signature (Apple silicon won't run unsigned code). With a Developer ID, set SIGN_IDENTITY to sign properly.
if [ -n "${SIGN_IDENTITY:-}" ]; then
  codesign --force --deep --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
else
  codesign --force --deep --sign - "$APP"
fi
codesign --verify --verbose=2 "$APP"

# Disk image with a shortcut to Applications
STAGE=build/dmg
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "Drift" -srcfolder "$STAGE" -ov -format UDZO "build/Drift-$VERSION-mac.dmg" >/dev/null
rm -rf "$STAGE" "$ICONSET"

# A copy of the .dmg at the top of the folder, next to START-HERE.txt: that's the file to send back.
cp "build/Drift-$VERSION-mac.dmg" "../Drift-$VERSION-mac.dmg"

# INSTALL=1 also puts the app in /Applications to try it (removes the download quarantine on this Mac only).
if [ "${INSTALL:-0}" = "1" ]; then
  rm -rf /Applications/Drift.app
  ditto "$APP" /Applications/Drift.app
  xattr -dr com.apple.quarantine /Applications/Drift.app 2>/dev/null || true
  echo "Installed: /Applications/Drift.app"
fi

ls -lh build
echo "Done: Drift-$VERSION-mac.dmg (next to START-HERE.txt)"
