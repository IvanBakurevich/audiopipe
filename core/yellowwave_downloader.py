import base64
import datetime as dt
import hashlib
import hmac
import random
import re
import time
from collections.abc import Generator
from dataclasses import dataclass
from enum import Enum, auto
from pathlib import Path
from typing import Optional
from urllib.parse import urlparse

import mutagen
from Crypto.Cipher import AES
from mutagen.flac import FLAC
from mutagen.id3._frames import (
    TALB,
    TCON,
    TDRC,
    TIT2,
    TPE1,
    TPE2,
    TPOS,
    TRCK,
    WOAF,
)
from mutagen.id3._specs import ID3TimeStamp
from mutagen.mp3 import MP3
from mutagen.mp4 import MP4

from core.config import PlaylistFolderPattern, TrackNamingPattern, YellowWaveAudioFormat
from core.yellowwave_client import (YellowWaveApiClient, YellowWaveConfig)
from core.utils import clean_path, _parse_enum_arg

TRACK_URL_RE = re.compile(r"track/(\d+)")
PLAYLIST_UUID_URL_RE = re.compile(r"playlists/([\w\-.]+)$")
SAFE_PATH_RE = re.compile(r"([^\w\-\'() ]|^\s+|\s+$)")

FETCH_PAGE_SIZE = 10
MAX_FILENAME_LEN = 240
TEMP_FILE_TEMPLATE = ".audiopipe_yw_{}.tmp"


class Container(Enum):
    FLAC = auto()
    MP3 = auto()
    MP4 = auto()


class Codec(Enum):
    FLAC = auto()
    MP3 = auto()
    AAC = auto()


@dataclass(frozen=True)
class FileFormat:
    container: Container
    codec: Codec
    extension: str


CODEC_FORMAT_MAP: dict[str, FileFormat] = {
    "flac": FileFormat(Container.FLAC, Codec.FLAC, ".flac"),
    "flac-mp4": FileFormat(Container.MP4, Codec.FLAC, ".m4a"),
    "mp3": FileFormat(Container.MP3, Codec.MP3, ".mp3"),
    "aac": FileFormat(Container.MP4, Codec.AAC, ".m4a"),
    "he-aac": FileFormat(Container.MP4, Codec.AAC, ".m4a"),
    "aac-mp4": FileFormat(Container.MP4, Codec.AAC, ".m4a"),
    "he-aac-mp4": FileFormat(Container.MP4, Codec.AAC, ".m4a"),
}

MUTAGEN_CONTAINER_MAP: dict[Container, type[mutagen.FileType]] = {  # type: ignore
    Container.MP3: MP3,
    Container.FLAC: FLAC,
    Container.MP4: MP4,
}


@dataclass(frozen=True)
class StreamDownloadInfo:
    file_format: FileFormat
    urls: list[str]
    decryption_key: Optional[str]
    bitrate: int


@dataclass(frozen=True)
class ResolvedTarget:
    is_playlist: bool
    folder_name: Optional[str]
    track_ids: list[str]


@dataclass(frozen=True)
class AlbumMeta:
    id: Optional[str]
    title: str
    version: Optional[str]
    artists: list[str]
    genre: Optional[str]
    year: Optional[int]
    release_date: Optional[str]
    track_number: Optional[int]
    disc_number: Optional[int]

    @classmethod
    def from_dict(cls, data: dict) -> "AlbumMeta":
        pos = data.get("trackPosition") or data.get("track_position") or {}
        artists = [a["name"] for a in (data.get("artists") or []) if isinstance(a, dict) and a.get("name")]
        return cls(
            id=str(data["id"]) if data.get("id") is not None else None,
            title=data.get("title") or "",
            version=data.get("version"),
            artists=artists,
            genre=data.get("genre"),
            year=data.get("year"),
            release_date=data.get("releaseDate") or data.get("release_date"),
            track_number=pos.get("index"),
            disc_number=pos.get("volume"),
        )


