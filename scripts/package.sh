#!/usr/bin/env bash
# Builds MeetingReporter.app (Apple Silicon, ad-hoc signed) plus MeetingReporter-<version>.dmg and .zip into ./dist.
# Usage: scripts/package.sh [version]     (default: 0.1.0)
set -euo pipefail

VERSION="${1:-0.1.0}"
APP="MeetingReporter"
BUNDLE_ID="io.github.meetingreporter.MeetingReporter"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST="$ROOT/dist"
APP_DIR="$DIST/$APP.app"

cd "$ROOT"
rm -rf "$DIST"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"

# Needs the native engines: run scripts/build-native.sh first.
[ -d "$ROOT/Vendor/whisper.xcframework" ] && [ -x "$ROOT/Vendor/bin/llama-server" ] || {
    echo "Vendor/ is missing: run scripts/build-native.sh first." >&2; exit 1; }

swift build -c release --arch arm64
BIN="$(swift build -c release --arch arm64 --show-bin-path)/$APP"
cp "$BIN" "$APP_DIR/Contents/MacOS/$APP"
mkdir -p "$APP_DIR/Contents/Resources/bin"
cp "$ROOT/Vendor/bin/llama-server" "$APP_DIR/Contents/Resources/bin/llama-server"
cp "$ROOT/Resources/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"

cat > "$APP_DIR/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Meeting Reporter</string>
    <key>CFBundleDisplayName</key><string>Meeting Reporter</string>
    <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
    <key>CFBundleExecutable</key><string>$APP</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSMicrophoneUsageDescription</key>
    <string>Meeting Reporter records your voice as one track of the meeting recording. Audio stays on this Mac.</string>
    <key>NSScreenCaptureUsageDescription</key>
    <string>Meeting Reporter records the sound of other call participants. No video is captured. Audio stays on this Mac.</string>
</dict>
</plist>
PLIST

# Ad-hoc signature: free, no Apple Developer ID. Gatekeeper still asks once (see README).
codesign --force --deep --sign - "$APP_DIR"

(cd "$DIST" && ditto -c -k --keepParent "$APP.app" "$APP-$VERSION.zip")

STAGING="$DIST/dmg"
mkdir -p "$STAGING"
cp -R "$APP_DIR" "$STAGING/"
ln -s /Applications "$STAGING/Applications"
hdiutil create -volname "Meeting Reporter" -srcfolder "$STAGING" -ov -format UDZO "$DIST/$APP-$VERSION.dmg" >/dev/null
rm -rf "$STAGING"

echo "Built:"
ls -1 "$DIST"
