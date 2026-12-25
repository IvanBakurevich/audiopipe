import json
import re
import shutil
from dataclasses import dataclass
from pathlib import Path
from core.config import AUDIO_EXTS, MEDIA_EXTENSIONS, VIDEO_EXTENSIONS, DEFAULT_ENUMERATE_POSTFIX, MediaFileFilter
from core.utils import build_output_dir_path, clean_path

# Константа для [PRIMARY] без явного номера: ставим большое число,
# чтобы явно пронумерованные [PRIMARY-1], [PRIMARY-2] всегда шли впереди.
DEFAULT_PRIMARY_ORDER = 999_999
UNDO_FILENAME = ".audiopipe_undo.json"

# 1. Регулярка для приоритетного тега в самом начале имени:
# ^\[PRIMARY          -> начинается с "[PRIMARY" (регистр не важен)
# (?:[\s_-]*(\d+))?   -> необязательный разделитель (-, _ или пробел) и явный номер порядка (например, "-1", "-2")
# \]\s*               -> закрывающая скобка "]" и пробелы после нее
# (.+)$               -> остальная часть имени файла
PRIMARY_TAG_PATTERN = re.compile(r'^\[PRIMARY(?:[\s_-]*(\d+))?\]\s*(.+)$', re.IGNORECASE)

# 2. Регулярка для числового префикса (например, "000 - Track" или альбомного "11 - Tragic Endings"):
# ^(\d+)              -> одна или более цифр в начале строки
# \s*-\s*             -> дефис с любым количеством пробелов вокруг
# (.+)$               -> чистое название трека после дефиса
NUMERIC_PREFIX_PATTERN = re.compile(r'^(\d+)\s*-\s*(.+)$')


@dataclass
class TrackItem:
    path: Path
    priority_group: int  # 0 = высший приоритет ([PRIMARY...] или 000), 1 = обычный номер, 2 = без номера
    order_num: int       # Число для сортировки внутри группы
    clean_name: str      # Очищенное название трека без тегов и старых цифр


def _resolve_allowed_extensions(file_filter: MediaFileFilter | str) -> set[str]:
    """Определяет набор расширений на основе выбора в интерфейсе."""
    filter_enum = MediaFileFilter(file_filter)
    if filter_enum == MediaFileFilter.ALL_AUDIO:
        return AUDIO_EXTS
    if filter_enum == MediaFileFilter.ALL_VIDEO:
        return VIDEO_EXTENSIONS
    if filter_enum == MediaFileFilter.ALL_MEDIA:
        return MEDIA_EXTENSIONS
    return {f".{filter_enum.value}"}



def _strip_numeric_prefix(title: str) -> str:
    """Если в начале названия есть 'цифры - ', вырезает их и возвращает чистое имя."""
    match = NUMERIC_PREFIX_PATTERN.match(title)
    return match.group(2).strip() if match else title.strip()


def _parse_track_metadata(file_path: Path) -> TrackItem:
    """Разбирает имя файла и определяет группу приоритета, порядок и чистое название."""
    stem = file_path.stem

    # Шаг 1: Проверяем наличие тега [PRIMARY] или [PRIMARY-N]
    primary_match = PRIMARY_TAG_PATTERN.match(stem)
    if primary_match:
        raw_order = primary_match.group(1)
        remainder = primary_match.group(2).strip()

        # Если после [PRIMARY] идет альбомный номер (например "[PRIMARY] 8 - River"),
        # вычищаем "8 - " из названия, но НЕ используем 8 как порядок сортировки.
        clean_title = _strip_numeric_prefix(remainder)
        order_num = int(raw_order) if raw_order is not None else DEFAULT_PRIMARY_ORDER
        return TrackItem(path=file_path, priority_group=0, order_num=order_num, clean_name=clean_title)

    # Шаг 2: Проверяем наличие обычного числового префикса (000 - ..., 18 - Castle)
    num_match = NUMERIC_PREFIX_PATTERN.match(stem)
    if num_match:
        num = int(num_match.group(1))
        clean_title = num_match.group(2).strip()
        # Префикс 000 попадает в приоритетную группу (0) наравне с обычным [PRIMARY]
        if num == 0:
            return TrackItem(path=file_path, priority_group=0, order_num=DEFAULT_PRIMARY_ORDER, clean_name=clean_title)
        return TrackItem(path=file_path, priority_group=1, order_num=num, clean_name=clean_title)

    # Шаг 3: Файл без тегов и префиксов
    return TrackItem(path=file_path, priority_group=2, order_num=0, clean_name=stem)


def _collect_and_sort_tracks(input_dir: Path, allowed_exts: set[str]) -> list[TrackItem]:
    """Собирает подходящие файлы и сортирует их по приоритету, номеру и алфавиту."""
    tracks = [
        _parse_track_metadata(f)
        for f in input_dir.iterdir()
        if f.is_file() and f.suffix.lower() in allowed_exts
    ]
    tracks.sort(key=lambda t: (t.priority_group, t.order_num, t.clean_name.lower()))
    return tracks


def _build_preview_lines(tracks: list[TrackItem]) -> list[str]:
    """Формирует список строк для журнала: итоговое имя и исходное (если оно изменилось)."""
    lines = []
    for idx, track in enumerate(tracks, start=1):
        new_name = f"{idx:03d} - {track.clean_name}{track.path.suffix.lower()}"
        if new_name != track.path.name:
            lines.append(f"{new_name}   ⬅   ({track.path.name})")
        else:
            lines.append(f"{new_name}")
    return lines