@dataclass(frozen=True)
class TrackMeta:
    id: str
    title: str
    version: Optional[str]
    available: bool
    artists: list[str]
    album: Optional[AlbumMeta]

    @classmethod
    def from_dict(cls, data: dict) -> "TrackMeta":
        artists = [a["name"] for a in (data.get("artists") or []) if isinstance(a, dict) and a.get("name")]
        albums_raw = data.get("albums") or []
        album = AlbumMeta.from_dict(albums_raw[0]) if albums_raw and isinstance(albums_raw[0], dict) else None
        return cls(
            id=str(data["id"]),
            title=data.get("title") or "",
            version=data.get("version"),
            available=bool(data.get("available", False)),
            artists=artists,
            album=album,
        )


def _get_stream_info(
    client: YellowWaveApiClient,
    track_id: str,
    sign_key: str,
    audio_format: YellowWaveAudioFormat,
) -> StreamDownloadInfo:
    """Запрашивает ссылку на аудиопоток в выбранном режиме качества (Lossless или MP3)."""
    is_mp3_only = audio_format == YellowWaveAudioFormat.MP3
    codecs_param = "mp3" if is_mp3_only else ",".join(CODEC_FORMAT_MAP.keys())

    params = {
        "ts": int(time.time()),
        "trackId": track_id,
        "quality": "lossless",
        "codecs": codecs_param,
        "transports": "encraw",
    }
    raw_sign_str = "".join(str(v) for v in params.values()).replace(",", "")
    hmac_digest = hmac.new(
        sign_key.strip().encode(),
        raw_sign_str.encode(),
        hashlib.sha256,
    ).digest()
    params["sign"] = base64.b64encode(hmac_digest).decode()[:-1]

    data = client.get_json("/get-file-info", params=params)
    if not isinstance(data, dict):
        raise ValueError(f"Некорректный ответ API при запросе потока: {data}")

    info = data.get("download_info") or data.get("downloadInfo")
    if not isinstance(info, dict):
        raise ValueError(f"В ответе API отсутствует download_info: {data}")

    raw_codec = info["codec"]
    file_format = CODEC_FORMAT_MAP.get(raw_codec)
    if file_format is None:
        raise ValueError(f"Неподдерживаемый кодек потока: {raw_codec}")

    return StreamDownloadInfo(
        file_format=file_format,
        urls=info["urls"],
        decryption_key=info.get("key"),
        bitrate=info.get("bitrate", 0),
    )



def _fetch_and_decrypt_audio(client: YellowWaveApiClient, stream_info: StreamDownloadInfo) -> bytes:
    """Скачивает аудиопоток и расшифровывает его при наличии ключа AES-CTR."""
    data = client.download_bytes(random.choice(stream_info.urls))
    if stream_info.decryption_key:
        cipher = AES.new(
            key=bytes.fromhex(stream_info.decryption_key),
            nonce=bytes(12),
            mode=AES.MODE_CTR,
        )
        data = cipher.decrypt(data)
    return data

def _sanitize_filename(name: str) -> str:
    """Очищает строку от символов, запрещенных в именах файлов и папок."""
    cleaned = SAFE_PATH_RE.sub("_", name).strip()
    return cleaned[:MAX_FILENAME_LEN] if cleaned else "Untitled"


def _extract_playlist_track_ids(tracks_raw: list) -> list[str]:
    """Извлекает строковые ID треков из массива result['tracks'] ответа API."""
    return [
        str(item["id"])
        for item in tracks_raw
        if isinstance(item, dict) and item.get("id") is not None
    ]


def _fetch_playlist_target(client: YellowWaveApiClient, playlist_uuid: str, create_subfolder: bool, folder_pattern: PlaylistFolderPattern) -> ResolvedTarget:
    """Запрашивает метаданные плейлиста по UUID и формирует цель для скачивания."""
    playlist_data = client.get_json(f"/playlist/{playlist_uuid}")
    if not isinstance(playlist_data, dict):
        raise ValueError("Некорректный ответ API при получении плейлиста.")

    raw_title = playlist_data.get("title")
    title = raw_title.strip() if isinstance(raw_title, str) and raw_title.strip() else f"playlist_{playlist_uuid}"
    folder_name = _build_playlist_folder_name(title, folder_pattern) if create_subfolder else None

    track_ids = _extract_playlist_track_ids(playlist_data.get("tracks") or [])
    if not track_ids:
        raise ValueError("В плейлисте не найдено доступных ID треков.")

    return ResolvedTarget(
        is_playlist=True,
        folder_name=folder_name,
        track_ids=track_ids,
    )

