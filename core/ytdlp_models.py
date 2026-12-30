from dataclasses import dataclass, field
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

class YtDlpUrlResolveMode(StrEnum):
    AUTO = "auto"
    SINGLE = "single"
    PLAYLIST = "playlist"
    JAM_URL_25 = "jam_url_25"
    JAM_URL_50 = "jam_url_50"
    JAM_TRACK_25 = "jam_track_25"
    JAM_TRACK_50 = "jam_track_50"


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
    skipped_count: int = 0
    total_input_count: int = 0
    input_duplicates_removed: int = 0
    result_duplicates_removed: int = 0
    not_found_queries: list[str] = field(default_factory=list)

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