def _save_undo_manifest(target_dir: Path, rename_map: dict[str, str]) -> None:
    """Сохраняет скрытый JSON-журнал соответствия {новое_имя: старое_имя}."""
    manifest_path = target_dir / UNDO_FILENAME
    with open(manifest_path, "w", encoding="utf-8") as f:
        json.dump(rename_map, f, ensure_ascii=False, indent=2)


def _execute_file_operations(tracks: list[TrackItem], input_dir: Path, postfix: str, save_in_current: bool) -> Path:
    """Выполняет реальное переименование на месте или копирование в новую папку."""
    if save_in_current:
        output_dir = input_dir
        rename_map: dict[str, str] = {}

        # Проход 1: временные имена (защита от конфликтов перезаписи)
        temp_items = []
        for idx, track in enumerate(tracks, start=1):
            temp_path = output_dir / f"__tmp_audiopipe_{idx:04d}_{track.path.name}"
            track.path.rename(temp_path)
            temp_items.append((idx, temp_path, track))

        # Проход 2: финальные имена + запись карты для отката
        for idx, temp_path, track in temp_items:
            new_name = f"{idx:03d} - {track.clean_name}{track.path.suffix.lower()}"
            temp_path.rename(output_dir / new_name)
            if new_name != track.path.name:
                rename_map[new_name] = track.path.name

        if rename_map:
            _save_undo_manifest(output_dir, rename_map)
    else:
        output_dir = build_output_dir_path(input_dir, postfix, DEFAULT_ENUMERATE_POSTFIX)
        output_dir.mkdir(parents=True, exist_ok=True)
        for idx, track in enumerate(tracks, start=1):
            new_name = f"{idx:03d} - {track.clean_name}{track.path.suffix.lower()}"
            shutil.copy2(track.path, output_dir / new_name)

    return output_dir


def undo_last_renaming(folder_path: str) -> str:
    """Откатывает последнее переименование в указанной директории по скрытому журналу."""
    raw_path = clean_path(folder_path)
    target_dir = Path(raw_path) if raw_path else None

    if not target_dir or not target_dir.is_dir():
        return "⚠️ Укажите корректный путь к директории!"

    manifest_path = target_dir / UNDO_FILENAME
    if not manifest_path.exists():
        return "ℹ️ В этой директории нет истории переименований для отката."

    try:
        with open(manifest_path, "r", encoding="utf-8") as f:
            rename_map: dict[str, str] = json.load(f)
    except Exception as e:
        return f"❌ Не удалось прочитать файл журнала отката: {e}"

    if not rename_map:
        manifest_path.unlink(missing_ok=True)
        return "ℹ️ Журнал отката пуст."

    # Двухпроходный откат (защита от пересечения имен при возврате)
    temp_restore = []
    missing_files = []

    for idx, (current_name, original_name) in enumerate(rename_map.items(), start=1):
        current_file = target_dir / current_name
        if current_file.exists():
            temp_file = target_dir / f"__tmp_undo_{idx:04d}_{current_name}"
            current_file.rename(temp_file)
            temp_restore.append((temp_file, original_name, current_name))
        else:
            missing_files.append(current_name)

    restored_logs = []
    for temp_file, original_name, current_name in temp_restore:
        temp_file.rename(target_dir / original_name)
        restored_logs.append(f"{original_name}   ⬅   (было: {current_name})")

    # Удаляем использованный журнал отката
    manifest_path.unlink(missing_ok=True)

    report = f"↩️ Откат выполнен! Восстановлено файлов: {len(restored_logs)}\n📁 Директория: {target_dir}\n\n"
    report += "\n".join(restored_logs)

    if missing_files:
        report += "\n\n⚠️ Не найдены (возможно, были удалены или переименованы вручную):\n" + "\n".join(missing_files)

    return report


def format_track_numbers(
    folder_path: str,
    file_filter: str,
    folder_postfix: str,
    save_in_current: bool = False,
    dry_run: bool = False
) -> str:
    raw_path = clean_path(folder_path)
    input_dir = Path(raw_path) if raw_path else None

    if not input_dir or not input_dir.is_dir():
        return "Укажите корректный путь к существующей директории!"

    allowed_exts = _resolve_allowed_extensions(file_filter)
    tracks = _collect_and_sort_tracks(input_dir, allowed_exts)

    if not tracks:
        return f"⚠️ В директории не найдено файлов под фильтр «{file_filter}»."

    postfix = folder_postfix.strip() if folder_postfix is not None else DEFAULT_ENUMERATE_POSTFIX
    preview_lines = _build_preview_lines(tracks)
    full_list_text = "\n".join(preview_lines)

    # Режим предпросмотра (Dry Run) — ничего на диске не меняем
    if dry_run:
        target_dir_preview = input_dir if save_in_current else build_output_dir_path(input_dir, postfix, DEFAULT_ENUMERATE_POSTFIX)
        return (
            f"🔍 РЕЖИМ ПРЕДПРОСМОТРА (файлы на диске не изменены)\n"
            f"📁 Целевая папка: {target_dir_preview}\n"
            f"📊 Всего треков к обработке: {len(tracks)}\n\n"
            f"{full_list_text}"
        )

    # Реальная обработка файлов
    output_dir = _execute_file_operations(tracks, input_dir, postfix, save_in_current)
    action_label = "Переименовано на месте (доступен откат)" if save_in_current else "Скопировано в новую папку"

    return (
        f"✅ {action_label}: {len(tracks)} треков\n"
        f"📁 Директория: {output_dir}\n\n"
        f"{full_list_text}"
    )
