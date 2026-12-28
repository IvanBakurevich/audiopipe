import json
import subprocess
import uuid
from typing import Optional
from core.ytdlp_models import (
    YtDlpResolveResponse,
    YtDlpSearchSource,
    YtDlpTrackItem,
)


def _format_duration(seconds_raw: Optional[int | float]) -> str:
    """Форматирует длительность из секунд в строку MM:SS или HH:MM:SS."""
    if seconds_raw is None:
        return "--:--"
    total_sec = int(seconds_raw)
    if total_sec <= 0:
        return "--:--"
    hours, remainder = divmod(total_sec, 3600)
    minutes, seconds = divmod(remainder, 60)
    if hours > 0:
        return f"{hours}:{minutes:02d}:{seconds:02d}"
    return f"{minutes:02d}:{seconds:02d}"


def _detect_source_badge(entry: dict, fallback_url: str = "") -> str:
    """Определяет короткий бейдж источника ('YT' или 'SC') по полям метаданных."""
    extractor = str(entry.get("extractor_key") or entry.get("extractor") or "").lower()
    url_hint = str(entry.get("webpage_url") or entry.get("url") or fallback_url).lower()

    if "soundcloud" in extractor or "soundcloud.com" in url_hint:
        return "SC"
    return "YT"


def _extract_entry_url(entry: dict, fallback_url: str = "") -> str:
    """Извлекает прямую воспроизводимую ссылку на трек/видео из записи yt-dlp."""
    webpage_url = entry.get("webpage_url")
    if isinstance(webpage_url, str) and webpage_url.startswith("http"):
        return webpage_url

    raw_url = entry.get("url")
    if isinstance(raw_url, str):
        if raw_url.startswith("http"):
            return raw_url
        # Для flat-playlist YouTube часто отдает только 11-символьный video_id в поле url
        if len(raw_url) == 11 and "soundcloud" not in str(entry.get("extractor", "")).lower():
            return f"https://youtube.com{raw_url}"

    return fallback_url


def _run_ytdlp_dump_json(
    target_query: str,
    flat_playlist: bool = True,
    limit: Optional[int] = None,
) -> tuple[list[dict], int]:
    """Запускает yt-dlp --dump-json и возвращает (список JSON-объектов, число пропущенных из-за ошибок)."""
    cmd = [
        "yt-dlp",
        "--dump-json",
        "--no-warnings",
        "--ignore-errors",
    ]
    if flat_playlist:
        cmd.append("--flat-playlist")
    if limit is not None and limit > 0:
        cmd.extend(["--playlist-items", f"1:{limit}"])
    cmd.append(target_query)

    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)

    entries: list[dict] = []
    for line in proc.stdout.splitlines():
        line = line.strip()
        if not line:
            continue
        try:
            parsed = json.loads(line)
            if isinstance(parsed, dict):
                entries.append(parsed)
        except json.JSONDecodeError:
            continue

    stderr_errors = sum(
        1 for line in proc.stderr.splitlines() if line.strip().startswith("ERROR:")
    )

    if not entries and proc.returncode != 0:
        err_msg = proc.stderr.strip() or "Не удалось получить данные от yt-dlp."
        raise RuntimeError(err_msg)

    return entries, stderr_errors

def _map_entry_to_track_item(
    entry: dict,
    is_selected: bool,
    fallback_url: str = "",
) -> Optional[YtDlpTrackItem]:
    """Преобразует сырой словарь yt-dlp в типизированный YtDlpTrackItem."""
    track_url = _extract_entry_url(entry, fallback_url=fallback_url)
    if not track_url:
        return None

    source_badge = _detect_source_badge(entry, fallback_url=track_url)
    title = str(entry.get("title") or "").strip()
    if title in ("[Deleted video]", "[Private video]"):
        return None

    # Фолбэк названия из URL-slug актуален только для SoundCloud.
    # Для YouTube пустой title означает удаленное или скрытое видео.
    if not title:
        if source_badge == "SC":
            slug = track_url.rstrip("/").split("/")[-1].split("?")[0]
            if slug and not slug.isdigit() and slug.lower() != "watch":
                title = slug.replace("-", " ").strip()
        if not title:
            return None

    channel = str(
        entry.get("channel")
        or entry.get("uploader")
        or entry.get("artist")
        or entry.get("creator")
        or ""
    ).strip()

    return YtDlpTrackItem(
        id=str(uuid.uuid4()),
        source=source_badge,
        title=title,
        channel=channel,
        duration=_format_duration(entry.get("duration")),
        url=track_url,
        isSelected=is_selected,
    )