def _build_playlist_folder_name(title: str, pattern: PlaylistFolderPattern) -> str:
    """Формирует имя подпапки плейлиста по выбранному шаблону."""
    clean_title = _sanitize_filename(title)
    iso_timestamp = dt.datetime.now().strftime("%Y-%m-%dT%H-%M-%S")

    match pattern:
            case PlaylistFolderPattern.TITLE:
                return clean_title
            case PlaylistFolderPattern.DATETIME_TITLE:
                return f"{iso_timestamp} - {clean_title}"
            case PlaylistFolderPattern.TITLE_DATETIME:
                return f"{clean_title} - {iso_timestamp}"

def _resolve_yellowwave_target(client: YellowWaveApiClient, url: str, create_subfolder: bool, folder_pattern: PlaylistFolderPattern) -> ResolvedTarget:
    """Определяет тип ссылки (плейлист или одиночный трек) и возвращает цель загрузки."""
    parsed_path = urlparse(url.strip()).path

    if track_match := TRACK_URL_RE.search(parsed_path):
        return ResolvedTarget(
            is_playlist=False,
            folder_name=None,
            track_ids=[track_match.group(1)],
        )

    if playlist_match := PLAYLIST_UUID_URL_RE.search(parsed_path):
        return _fetch_playlist_target(client, playlist_match.group(1), create_subfolder, folder_pattern)

    raise ValueError(
        "Неподдерживаемый формат ссылки. Укажите ссылку на плейлист (/playlists/...) или трек (/track/...)."
    )


def _iter_tracks_in_batches(client: YellowWaveApiClient, track_ids: list[str]) -> Generator[TrackMeta, None, None]:
    """Загружает метаданные треков пачками через POST /tracks и преобразует в TrackMeta."""
    for i in range(0, len(track_ids), FETCH_PAGE_SIZE):
        batch_ids = track_ids[i : i + FETCH_PAGE_SIZE]
        raw_tracks = client.post_form_json("/tracks", data={"track-ids": ",".join(batch_ids)})
        if isinstance(raw_tracks, list):
            for item in raw_tracks:
                if isinstance(item, dict):
                    yield TrackMeta.from_dict(item)


def _format_full_title(item: TrackMeta | AlbumMeta) -> str:
    title = item.title
    if item.version:
        title += f" ({item.version})"
    return title


def _build_track_filename(
    track: TrackMeta,
    index: int,
    naming_pattern: TrackNamingPattern,
    is_playlist: bool,
    extension: str,
) -> str:
    """Формирует итоговое имя файла по выбранному шаблону (для одиночного трека скрывает номер)."""
    raw_title = _format_full_title(track) or f"track_{track.id}"
    clean_title = _sanitize_filename(raw_title)

    clean_artist = _sanitize_filename(", ".join(track.artists)) if track.artists else "Unknown Artist"

    use_number = is_playlist and naming_pattern in (
        TrackNamingPattern.INDEX_ARTIST_TITLE,
        TrackNamingPattern.INDEX_TITLE,
    )
    include_artist = naming_pattern in (
        TrackNamingPattern.INDEX_ARTIST_TITLE,
        TrackNamingPattern.ARTIST_TITLE,
    )

    parts: list[str] = []
    if use_number:
        parts.append(f"{index:03d}")
    if include_artist:
        parts.append(clean_artist)
    parts.append(clean_title)

    return f"{' - '.join(parts)}{extension}"


