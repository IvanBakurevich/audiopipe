import subprocess
import time
from pathlib import Path
from typing import Generator
import subprocess
from pathlib import Path
from typing import Generator
from core.utils import clean_path
from core.ytdlp_models import (
    YtDlpDownloadFormat,
    YtDlpDownloadRequest,
    YtDlpTrackNamingPattern,
)

def _sanitize_folder_name(name: str) -> str:
    """Очищает имя подпапки от недопустимых в файловой системе символов."""
    cleaned = "".join("_" if ch in '\\/:*?"<>|' else ch for ch in name).strip()
    return cleaned or "Playlist"

def _resolve_target_directory(request: YtDlpDownloadRequest) -> Path:
    """Определяет и создает итоговую директорию сохранения."""
    raw_out = clean_path(request.output_dir)
    base_dir = Path(raw_out) if raw_out else Path.home() / "Downloads"

    if request.create_subfolder and request.subfolder_name.strip():
        safe_folder = _sanitize_folder_name(request.subfolder_name)
        target_dir = base_dir / safe_folder
    else:
        target_dir = base_dir

    target_dir.mkdir(parents=True, exist_ok=True)
    return target_dir

def _format_file_size(size_bytes: int) -> str:
    """Форматирует размер файла в читаемый вид (КБ / МБ / ГБ)."""
    if size_bytes <= 0:
        return "размер неизвестен"
    mb = size_bytes / (1024 * 1024)
    if mb >= 1024:
        return f"{mb / 1024:.2f} ГБ"
    if mb >= 1:
        return f"{mb:.1f} МБ"
    return f"{size_bytes / 1024:.0f} КБ"

def _get_expected_extension(download_format: YtDlpDownloadFormat) -> str:
    """Возвращает ожидаемое расширение файла для выбранного формата."""
    match download_format:
        case YtDlpDownloadFormat.MP3_BEST:
            return ".mp3"
        case YtDlpDownloadFormat.M4A_BEST:
            return ".m4a"
        case YtDlpDownloadFormat.MP4_BEST | YtDlpDownloadFormat.MP4_1080:
            return ".mp4"

def _build_ytdlp_download_cmd(
    url: str,
    target_dir: Path,
    index: int,
    request: YtDlpDownloadRequest,
) -> list[str]:
    """Собирает команду yt-dlp для скачивания одного трека или видео."""
    if request.naming_pattern == YtDlpTrackNamingPattern.INDEX_TITLE:
        out_template = str(target_dir / f"{index:03d} - %(title)s.%(ext)s")
    else:
        out_template = str(target_dir / "%(title)s.%(ext)s")

    cmd = [
        "yt-dlp",
        "--no-playlist",
        "--no-warnings",
        "--no-overwrites",
        "--print",
        "after_move:%(filepath)s",
        "-o",
        out_template,
    ]

    match request.format:
        case YtDlpDownloadFormat.MP3_BEST:
            cmd.extend([
                "-x",
                "--audio-format", "mp3",
                "--audio-quality", "0",
                "--embed-metadata",
            ])
        case YtDlpDownloadFormat.M4A_BEST:
            cmd.extend([
                "-f", "bestaudio[ext=m4a]/bestaudio",
                "-x",
                "--audio-format", "m4a",
                "--embed-metadata",
            ])
        case YtDlpDownloadFormat.MP4_BEST:
            cmd.extend([
                "-f", "bv*[ext=mp4]+ba[ext=m4a]/b[ext=mp4]/bv*+ba/b",
                "--merge-output-format", "mp4",
            ])
        case YtDlpDownloadFormat.MP4_1080:
            cmd.extend([
                "-f", "bv*[height<=1080][ext=mp4]+ba[ext=m4a]/b[height<=1080][ext=mp4]/bv*[height<=1080]+ba/b",
                "--merge-output-format", "mp4",
            ])

    cmd.append(url)
    return cmd

def download_ytdlp_stream(request: YtDlpDownloadRequest) -> Generator[str, None, None]:
    """Потоково скачивает выбранные треки и возвращает накопительный лог."""
    items = [item for item in request.items if item.url and item.url.strip()]
    if not items:
        yield "⚠️ Список треков для загрузки пуст."
        return

    target_dir = _resolve_target_directory(request)
    expected_ext = _get_expected_extension(request.format)
    total = len(items)
    success, skipped, failed = 0, 0, 0

    logs = [
        f"📁 Директория сохранения: {target_dir}",
        f"📊 Выбрано к загрузке: {total}\n",
    ]
    yield "\n".join(logs)

    try:
        for idx, item in enumerate(items, start=1):
            display_title = item.title.strip() or item.url
            logs.append(f"[{idx}/{total}] ⬇️ Скачивание: {display_title}...")
            yield "\n".join(logs)

            start_ts = time.time()
            cmd = _build_ytdlp_download_cmd(item.url.strip(), target_dir, idx, request)
            proc = subprocess.run(cmd, capture_output=True, text=True, check=False)

            if proc.returncode == 0:
                saved_lines = [
                    line.strip()
                    for line in proc.stdout.splitlines()
                    if line.strip() and not line.startswith("[")
                ]
                saved_path = Path(saved_lines[-1]) if saved_lines else None
                file_label = saved_path.name if saved_path else display_title

                # Если файл существовал до запуска команды (mtime < start_ts) — сработал --no-overwrites
                is_skipped = (
                    saved_path is not None
                    and saved_path.exists()
                    and saved_path.stat().st_mtime < start_ts
                )

                if is_skipped:
                    skipped += 1
                    logs.append(f"[{idx}/{total}] ⏭ Пропущено (уже существует): {file_label}")
                else:
                    success += 1
                    if saved_path and saved_path.exists():
                        size_str = _format_file_size(saved_path.stat().st_size)
                        actual_ext = saved_path.suffix.lower()
                        fallback_note = ""
                        if actual_ext != expected_ext:
                            fallback_note = f" ⚠️ [формат {actual_ext.lstrip('.').upper()} вместо {expected_ext.lstrip('.').upper()}]"
                        logs.append(f"[{idx}/{total}] ✓ Готово: {file_label} ({size_str}){fallback_note}")
                    else:
                        logs.append(f"[{idx}/{total}] ✓ Готово: {display_title}")
            else:
                failed += 1
                err_line = ""
                for line in reversed(proc.stderr.splitlines()):
                    if "ERROR:" in line:
                        err_line = line.split("ERROR:", 1)[-1].strip()
                        break
                reason = f" — {err_line}" if err_line else ""
                logs.append(f"[{idx}/{total}] ✗ Ошибка: {display_title}{reason}")

            yield "\n".join(logs)

    except KeyboardInterrupt:
        logs.append(
            f"\n⏹ Загрузка остановлена пользователем! Скачано: {success}, Пропущено: {skipped}, Ошибок: {failed}"
        )
        yield "\n".join(logs)
        return

    logs.append(f"\n✅ Загрузка завершена! Скачано: {success}, Пропущено: {skipped}, Ошибок: {failed}")
    yield "\n".join(logs)
