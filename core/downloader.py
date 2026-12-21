import os
import subprocess
from core.utils import clean_path


def download_media(query_or_url: str, mode: str, output_dir: str) -> str:
    if not query_or_url.strip():
        return "⚠️ Введите ссылку или название трека!"

    target = query_or_url.strip()
    save_dir = clean_path(output_dir) or os.path.expanduser("~/Downloads")
    os.makedirs(save_dir, exist_ok=True)

    if not target.startswith(("http://", "https://", "ytsearch", "scsearch")):
        target = f"ytsearch1:{target} Topic"

    if mode == "Только аудио (MP3, макс. качество)":
        cmd = [
            "yt-dlp", "--no-playlist",
            "-f", "bestaudio",
            "-x", "--audio-format", "mp3",
            "--audio-quality", "0",
            "-o", os.path.join(save_dir, "%(title)s.%(ext)s"),
            target
        ]
    elif mode == "Видео (MP4, макс. качество)":
        cmd = [
            "yt-dlp", "--no-playlist",
            "-f", "bestvideo+bestaudio",
            "--merge-output-format", "mp4",
            "-o", os.path.join(save_dir, "%(title)s.%(ext)s"),
            target
        ]
    else:
        cmd = [
            "yt-dlp",
            "-f", "bestaudio",
            "-x", "--audio-format", "mp3",
            "--audio-quality", "0",
            "-o", os.path.join(save_dir, "%(playlist)s/%(playlist_index)s - %(title)s.%(ext)s"),
            target
        ]

    try:
        subprocess.run(cmd, check=True, capture_output=True, text=True)
        return f"✅ Успешно скачано в папку:\n{save_dir}"
    except subprocess.CalledProcessError as e:
        return f"❌ Ошибка загрузки:\n{e.stderr or e.stdout}"
