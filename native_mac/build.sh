#!/bin/bash
set -e

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_BUNDLE="$PROJECT_ROOT/AudioPipe.app"

mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

swiftc -parse-as-library "$PROJECT_ROOT/native_mac/"*.swift "$PROJECT_ROOT/native_mac/Tabs/"*.swift -o "$APP_BUNDLE/Contents/MacOS/AudioPipe"
cp "$PROJECT_ROOT/assets/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"

cat << 'EOF' > "$APP_BUNDLE/Contents/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://apple.com">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>AudioPipe</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.audiopipe</string>
    <key>CFBundleName</key>
    <string>AudioPipe</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
</dict>
</plist>
EOF

touch "$APP_BUNDLE"
echo "AudioPipe.app успешно собран!"
