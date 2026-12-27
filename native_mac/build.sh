#!/bin/bash
set -e

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_BUNDLE="$PROJECT_ROOT/AudioPipe.app"
RESOURCES_DIR="$APP_BUNDLE/Contents/Resources"
EMBEDDED_CORE="$RESOURCES_DIR/python_core"
EMBEDDED_DEPS="$EMBEDDED_CORE/deps"

PYTHON_BIN="${PROJECT_ROOT}/.venv/bin/python"
if [ ! -x "$PYTHON_BIN" ]; then
    PYTHON_BIN="$(which python3)"
fi

# 0. Обновляем карту навигации для Cursor (sourcekit-lsp)
#todo Package.swift заменен из-за бесконечной индексации проекта, нагружая CPU. Баг sourcekit-lsp при вложенном Package.swift без зависимостей?
"$PYTHON_BIN" -c '
import glob, json, os
root = "'"$PROJECT_ROOT"'"
sdk = os.popen("xcrun --show-sdk-path").read().strip()
files = sorted(glob.glob(f"{root}/native_mac/**/*.swift", recursive=True))
args = ["swiftc", "-parse-as-library", "-sdk", sdk] + files
with open(f"{root}/native_mac/compile_commands.json", "w") as out:
    json.dump([{"directory": root, "file": f, "arguments": args} for f in files], out, indent=2)
'


# Очищаем старую сборку
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$EMBEDDED_DEPS"

# 1. Компилируем все модули SwiftUI
SWIFT_FILES=$(find "$PROJECT_ROOT/native_mac" -not -path "*/.build/*" -name "*.swift" ! -name "Package.swift")
swiftc -parse-as-library $SWIFT_FILES -o "$APP_BUNDLE/Contents/MacOS/AudioPipe"

# 2. Копируем иконку приложения
cp "$PROJECT_ROOT/assets/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"

# 3. Зашиваем актуальные cli.py и core/ внутрь бандла
cp "$PROJECT_ROOT/cli.py" "$EMBEDDED_CORE/cli.py"
rsync -a --exclude="__pycache__" --exclude="*.pyc" "$PROJECT_ROOT/core" "$EMBEDDED_CORE/"

# 4. Упаковываем Python-зависимости для модуля YellowWave внутрь бандла
"$PYTHON_BIN" -m pip install --quiet --target "$EMBEDDED_DEPS" requests pycryptodome mutagen

# 5. Генерируем Info.plist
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
