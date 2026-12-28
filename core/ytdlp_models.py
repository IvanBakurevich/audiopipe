from dataclasses import dataclass
from enum import StrEnum
from typing import Optional


class YtDlpSearchSource(StrEnum):
    YOUTUBE = "youtube"
    SOUNDCLOUD = "soundcloud"
    BOTH = "both"


class YtDlpDownloadFormat(StrEnum):
    MP3_BEST = "mp3_best"
    M4A_BEST = "m4a_best"
    MP4_BEST = "mp4_best"
    MP4_1080 = "mp4_1080"


class YtDlpTrackNamingPattern(StrEnum):
    TITLE = "title"
    INDEX_TITLE = "index_title"


@dataclass(frozen=True)
class YtDlpTrackItem:
    id: str
    source: str  # "YT" или "SC"
    title: str
    channel: str
    duration: str
    url: str
    isSelected: bool = True


@dataclass(frozen=True)
class YtDlpResolveResponse:
    playlist_title: Optional[str]
    items: list[YtDlpTrackItem]


@dataclass(frozen=True)
class YtDlpDownloadTarget:
    url: str
    title: str


@dataclass(frozen=True)
class YtDlpDownloadRequest:
    items: list[YtDlpDownloadTarget]
    output_dir: str
    format: YtDlpDownloadFormat
    naming_pattern: YtDlpTrackNamingPattern
    create_subfolder: bool
    subfolder_name: str

@dataclass(frozen=True)
class YtDlpResolveResponse:
    playlist_title: Optional[str]
    items: list[YtDlpTrackItem]
    skipped_count: int = 0
