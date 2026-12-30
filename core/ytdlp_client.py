import json
import subprocess
import uuid
from typing import Optional
from urllib.parse import parse_qs, urlencode, urlparse, urlunparse
from core.ytdlp_models import (
    YtDlpResolveResponse,
    YtDlpSearchSource,
    YtDlpTrackItem,
    YtDlpUrlResolveMode,
)

YOUTUBE_HOST = "youtube.com"
SOUNDCLOUD_HOST = "soundcloud.com"

AUDIO_PREFERENCE_SUFFIX = "Audio"
AUDIO_PREFERENCE_SKIP_TOKENS = ("audio", "lyrics", "video", "live", "instrumental", "remix")

def _extract_youtube_video_id(parsed_url) -> Optional[str]:
    """Извлекает 11-символьный video_id из стандартной или короткой ссылки YouTube."""
    host = (parsed_url.hostname or "").lower()
    if host == "youtu.be":
        vid = parsed_url.path.strip("/").split("/")[0]
        return vid or None
    qs = parse_qs(parsed_url.query)
    v_list = qs.get("v")
    if v_list and v_list[0]:
        return v_list[0]
    return None

def _prepare_target_url_and_flags(
    clean_url: str,
    mode: YtDlpUrlResolveMode,
) -> tuple[str, bool, bool, Optional[int]]:
    """Возвращает (подготовленный_url, flat_playlist, no_playlist, limit)."""
    parsed = urlparse(clean_url)
    host = (parsed.hostname or "").lower()
    is_soundcloud = SOUNDCLOUD_HOST in host
    qs = parse_qs(parsed.query)
    video_id = _extract_youtube_video_id(parsed)

    if mode == YtDlpUrlResolveMode.SINGLE:
        if is_soundcloud and "in" in qs:
            del qs["in"]
            clean_url = urlunparse(parsed._replace(query=urlencode(qs, doseq=True)))
        elif not is_soundcloud and video_id:
            clean_url = urlunparse(("https", YOUTUBE_HOST, "/watch", "", urlencode({"v": video_id}), ""))
        return clean_url, False, True, None

    if mode == YtDlpUrlResolveMode.PLAYLIST:
        if is_soundcloud and "in" in qs and qs["in"]:
            set_path = "/" + qs["in"][0].lstrip("/")
            clean_url = urlunparse(("https", SOUNDCLOUD_HOST, set_path, "", "", ""))
        elif not is_soundcloud:
            list_vals = qs.get("list", [])
            if list_vals and list_vals[0]:
                clean_url = urlunparse(("https", YOUTUBE_HOST, "/playlist", "", urlencode({"list": list_vals[0]}), ""))
        return clean_url, (not is_soundcloud), False, None

    if mode in (YtDlpUrlResolveMode.JAM_URL_25, YtDlpUrlResolveMode.JAM_URL_50):
        limit = 25 if mode == YtDlpUrlResolveMode.JAM_URL_25 else 50
        list_vals = qs.get("list", [])
        rd_id = next((val for val in list_vals if val.lower().startswith("rd")), None)
        if rd_id:
            # Опорное видео джема вшито в rd_id после префикса 'RD' (для стандартных RD<video_id>)
            seed_video = rd_id[2:] if len(rd_id) == 13 else None
            query_params = {"list": rd_id}
            if seed_video:
                query_params["v"] = seed_video
            clean_url = urlunparse(("https", YOUTUBE_HOST, "/watch", "", urlencode(query_params), ""))
        elif video_id:
            jam_query = urlencode({"v": video_id, "list": f"RD{video_id}"})
            clean_url = urlunparse(("https", YOUTUBE_HOST, "/watch", "", jam_query, ""))
        return clean_url, True, False, limit

    if mode in (YtDlpUrlResolveMode.JAM_TRACK_25, YtDlpUrlResolveMode.JAM_TRACK_50):
        limit = 25 if mode == YtDlpUrlResolveMode.JAM_TRACK_25 else 50
        if video_id:
            jam_query = urlencode({"v": video_id, "list": f"RD{video_id}"})
            clean_url = urlunparse(("https", YOUTUBE_HOST, "/watch", "", jam_query, ""))
        return clean_url, True, False, limit

    # Режим AUTO (обратная совместимость)
    use_flat = not is_soundcloud
    return clean_url, use_flat, False, None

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
    no_playlist: bool = False,
) -> tuple[list[dict], int]:
    """Запускает yt-dlp --dump-json и возвращает (список JSON-объектов, число пропущенных из-за ошибок)."""
    cmd = [
        "yt-dlp",
        "--dump-json",
        "--no-warnings",
        "--ignore-errors",
    ]
    if no_playlist:
        cmd.append("--no-playlist")
    elif flat_playlist:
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

