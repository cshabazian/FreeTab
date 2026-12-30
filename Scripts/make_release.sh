#!/bin/bash
#
# FreeTab release packaging script.
# Builds FreeTab.app (and optionally a .dmg) from source.
#
# Usage:
#   Scripts/make_release.sh          # build FreeTab.app into build/
#   Scripts/make_release.sh --dmg    # also create dist/FreeTab-<version>.dmg
#
# Environment:
#   SIGN_IDENTITY   Code-signing identity (default: "-" for an ad-hoc
#                   signature). Use a stable certificate name (see
#                   BUILDING.md) so macOS privacy grants — Accessibility,
#                   Screen Recording — persist across rebuilds.
#
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Packaging/Info.plist)"
BUILD_DIR="$ROOT/build"
APP="$BUILD_DIR/FreeTab.app"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"

echo "==> Building FreeTab $VERSION (release)"
swift build -c release

echo "==> Assembling FreeTab.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/FreeTab "$APP/Contents/MacOS/FreeTab"
chmod +x "$APP/Contents/MacOS/FreeTab"
cp Packaging/Info.plist "$APP/Contents/Info.plist"

# App icon (.icns) at all standard sizes, generated from the source PNG.
# iconutil requires the directory to carry the .iconset extension.
TMPROOT="$(mktemp -d)"
ICONSET="$TMPROOT/FreeTab.iconset"
mkdir -p "$ICONSET"
trap 'rm -rf "$TMPROOT"' EXIT
for s in 16 32 128 256 512; do
  sips -z "$s" "$s" Packaging/FreeTab.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z "$((s * 2))" "$((s * 2))" Packaging/FreeTab.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# Menu-bar icon: 36x36 backing for the 18pt status-item slot (crisp on retina).
sips -z 36 36 Packaging/FreeTab.png --out "$APP/Contents/Resources/FreeTab.png" >/dev/null

echo "==> Code signing with identity: $SIGN_IDENTITY"
codesign --force --sign "$SIGN_IDENTITY" "$APP"
codesign --verify --verbose=1 "$APP"

if [[ "${1:-}" == "--dmg" ]]; then
  echo "==> Creating dist/FreeTab-$VERSION.dmg"
  mkdir -p dist
  STAGE="$BUILD_DIR/dmg_stage"
  rm -rf "$STAGE"
  mkdir -p "$STAGE"
  cp -R "$APP" "$STAGE/"
  ln -s /Applications "$STAGE/Applications"
  rm -f "dist/FreeTab-$VERSION.dmg"
  hdiutil create -volname "FreeTab" -srcfolder "$STAGE" -ov -format UDZO "dist/FreeTab-$VERSION.dmg"
  rm -rf "$STAGE"
fi

echo "==> Done: $APP"
