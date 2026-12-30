#!/bin/bash
set -e

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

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