def resolve_ytdlp_url(
    url: str,
    mode: YtDlpUrlResolveMode | str = YtDlpUrlResolveMode.AUTO,
    limit: Optional[int] = None,
) -> YtDlpResolveResponse:
    """Разбирает прямую ссылку на трек, видео, плейлист или джем и возвращает метаданные."""
    clean_url = url.strip()
    if not clean_url:
        raise ValueError("Укажите ссылку на видео, трек или плейлист.")

    mode_enum = YtDlpUrlResolveMode(mode)
    target_url, use_flat, no_playlist, mode_limit = _prepare_target_url_and_flags(clean_url, mode_enum)
    effective_limit = limit if limit is not None else mode_limit

    entries, skipped_count = _run_ytdlp_dump_json(
        target_url,
        flat_playlist=use_flat,
        limit=effective_limit,
        no_playlist=no_playlist,
    )
    if not entries:
        raise ValueError("По указанной ссылке не найдено доступных треков или видео.")

    items: list[YtDlpTrackItem] = []
    for entry in entries:
        item = _map_entry_to_track_item(entry, is_selected=True, fallback_url=target_url)
        if item is not None:
            items.append(item)
        else:
            skipped_count += 1

    if not items:
        raise ValueError("По указанной ссылке не найдено доступных треков или видео.")

    playlist_title: Optional[str] = None
    if mode_enum != YtDlpUrlResolveMode.SINGLE:
        first_playlist = entries[0].get("playlist_title") or entries[0].get("playlist")
        if isinstance(first_playlist, str) and first_playlist.strip():
            if len(items) > 1 or first_playlist.strip() != items[0].title:
                playlist_title = first_playlist.strip()

    return YtDlpResolveResponse(
        playlist_title=playlist_title,
        items=items,
        skipped_count=skipped_count,
    )

def _apply_audio_preference(query: str, prefer_audio: bool) -> str:
    """Добавляет суффикс Audio для YouTube-запроса, если он еще не содержит уточняющих тегов."""
    if not prefer_audio:
        return query
    lower_q = query.lower()
    if any(token in lower_q for token in AUDIO_PREFERENCE_SKIP_TOKENS):
        return query
    return f"{query} {AUDIO_PREFERENCE_SUFFIX}"


def _search_on_platform(
    query: str,
    prefix: str,
    limit: int,
    is_selected: bool,
    prefer_audio: bool = False,
) -> list[YtDlpTrackItem]:
    """Выполняет поиск на конкретной площадке (ytsearchN: или scsearchN:)."""
    effective_query = _apply_audio_preference(query, prefer_audio=(prefer_audio and prefix == "ytsearch"))
    entries, _ = _run_ytdlp_dump_json(f"{prefix}{limit}:{effective_query}")
    results: list[YtDlpTrackItem] = []
    for entry in entries:
        item = _map_entry_to_track_item(entry, is_selected=is_selected)
        if item is not None:
            results.append(item)
    return results

def search_ytdlp_single(
    query: str,
    source: YtDlpSearchSource | str,
    prefer_audio: bool = False,
) -> YtDlpResolveResponse:
    """Ищет Топ-5 результатов по одиночному текстовому запросу (галочки сняты по умолчанию)."""
    clean_query = query.strip()
    if not clean_query:
        raise ValueError("Введите название трека для поиска.")

    source_enum = YtDlpSearchSource(source)
    items: list[YtDlpTrackItem] = []

    if source_enum in (YtDlpSearchSource.YOUTUBE, YtDlpSearchSource.BOTH):
        items.extend(_search_on_platform(clean_query, "ytsearch", limit=5, is_selected=False, prefer_audio=prefer_audio))

    if source_enum in (YtDlpSearchSource.SOUNDCLOUD, YtDlpSearchSource.BOTH):
        items.extend(_search_on_platform(clean_query, "scsearch", limit=5, is_selected=False, prefer_audio=False))

    return YtDlpResolveResponse(playlist_title=None, items=items)

def search_ytdlp_batch(
    queries: list[str],
    source: YtDlpSearchSource | str,
    prefer_audio: bool = False,
) -> YtDlpResolveResponse:
    """Пакетный поиск Топ-1 по списку с дедупликацией ввода, результатов и учетом ненайденных."""
    raw_queries = [q.strip() for q in queries if q and q.strip()]
    if not raw_queries:
        raise ValueError("Список запросов пуст.")

    total_input = len(raw_queries)

    # Шаг 1: Дедупликация входных запросов с сохранением порядка
    unique_queries: list[str] = []
    seen_queries: set[str] = set()
    for q in raw_queries:
        norm = " ".join(q.lower().split())
        if norm not in seen_queries:
            seen_queries.add(norm)
            unique_queries.append(q)

    input_dups_removed = total_input - len(unique_queries)

    source_enum = YtDlpSearchSource(source)
    prefix = "ytsearch" if source_enum == YtDlpSearchSource.YOUTUBE else "scsearch"

    # Шаг 2: Поиск Топ-1 по уникальным запросам + дедупликация результатов по URL
    items: list[YtDlpTrackItem] = []
    seen_urls: set[str] = set()
    result_dups_removed = 0
    not_found: list[str] = []

    for q in unique_queries:
        found = _search_on_platform(q, prefix=prefix, limit=1, is_selected=True, prefer_audio=prefer_audio)
        if not found:
            not_found.append(q)
            continue

        track = found[0]
        norm_url = track.url.rstrip("/").lower()
        if norm_url in seen_urls:
            result_dups_removed += 1
        else:
            seen_urls.add(norm_url)
            items.append(track)

    return YtDlpResolveResponse(
        playlist_title=None,
        items=items,
        total_input_count=total_input,
        input_duplicates_removed=input_dups_removed,
        result_duplicates_removed=result_dups_removed,
        not_found_queries=not_found,
    )
