# 🎛️ AudioPipe

Модульный конвейер для загрузки, конвертации и каталогизации аудиотеки с единым ядром на Python (`core/`) и двумя независимыми интерфейсами: нативным приложением для macOS (SwiftUI) и веб-интерфейсом (Gradio).

---

## 1. Обновление нативного приложения macOS (`AudioPipe.app`)

После любых изменений в файле интерфейса `native_mac/AudioPipeUI.swift` приложение необходимо перекомпилировать, чтобы правки попали внутрь бандла `.app`.

> **Важно:** Если вы меняли только Python-код внутри `core/` или `cli.py`, перекомпиляция Swift **не требуется** — `AudioPipe.app` подхватит изменения автоматически при следующем запуске задачи.

### Быстрая пересборка (после правок в `AudioPipeUI.swift`)
Выполните в терминале из корневой папки проекта:

```bash
swiftc -parse-as-library native_mac/AudioPipeUI.swift -o AudioPipe.app/Contents/MacOS/AudioPipe
```

### Полная сборка с нуля (если папка `AudioPipe.app` была удалена)
```bash
mkdir -p AudioPipe.app/Contents/MacOS
swiftc -parse-as-library native_mac/AudioPipeUI.swift -o AudioPipe.app/Contents/MacOS/AudioPipe

cat << 'EOF' > AudioPipe.app/Contents/Info.plist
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
</dict>
</plist>
EOF
```

---

## 2. Запуск веб-версии (Gradio)

Веб-интерфейс работает поверх того же самого ядра `core/` и запускается локально в браузере (порт `7860`).

### Запуск из терминала
1. Перейдите в корень проекта и активируйте виртуальное окружение `.venv`:
   ```bash
   cd /Users/ivanbakurevich/Documents/Ect/AudioPipe
   source .venv/bin/activate
   ```
   *(Если `gradio` еще не установлен в новом `.venv`, установите его один раз: `pip install gradio`).*

2. Запустите веб-приложение:
   ```bash
   python app.py
   ```
   Браузер откроется автоматически по адресу `http://127.0.0.1:7860`.

3. **Остановка веб-сервера:** после закрытия вкладки браузера перейдите в окно терминала и нажмите **`Ctrl + C`**, чтобы остановить фоновый процесс Python и освободить порт.
