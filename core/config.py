from enum import StrEnum
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent

ASSETS_DIR = BASE_DIR / "assets"
ICON_PATH = str(ASSETS_DIR / "icon.png")

ENV_PATH = BASE_DIR / ".env"

# Единая рабочая папка по умолчанию для контента
DEFAULT_CONTENT_DIR = str(Path.home() / "Documents" / "Ect" / "AudioPipeContents")

# Постфиксы по умолчанию для конвертации и нумерации
DEFAULT_CONVERT_POSTFIX = "(Converted)"
DEFAULT_ENUMERATE_POSTFIX = "(Enumerated)"

# Общие константы форматов для всего проекта
VIDEO_EXTENSIONS = {'.mp4', '.avi', '.mkv', '.mov', '.wmv', '.flv', '.webm'}
AUDIO_EXTS = {'.m4a', '.aac', '.flac', '.wav', '.ogg', '.mp3'}
MEDIA_EXTENSIONS = VIDEO_EXTENSIONS | AUDIO_EXTS

TARGET_FORMATS = ["MP3", "M4A", "WAV", "FLAC"]


class MediaFileFilter(StrEnum):
    ALL_AUDIO = "all_audio"
    ALL_VIDEO = "all_video"
    ALL_MEDIA = "all_media"
    MP3 = "mp3"
    M4A = "m4a"
    FLAC = "flac"
    WAV = "wav"
    OGG = "ogg"
    AAC = "aac"


class TrackNamingPattern(StrEnum):
    INDEX_ARTIST_TITLE = "index_artist_title"
    INDEX_TITLE = "index_title"
    ARTIST_TITLE = "artist_title"
    TITLE = "title"


class PlaylistFolderPattern(StrEnum):
    TITLE = "title"
    TITLE_DATETIME = "title_datetime"
    DATETIME_TITLE = "datetime_title"


class YellowWaveAudioFormat(StrEnum):
    LOSSLESS = "lossless"
    MP3 = "mp3"
