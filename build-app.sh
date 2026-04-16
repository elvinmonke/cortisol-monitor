#!/bin/bash
set -e

APP_NAME="Cortisol Monitor"
BUNDLE_ID="com.elvin.cortisol-monitor"
BUILD_DIR=".build/debug"
APP_DIR="$APP_NAME.app"

echo "Building..."
swift build 2>&1

echo "Creating app bundle..."
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"

cp "$BUILD_DIR/CortisolMonitor" "$APP_DIR/Contents/MacOS/"

cat > "$APP_DIR/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>CortisolMonitor</string>
    <key>CFBundleIdentifier</key>
    <string>com.elvin.cortisol-monitor</string>
    <key>CFBundleName</key>
    <string>Cortisol Monitor</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSCameraUsageDescription</key>
    <string>Cortisol Monitor uses the camera to detect facial expressions and estimate stress levels.</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSSupportsAutomaticTermination</key>
    <true/>
</dict>
</plist>
PLIST

# Sign with camera entitlement
cat > /tmp/cortisol-entitlements.plist << 'ENT'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.device.camera</key>
    <true/>
</dict>
</plist>
ENT

codesign --force --sign - --entitlements /tmp/cortisol-entitlements.plist "$APP_DIR/Contents/MacOS/CortisolMonitor"
codesign --force --sign - --entitlements /tmp/cortisol-entitlements.plist "$APP_DIR"

echo ""
echo "✅ Built: $APP_DIR"
echo "Run with: open \"$APP_DIR\""
