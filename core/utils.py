from enum import StrEnum
import os
from pathlib import Path
import subprocess
from typing import overload

from core.config import DEFAULT_CONTENT_DIR, ENV_PATH


def clean_path(path_str: str) -> str:
    """Очистка пути от лишних кавычек и пробелов при перетаскивании из Finder"""
    if not path_str:
        return ""
    return path_str.replace('\\ ', ' ').strip().strip("'\"")

def ensure_default_dir() -> str:
    """Гарантирует существование дефолтной директории контента и возвращает её путь"""
    os.makedirs(DEFAULT_CONTENT_DIR, exist_ok=True)
    return DEFAULT_CONTENT_DIR

def pick_file() -> str:
    start_dir = ensure_default_dir()
    script = f'POSIX path of (choose file with prompt "Выберите файл" default location POSIX file "{start_dir}")'
    res = subprocess.run(["osascript", "-e", script], capture_output=True, text=True)
    return res.stdout.strip()


def pick_folder() -> str:
    start_dir = ensure_default_dir()
    script = f'POSIX path of (choose folder with prompt "Выберите папку" default location POSIX file "{start_dir}")'
    res = subprocess.run(["osascript", "-e", script], capture_output=True, text=True)
    return res.stdout.strip()

def load_env_config() -> dict[str, str]:
    """Читает пары KEY=VALUE из файла .env в корне проекта."""
    env_path = ENV_PATH
    if not env_path.is_file():
        return {}

    result: dict[str, str] = {}
    for line in env_path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        result[key.strip()] = value.strip().strip("'\"")
    return result

def build_output_dir_path(input_dir: Path, postfix: str, default_postfix: str) -> Path:
    """Формирует путь к новой директории с умным добавлением пробела перед суффиксом."""
    clean_postfix = postfix.strip()
    if not clean_postfix:
        folder_name = f"{input_dir.name} {default_postfix}"
    elif clean_postfix.startswith(("_", "-", ".")):
        folder_name = f"{input_dir.name}{clean_postfix}"
    else:
        folder_name = f"{input_dir.name} {clean_postfix}"
    return input_dir.parent / folder_name

@overload
def _parse_enum_arg[T: StrEnum](enum_cls: type[T], raw_value: T, label: str) -> tuple[T, None]: ...
@overload
def _parse_enum_arg[T: StrEnum](enum_cls: type[T], raw_value: str, label: str) -> tuple[T, None] | tuple[None, str]: ...

def _parse_enum_arg[T: StrEnum](enum_cls: type[T], raw_value: str | T, label: str) -> tuple[T | None, str | None]:
    """Возвращает (значение_enum, None) при успехе или (None, текст_ошибки) при провале."""
    try:
        return enum_cls(raw_value), None
    except ValueError:
        valid = ", ".join(item.value for item in enum_cls)
        return None, f"Недопустимое значение для «{label}»: {raw_value}. Ожидалось: {valid}"
