import os
import subprocess

from core.config import DEFAULT_CONTENT_DIR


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
