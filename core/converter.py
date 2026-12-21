import subprocess
from pathlib import Path
from typing import Generator
from core.utils import clean_path

VIDEO_EXTS = {'.mp4', '.avi', '.mkv', '.mov', '.wmv', '.flv', '.webm'}
AUDIO_EXTS = {'.m4a', '.aac', '.flac', '.wav', '.ogg', '.mp3'}
SUPPORTED_EXTS = VIDEO_EXTS | AUDIO_EXTS


def _build_ffmpeg_cmd(src_file: Path, dst_file: Path, ext_out: str) -> list[str]:
    cmd = ["ffmpeg", "-y", "-i", str(src_file)]
    if src_file.suffix.lower() in VIDEO_EXTS:
        cmd.extend(["-map", "a"])
    if ext_out == "mp3":
        cmd.extend(["-q:a", "0"])
    elif ext_out == "m4a":
        cmd.extend(["-c:a", "aac", "-b:a", "256k"])
    cmd.append(str(dst_file))
    return cmd


def _resolve_output_dir(base_dir: Path, postfix: str, save_in_current: bool) -> Path:
    """Определяет и при необходимости создает директорию назначения."""
    if save_in_current:
        return base_dir
    output_dir = base_dir.parent / f"{base_dir.name}{postfix}"
    output_dir.mkdir(parents=True, exist_ok=True)
    return output_dir


def _collect_files(target: Path, ext_out: str) -> list[Path]:
    """Собирает список файлов для конвертации из директории или проверяет одиночный файл."""
    if target.is_dir():
        return sorted(
            f for f in target.iterdir()
            if f.is_file()
            and f.suffix.lower() in SUPPORTED_EXTS
            and f.suffix.lower() != f".{ext_out}"
        )

    if target.suffix.lower() in SUPPORTED_EXTS and target.suffix.lower() != f".{ext_out}":
        return [target]

    return []


def _convert_single_file(src_file: Path, output_dir: Path, ext_out: str) -> tuple[bool, str]:
    """Конвертирует один файл и возвращает статус (успех/ошибка) и сообщение."""
    out_file = output_dir / f"{src_file.stem}.{ext_out}"
    cmd = _build_ffmpeg_cmd(src_file, out_file, ext_out)
    try:
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return True, f"✓ Готово: {src_file.name} -> {out_file.name}"
    except subprocess.CalledProcessError as e:
        return False, f"✗ Ошибка: {src_file.name} (код возврата {e.returncode})"
    except Exception as e:
        return False, f"✗ Ошибка: {src_file.name} ({e})"


def convert_media_stream(
    input_path: str,
    target_format: str,
    folder_postfix: str,
    save_in_current: bool
) -> Generator[str, None, None]:
    raw_target = clean_path(input_path)
    target = Path(raw_target) if raw_target else None

    if not target or not target.exists():
        yield "Укажите корректный путь к файлу или директории!"
        return

    ext_out = target_format.lower()
    postfix = folder_postfix.strip() if folder_postfix is not None else "_FORMATTED"

    files = _collect_files(target, ext_out)
    if not files:
        yield f"Нет подходящих файлов для конвертации в {target_format}."
        return

    base_dir = target if target.is_dir() else target.parent
    output_dir = _resolve_output_dir(base_dir, postfix, save_in_current)

    logs = [f"Найдено файлов: {len(files)}. Директория сохранения: {output_dir}\n"]
    yield "\n".join(logs)

    success, failed = 0, 0
    total = len(files)

    for idx, src_file in enumerate(files, start=1):
        logs.append(f"[{idx}/{total}] Конвертация: {src_file.name}...")
        yield "\n".join(logs)

        is_ok, message = _convert_single_file(src_file, output_dir, ext_out)
        if is_ok:
            success += 1
        else:
            failed += 1

        logs[-1] = f"[{idx}/{total}] {message}"
        yield "\n".join(logs)

    logs.append(f"\nКонвертация завершена! Успешно: {success}, Ошибок: {failed}")
    yield "\n".join(logs)
