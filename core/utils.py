import os
import subprocess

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