import subprocess
from pathlib import Path
from typing import Generator
from core.config import AUDIO_EXTS, MediaFileFilter, MEDIA_EXTENSIONS, VIDEO_EXTENSIONS, DEFAULT_CONVERT_POSTFIX
from core.utils import build_output_dir_path, clean_path


def _resolve_allowed_extensions(file_filter: MediaFileFilter) -> set[str]:
    """Определяет набор допустимых расширений на основе выбранного фильтра."""
    match file_filter:
        case MediaFileFilter.ALL_AUDIO:
            return AUDIO_EXTS
        case MediaFileFilter.ALL_VIDEO:
            return VIDEO_EXTENSIONS
        case MediaFileFilter.ALL_MEDIA:
            return MEDIA_EXTENSIONS
        case _:
            return {f".{file_filter.value}"}


def _build_ffmpeg_cmd(src_file: Path, dst_file: Path, ext_out: str) -> list[str]:
    cmd = ["ffmpeg", "-y", "-i", str(src_file)]
    if src_file.suffix.lower() in VIDEO_EXTENSIONS:
        cmd.extend(["-map", "a"])
    if ext_out == "mp3":
        cmd.extend(["-q:a", "0"])
    elif ext_out == "m4a":
        cmd.extend(["-c:a", "aac", "-b:a", "256k"])
    cmd.append(str(dst_file))
    return cmd


def _resolve_output_dir(base_dir: Path, postfix: str, save_in_current: bool, dry_run: bool = False) -> Path:
    """Определяет и при необходимости создает директорию назначения."""
    if save_in_current:
        return base_dir
    output_dir = build_output_dir_path(base_dir, postfix, DEFAULT_CONVERT_POSTFIX)
    if not dry_run:
        output_dir.mkdir(parents=True, exist_ok=True)
    return output_dir


def _collect_files(target: Path, ext_out: str, allowed_exts: set[str]) -> list[Path]:
    """Собирает список файлов для конвертации из директории или проверяет одиночный файл."""
    if target.is_dir():
        return sorted(
            f for f in target.iterdir()
            if f.is_file()
            and f.suffix.lower() in allowed_exts
            and f.suffix.lower() != f".{ext_out}"
        )

    if target.suffix.lower() in MEDIA_EXTENSIONS and target.suffix.lower() != f".{ext_out}":
        return [target]

    return []


def _convert_single_file(
    src_file: Path,
    output_dir: Path,
    ext_out: str,
    delete_source: bool,
) -> tuple[bool, str]:
    """Конвертирует один файл, при необходимости удаляет исходник и возвращает статус."""
    out_file = output_dir / f"{src_file.stem}.{ext_out}"
    cmd = _build_ffmpeg_cmd(src_file, out_file, ext_out)
    try:
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

        deleted_note = ""
        if delete_source and out_file.exists() and out_file.stat().st_size > 0:
            if src_file.resolve() != out_file.resolve():
                src_file.unlink()
                deleted_note = " (исходник удален)"

        return True, f"✓ Готово: {src_file.name} -> {out_file.name}{deleted_note}"
    except subprocess.CalledProcessError as e:
        return False, f"✗ Ошибка: {src_file.name} (код возврата {e.returncode})"
    except Exception as e:
        return False, f"✗ Ошибка: {src_file.name} ({e})"


def convert_media_stream(
    input_path: str,
    target_format: str,
    folder_postfix: str,
    save_in_current: bool,
    file_filter: MediaFileFilter | str = MediaFileFilter.ALL_AUDIO,
    delete_source: bool = False,
    dry_run: bool = False,
) -> Generator[str, None, None]:
    raw_target = clean_path(input_path)
    target = Path(raw_target) if raw_target else None

    if not target or not target.exists():
        yield "Укажите корректный путь к файлу или директории!"
        return

    try:
        filter_enum = MediaFileFilter(file_filter)
    except ValueError:
        valid_filters = ", ".join(item.value for item in MediaFileFilter)
        yield f"Недопустимый фильтр файлов: {file_filter}. Ожидалось: {valid_filters}"
        return

    ext_out = target_format.lower()
    postfix = folder_postfix.strip() if folder_postfix is not None else DEFAULT_CONVERT_POSTFIX
    allowed_exts = _resolve_allowed_extensions(filter_enum)

    files = _collect_files(target, ext_out, allowed_exts)
    if not files:
        yield f"Нет подходящих файлов для конвертации в {target_format}."
        return

    base_dir = target if target.is_dir() else target.parent
    output_dir = _resolve_output_dir(base_dir, postfix, save_in_current, dry_run=dry_run)

    # Режим предпросмотра (Dry Run) — ничего на диске не меняем
    if dry_run:
        delete_hint = " 🗑️ [исходник будет удален]" if delete_source else ""
        preview_lines = [
            f"[{idx}/{len(files)}] {src.name}   ➡   {src.stem}.{ext_out}{delete_hint}"
            for idx, src in enumerate(files, start=1)
        ]
        yield (
            f"🔍 РЕЖИМ ПРЕДПРОСМОТРА (файлы на диске не изменены)\n"
            f"📁 Целевая папка: {output_dir}\n"
            f"📊 Файлов к конвертации: {len(files)}\n\n"
            + "\n".join(preview_lines)
        )
        return

    logs = [f"Найдено файлов: {len(files)}. Директория сохранения: {output_dir}\n"]
    yield "\n".join(logs)

    success, failed = 0, 0
    total = len(files)

    for idx, src_file in enumerate(files, start=1):
        logs.append(f"[{idx}/{total}] Конвертация: {src_file.name}...")
        yield "\n".join(logs)

        is_ok, message = _convert_single_file(src_file, output_dir, ext_out, delete_source)
        if is_ok:
            success += 1
        else:
            failed += 1

        logs[-1] = f"[{idx}/{total}] {message}"
        yield "\n".join(logs)

    logs.append(f"\nКонвертация завершена! Успешно: {success}, Ошибок: {failed}")
    yield "\n".join(logs)