def resolve_ytdlp_url(url: str, limit: Optional[int] = None) -> YtDlpResolveResponse:
    """Разбирает прямую ссылку на трек, видео или плейлист/альбом и возвращает метаданные."""
    clean_url = url.strip()
    if not clean_url:
        raise ValueError("Укажите ссылку на видео, трек или плейлист.")

    use_flat = "soundcloud.com" not in clean_url.lower()

    entries, skipped_count = _run_ytdlp_dump_json(clean_url, flat_playlist=use_flat, limit=limit)
    if not entries:
        raise ValueError("По указанной ссылке не найдено доступных треков или видео.")

    items: list[YtDlpTrackItem] = []
    for entry in entries:
        item = _map_entry_to_track_item(entry, is_selected=True, fallback_url=clean_url)
        if item is not None:
            items.append(item)
        else:
            skipped_count += 1

    if not items:
        raise ValueError("По указанной ссылке не найдено доступных треков или видео.")

    playlist_title: Optional[str] = None
    first_playlist = entries[0].get("playlist_title") or entries[0].get("playlist")
    if isinstance(first_playlist, str) and first_playlist.strip():
        if len(items) > 1 or first_playlist.strip() != items[0].title:
            playlist_title = first_playlist.strip()

    return YtDlpResolveResponse(
        playlist_title=playlist_title,
        items=items,
        skipped_count=skipped_count,
    )




def _search_on_platform(query: str, prefix: str, limit: int, is_selected: bool) -> list[YtDlpTrackItem]:
    """Выполняет поиск на конкретной площадке (ytsearchN: или scsearchN:)."""
    entries, _ = _run_ytdlp_dump_json(f"{prefix}{limit}:{query}")
    results: list[YtDlpTrackItem] = []
    for entry in entries:
        item = _map_entry_to_track_item(entry, is_selected=is_selected)
        if item is not None:
            results.append(item)
    return results


def search_ytdlp_single(query: str, source: YtDlpSearchSource | str) -> YtDlpResolveResponse:
    """Ищет Топ-5 результатов по одиночному текстовому запросу (галочки сняты по умолчанию)."""
    clean_query = query.strip()
    if not clean_query:
        raise ValueError("Введите название трека для поиска.")

    source_enum = YtDlpSearchSource(source)
    items: list[YtDlpTrackItem] = []

    if source_enum in (YtDlpSearchSource.YOUTUBE, YtDlpSearchSource.BOTH):
        items.extend(_search_on_platform(clean_query, "ytsearch", limit=5, is_selected=False))

    if source_enum in (YtDlpSearchSource.SOUNDCLOUD, YtDlpSearchSource.BOTH):
        items.extend(_search_on_platform(clean_query, "scsearch", limit=5, is_selected=False))

    return YtDlpResolveResponse(playlist_title=None, items=items)


def search_ytdlp_batch(queries: list[str], source: YtDlpSearchSource | str) -> YtDlpResolveResponse:
    """Ищет Топ-1 для каждой строки списка (в режиме 'both' результаты идут попарно YT -> SC)."""
    clean_queries = [q.strip() for q in queries if q and q.strip()]
    if not clean_queries:
        raise ValueError("Список запросов пуст.")

    source_enum = YtDlpSearchSource(source)
    items: list[YtDlpTrackItem] = []

    for query in clean_queries:
        if source_enum in (YtDlpSearchSource.YOUTUBE, YtDlpSearchSource.BOTH):
            items.extend(_search_on_platform(query, "ytsearch", limit=1, is_selected=True))
        if source_enum in (YtDlpSearchSource.SOUNDCLOUD, YtDlpSearchSource.BOTH):
            items.extend(_search_on_platform(query, "scsearch", limit=1, is_selected=True))

    return YtDlpResolveResponse(playlist_title=None, items=items)
