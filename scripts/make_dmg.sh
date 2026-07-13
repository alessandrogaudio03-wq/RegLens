#!/bin/bash
#
# make_dmg.sh — build RegLens.app and package it into a distributable DMG.
#
# Run this on macOS (13+, with Xcode 15+ installed):
#
#     ./scripts/make_dmg.sh
#
# Output: dist/RegLens-<version>.dmg
#
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME="RegLens"
VERSION="1.0.0"
BUNDLE_ID="com.reglens.app"   # change to your own reverse-DNS identifier
DIST="dist"
APP="$DIST/$APP_NAME.app"

# ── 1. Build a release binary ────────────────────────────────────────────────
# Try a universal binary (Apple Silicon + Intel); fall back to native arch.
echo "▸ Building release binary…"
if swift build -c release --arch arm64 --arch x86_64 2>/dev/null; then
    BIN=".build/apple/Products/Release/$APP_NAME"
else
    echo "  (universal build unavailable — building for the native architecture)"
    swift build -c release
    BIN=".build/release/$APP_NAME"
fi
[ -f "$BIN" ] || { echo "✗ Build product not found at $BIN"; exit 1; }

# ── 2. Assemble the .app bundle ──────────────────────────────────────────────
echo "▸ Assembling $APP_NAME.app…"
rm -rf "$DIST"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/$APP_NAME"

sed -e "s/__VERSION__/$VERSION/g" \
    -e "s/__BUNDLE_ID__/$BUNDLE_ID/g" \
    packaging/Info.plist > "$APP/Contents/Info.plist"

# ── 3. Icon (sips + iconutil ship with macOS) ────────────────────────────────
if [ -f packaging/icon.png ]; then
    echo "▸ Building app icon…"
    ICONSET="$DIST/$APP_NAME.iconset"
    mkdir -p "$ICONSET"
    for size in 16 32 128 256 512; do
        sips -z "$size" "$size" packaging/icon.png \
            --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
        sips -z "$((size * 2))" "$((size * 2))" packaging/icon.png \
            --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
    done
    iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/$APP_NAME.icns"
    rm -rf "$ICONSET"
fi

# ── 4. Sign (ad-hoc; replace "-" with your Developer ID to notarize) ────────
echo "▸ Code signing (ad-hoc)…"
codesign --force --deep -s - "$APP"

# ── 5. Create the DMG ────────────────────────────────────────────────────────
echo "▸ Creating DMG…"
STAGING="$DIST/dmg-staging"
mkdir -p "$STAGING"
cp -R "$APP" "$STAGING/"
ln -s /Applications "$STAGING/Applications"

DMG="$DIST/$APP_NAME-$VERSION.dmg"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGING" -ov -format UDZO "$DMG"
rm -rf "$STAGING"

echo ""
echo "✓ Done: $DMG"
echo "  Note: the app is ad-hoc signed and not notarized. People who download"
echo "  the DMG may need to right-click the app and choose “Open” on first launch."
