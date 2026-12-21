#!/bin/bash
set -e

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_BUNDLE="$PROJECT_ROOT/AudioPipe.app"
RESOURCES_DIR="$APP_BUNDLE/Contents/Resources"
EMBEDDED_CORE="$RESOURCES_DIR/python_core"

# Очищаем старую сборку, чтобы внутри бандла не оставалось удаленных или устаревших файлов
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$EMBEDDED_CORE"

# 1. Компилируем Swift-интерфейс
swiftc -parse-as-library "$PROJECT_ROOT/native_mac/"*.swift "$PROJECT_ROOT/native_mac/Tabs/"*.swift -o "$APP_BUNDLE/Contents/MacOS/AudioPipe"

# 2. Копируем иконку приложения
cp "$PROJECT_ROOT/assets/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"

# 3. Зашиваем актуальные cli.py и core/ внутрь бандла (без кэша __pycache__)
cp "$PROJECT_ROOT/cli.py" "$EMBEDDED_CORE/cli.py"
rsync -a --exclude="__pycache__" --exclude="*.pyc" "$PROJECT_ROOT/core" "$EMBEDDED_CORE/"

# 4. Генерируем Info.plist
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
echo "AudioPipe.app успешно собран"
