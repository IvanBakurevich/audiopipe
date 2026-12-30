import sys
from pathlib import Path

deps_dir = Path(__file__).resolve().parent / "deps"
if deps_dir.is_dir():
    sys.path.insert(0, str(deps_dir))

import argparse
import json
from dataclasses import asdict
from core.downloader import download_media
from core.ytdlp_client import resolve_ytdlp_url, search_ytdlp_batch, search_ytdlp_single
from core.converter import convert_media_stream
from core.enumerator import format_track_numbers, undo_last_renaming
from core.yellowwave_downloader import download_yellowwave_stream
from core.yellowwave_client import YellowWaveConfig
from core.ytdlp_downloader import download_ytdlp_stream
from core.ytdlp_models import (
    YtDlpDownloadFormat,
    YtDlpDownloadRequest,
    YtDlpDownloadTarget,
    YtDlpTrackNamingPattern,
)



def _stream_generator_output(gen):
    """Печатает только новые строки из генератора, возвращающего накопленный лог."""
    printed_lines = 0
    for log_snapshot in gen:
        lines = log_snapshot.split("\n")
        for line in lines[printed_lines:]:
            print(line, flush=True)
        printed_lines = len(lines)


def main():
    parser = argparse.ArgumentParser(description="AudioPipe Core CLI Bridge")
    subparsers = parser.add_subparsers(dest="command", required=True)

    # 1. Команда загрузки (yt-dlp)
    dl_parser = subparsers.add_parser("download")
    dl_parser.add_argument("--query", required=True)
    dl_parser.add_argument("--mode", required=True)
    dl_parser.add_argument("--out", required=True)

    # 1.1. Разбор ссылки (yt-dlp resolve URL -> JSON)
    yt_resolve_parser = subparsers.add_parser("ytdlp-resolve")
    yt_resolve_parser.add_argument("--url", required=True)
    yt_resolve_parser.add_argument("--mode", default="auto")
    yt_resolve_parser.add_argument("--limit", type=int, default=None)

    # 1.2. Поиск одиночный или пакетный по JSON-списку строк (yt-dlp search -> JSON)
    yt_search_parser = subparsers.add_parser("ytdlp-search")
    yt_search_parser.add_argument("--source", required=True)
    yt_search_parser.add_argument("--query")
    yt_search_parser.add_argument("--batch-json")
    yt_search_parser.add_argument("--prefer-audio", action="store_true")

    # 1.3. Потоковое скачивание выбранных треков (yt-dlp download)
    yt_dl_parser = subparsers.add_parser("ytdlp-download")
    yt_dl_parser.add_argument("--items-json", required=True)
    yt_dl_parser.add_argument("--out", required=True)
    yt_dl_parser.add_argument("--format", required=True)
    yt_dl_parser.add_argument("--pattern", required=True)
    yt_dl_parser.add_argument("--create-subfolder", action="store_true")
    yt_dl_parser.add_argument("--subfolder-name", default="")


    # 2. Команда загрузки YellowWave
    yw_parser = subparsers.add_parser("yellow-wave")
    yw_parser.add_argument("--url", required=True)
    yw_parser.add_argument("--token", required=True)
    yw_parser.add_argument("--out", required=True)
    yw_parser.add_argument("--api-url", required=True)
    yw_parser.add_argument("--web-url", required=True)
    yw_parser.add_argument("--header-name", required=True)
    yw_parser.add_argument("--header-val", required=True)
    yw_parser.add_argument("--sign-key", required=True)
    yw_parser.add_argument("--pattern", required=True)
    yw_parser.add_argument("--format", required=True)
    yw_parser.add_argument("--create-playlist-folder", action="store_true")
    yw_parser.add_argument("--playlist-folder-pattern")

    # 3. Команда конвертации (ffmpeg)
    conv_parser = subparsers.add_parser("convert")
    conv_parser.add_argument("--path", required=True)
    conv_parser.add_argument("--filter", required=True)
    conv_parser.add_argument("--format", required=True)
    conv_parser.add_argument("--postfix", required=True)
    conv_parser.add_argument("--in-current", action="store_true")
    conv_parser.add_argument("--delete-source", action="store_true")
    conv_parser.add_argument("--dry-run", action="store_true")

    # 4. Команда нумерации (renamer)
    ren_parser = subparsers.add_parser("rename")
    ren_parser.add_argument("--path", required=True)
    ren_parser.add_argument("--filter", required=True)
    ren_parser.add_argument("--postfix", required=True)
    ren_parser.add_argument("--in-current", action="store_true")
    ren_parser.add_argument("--dry-run", action="store_true")

    # 5. Команда отката переименования (undo)
    undo_parser = subparsers.add_parser("undo")
    undo_parser.add_argument("--path", required=True)

    args = parser.parse_args()

    if args.command == "download":
        print("⏳ Запуск загрузки...", flush=True)
        result = download_media(args.query, args.mode, args.out)
        print(result, flush=True)

    elif args.command == "ytdlp-resolve":
        response = resolve_ytdlp_url(args.url, mode=args.mode, limit=args.limit)
        print(json.dumps(asdict(response), ensure_ascii=False), flush=True)

    elif args.command == "ytdlp-search":
        if args.batch_json:
            queries = json.loads(args.batch_json)
            response = search_ytdlp_batch(
                queries=queries,
                source=args.source,
                prefer_audio=args.prefer_audio,
            )
        else:
            response = search_ytdlp_single(
                query=args.query or "",
                source=args.source,
                prefer_audio=args.prefer_audio,
            )
        print(json.dumps(asdict(response), ensure_ascii=False), flush=True)

    elif args.command == "ytdlp-download":
        raw_items = json.loads(args.items_json)
        targets = [
            YtDlpDownloadTarget(url=entry["url"], title=entry.get("title", ""))
            for entry in raw_items
        ]
        request = YtDlpDownloadRequest(
            items=targets,
            output_dir=args.out,
            format=YtDlpDownloadFormat(args.format),
            naming_pattern=YtDlpTrackNamingPattern(args.pattern),
            create_subfolder=args.create_subfolder,
            subfolder_name=args.subfolder_name,
        )
        _stream_generator_output(download_ytdlp_stream(request))



    elif args.command == "yellow-wave":
        config = YellowWaveConfig(
            token=args.token,
            api_base_url=args.api_url,
            web_base_url=args.web_url,
            client_header_name=args.header_name,
            client_header_value=args.header_val,
            sign_key=args.sign_key,
        )
        _stream_generator_output(
            download_yellowwave_stream(
                url=args.url,
                config=config,
                output_dir=args.out,
                naming_pattern=args.pattern,
                audio_format=args.format,
                create_playlist_subfolder=args.create_playlist_folder,
                playlist_folder_pattern=args.playlist_folder_pattern,
            )
        )

    elif args.command == "convert":
        _stream_generator_output(
            convert_media_stream(
                input_path=args.path,
                target_format=args.format,
                folder_postfix=args.postfix,
                save_in_current=args.in_current,
                file_filter=args.filter,
                delete_source=args.delete_source,
                dry_run=args.dry_run,
            )
        )

    elif args.command == "rename":
        if not args.dry_run:
            print("⏳ Сортировка и перенумерация...", flush=True)
        result = format_track_numbers(
            folder_path=args.path,
            file_filter=args.filter,
            folder_postfix=args.postfix,
            save_in_current=args.in_current,
            dry_run=args.dry_run,
        )
        print(result, flush=True)

    elif args.command == "undo":
        print("⏳ Выполняется откат последнего переименования...", flush=True)
        result = undo_last_renaming(args.path)
        print(result, flush=True)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("⏹ Операция остановлена пользователем.", flush=True)
        sys.exit(130)