def _write_metadata_tags(file_path: Path, track: TrackMeta, container: Container, web_base_url: str) -> None:
    """Записывает полные метаданные (название, авторы, альбом, жанр, год, ссылка) в аудиофайл."""
    mutagen_cls = MUTAGEN_CONTAINER_MAP.get(container)
    if mutagen_cls is None:
        raise ValueError(f"Неизвестный контейнер для записи тегов: {container}")

    tag = mutagen_cls(file_path)
    album = track.album

    track_title = _format_full_title(track)
    album_title = _format_full_title(album) if album else ""
    track_artists = track.artists
    album_artists = album.artists if album else []
    genre = album.genre if album else None

    track_num = album.track_number if album else None
    disc_num = album.disc_number if album else None

    release_date_str: Optional[str] = None
    release_year_str: Optional[str] = None
    if album and album.release_date:
        parsed_dt = dt.datetime.fromisoformat(album.release_date).astimezone(dt.timezone.utc)
        release_date_str = parsed_dt.strftime("%Y-%m-%d %H:%M:%S")
        release_year_str = str(parsed_dt.year)
    if album and album.year:
        release_year_str = str(album.year)

    track_url = (
        f"{web_base_url}/album/{album.id}/track/{track.id}"
        if (album and album.id)
        else f"{web_base_url}/track/{track.id}"
    )

    if isinstance(tag, MP3):
        tag["TIT2"] = TIT2(encoding=3, text=track_title)
        tag["TALB"] = TALB(encoding=3, text=album_title)
        tag["TPE1"] = TPE1(encoding=3, text=track_artists)
        tag["TPE2"] = TPE2(encoding=3, text=album_artists)
        if date_val := release_date_str or release_year_str:
            tag["TDRC"] = TDRC(encoding=3, text=[ID3TimeStamp(date_val)])
        if track_num:
            tag["TRCK"] = TRCK(encoding=3, text=str(track_num))
        if disc_num:
            tag["TPOS"] = TPOS(encoding=3, text=str(disc_num))
        if genre:
            tag["TCON"] = TCON(encoding=3, text=genre)
        tag["WOAF"] = WOAF(encoding=3, text=track_url)

    elif isinstance(tag, MP4):
        tag["\xa9nam"] = track_title
        tag["\xa9alb"] = album_title
        tag["\xa9ART"] = "; ".join(track_artists)
        tag["aART"] = "; ".join(album_artists)
        if date_val := release_date_str or release_year_str:
            tag["\xa9day"] = date_val
        if track_num:
            tag["trkn"] = [(track_num, 0)]
        if disc_num:
            tag["disk"] = [(disc_num, 0)]
        if genre:
            tag["\xa9gen"] = genre
        tag["\xa9cmt"] = track_url

    elif isinstance(tag, FLAC):
        tag["title"] = track_title
        tag["album"] = album_title
        tag["artist"] = track_artists
        tag["albumartist"] = album_artists
        if date_val := release_date_str or release_year_str:
            tag["date"] = date_val
        if track_num:
            tag["tracknumber"] = str(track_num)
        if disc_num:
            tag["discnumber"] = str(disc_num)
        if genre:
            tag["genre"] = genre
        tag["comment"] = track_url

    tag.save()


def _save_audio_atomically(
    audio_bytes: bytes,
    target_path: Path,
    track: TrackMeta,
    container: Container,
    web_base_url: str
) -> None:
    """Сохраняет файл через временный буфер и записывает теги до финального переименования."""
    name_hash = hashlib.sha256(target_path.name.encode()).hexdigest()[:16]
    temp_path = target_path.parent / TEMP_FILE_TEMPLATE.format(name_hash)

    try:
        temp_path.write_bytes(audio_bytes)
        _write_metadata_tags(temp_path, track, container, web_base_url)
        temp_path.replace(target_path)
    except BaseException:
        temp_path.unlink(missing_ok=True)
        raise


def download_yellowwave_stream(
    url: str,
    config: YellowWaveConfig,
    output_dir: str,
    naming_pattern: str,
    audio_format: str,
    create_playlist_subfolder: bool,
    playlist_folder_pattern: str,
) -> Generator[str, None, None]:
    """Потоковый загрузчик треков и плейлистов YellowWave с поддержкой безопасной остановки."""
    if not url or not url.strip():
        yield "Введите ссылку на трек или плейлист YellowWave"
        return

    if not config.token or not config.token.strip():
        yield "Введите OAuth-токен YellowWave"
        return

    if not config.api_base_url or not config.api_base_url.strip():
        yield "Укажите API Base URL в параметрах подключения"
        return

    if not config.sign_key or not config.sign_key.strip():
        yield "Укажите Sign Key в параметрах подключения"
        return

    clean_out = clean_path(output_dir)
    if not clean_out:
        yield "Укажите корректную директорию сохранения"
        return

    track_naming_pattern_value, err = _parse_enum_arg(
        TrackNamingPattern, naming_pattern, "Шаблон имени файла"
    )
    if err is not None:
        yield err
        return

    audio_format_value, err = _parse_enum_arg(
        YellowWaveAudioFormat, audio_format, "Формат аудио"
    )
    if err is not None:
        yield err
        return

    playlist_folder_pattern_value: PlaylistFolderPattern | None = None
    if create_playlist_subfolder:
        playlist_folder_pattern_value, err = _parse_enum_arg(PlaylistFolderPattern, playlist_folder_pattern, "Имя подпапки")
        if err is not None:
            yield err
            return


    base_dir = Path(clean_out)
    base_dir.mkdir(parents=True, exist_ok=True)

    logs = ["⏳ Подключение к сервису..."]
    yield "\n".join(logs)

    try:
        client = YellowWaveApiClient(config=config)
        target = _resolve_yellowwave_target(client, url, create_playlist_subfolder, playlist_folder_pattern_value)

    except Exception as e:
        yield f"Ошибка инициализации или разбора ссылки:\n{e}"
        return

    total_tracks = len(target.track_ids)
    if total_tracks == 0:
        yield "В указанном плейлисте не найдено треков."
        return

    save_dir = (base_dir / target.folder_name) if (target.is_playlist and target.folder_name) else base_dir
    save_dir.mkdir(parents=True, exist_ok=True)

    logs.append(f"📁 Директория сохранения: {save_dir}")
    logs.append(f"🎵 Найдено треков: {total_tracks}\n")
    yield "\n".join(logs)

    downloaded_count = 0
    skipped_count = 0

    try:
        for idx, track in enumerate(_iter_tracks_in_batches(client, target.track_ids), start=1):
            progress = f"[{idx}/{total_tracks}]"

            if not track.available:
                skipped_count += 1
                logs.append(f"{progress} ⚠️ Недоступен: {_format_full_title(track)}")
                yield "\n".join(logs)
                continue

            stream_info = _get_stream_info(client, track.id, config.sign_key, audio_format_value)
            filename = _build_track_filename(
                track=track,
                index=idx,
                naming_pattern=track_naming_pattern_value,
                is_playlist=target.is_playlist,
                extension=stream_info.file_format.extension,
            )
            target_path = save_dir / filename

            bitrate_str = f" {stream_info.bitrate}kbps" if stream_info.bitrate > 0 else ""
            codec_badge = f"[{stream_info.file_format.codec.name}{bitrate_str}]"

            logs.append(f"{progress} {codec_badge} Загружается: {filename}...")
            yield "\n".join(logs)

            audio_bytes = _fetch_and_decrypt_audio(client, stream_info)
            _save_audio_atomically(audio_bytes, target_path, track, stream_info.file_format.container, config.web_base_url)

            downloaded_count += 1
            logs[-1] = f"{progress} ✓ {codec_badge} {filename}"
            yield "\n".join(logs)

    except KeyboardInterrupt:
        logs.append(f"\n⏹ Загрузка остановлена пользователем. Скачано: {downloaded_count} из {total_tracks}.")
        yield "\n".join(logs)
        return
    except Exception as e:
        logs.append(f"\n❌ Ошибка во время загрузки: {e}")
        yield "\n".join(logs)
        return

    summary = f"\n✅ Загрузка завершена! Скачано: {downloaded_count}"
    if skipped_count > 0:
        summary += f", недоступно: {skipped_count}"
    logs.append(summary)
    yield "\n".join(logs)

