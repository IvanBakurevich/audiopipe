import Foundation

// --- ОБЩИЕ КОНСТАНТЫ (Эталон из core/config.py) ---
enum AppConfig {
    static var defaultContentDir: String {
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Documents")
            .appendingPathComponent("Ect")
            .appendingPathComponent("AudioPipeContents")
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url.path
    }


    enum TargetAudioFormat: String, CaseIterable, Identifiable {
    case mp3 = "mp3"
    case m4a = "m4a"
    case wav = "wav"
    case flac = "flac"

    var id: String { rawValue }
    var label: String { rawValue.uppercased() }

    var qualityHint: String {
        switch self {
        case .mp3: return "Качество: максимальное (VBR ~256 kbps)"
        case .m4a: return "Кодек: AAC 256 kbps"
        case .flac: return "Формат без потерь (Lossless)"
        case .wav: return "Несжатый поток (PCM)"
        }
    }
}


    enum MediaFileFilter: String, CaseIterable, Identifiable {
        case allAudio = "all_audio"
        case allVideo = "all_video"
        case allMedia = "all_media"
        case mp3 = "mp3"
        case m4a = "m4a"
        case flac = "flac"
        case wav = "wav"
        case ogg = "ogg"
        case aac = "aac"

        var id: String { rawValue }

        var label: String {
            switch self {
            case .allAudio: return "Все аудио"
            case .allVideo: return "Все видео"
            case .allMedia: return "Все медиа"
            case .mp3: return "MP3"
            case .m4a: return "M4A"
            case .flac: return "FLAC"
            case .wav: return "WAV"
            case .ogg: return "OGG"
            case .aac: return "AAC"
            }
        }

        var extensionsHint: String {
            switch self {
            case .allAudio: return ".mp3, .m4a, .aac, .flac, .wav, .ogg"
            case .allVideo: return ".mp4, .avi, .mkv, .mov, .wmv, .flv, .webm"
            case .allMedia: return "Все поддерживаемые аудио и видео"
            default: return ".\(rawValue)"
            }
        }
    }

    enum TrackNamingPattern: String, CaseIterable, Identifiable {
        case indexArtistTitle = "index_artist_title"
        case indexTitle = "index_title"
        case artistTitle = "artist_title"
        case title = "title"

        var id: String { rawValue }

        var label: String {
            switch self {
            case .indexArtistTitle: return "001 - Исполнитель - Название"
            case .indexTitle: return "001 - Название"
            case .artistTitle: return "Исполнитель - Название"
            case .title: return "Название"
            }
        }
    }

    enum PlaylistFolderPattern: String, CaseIterable, Identifiable {
        case title = "title"
        case titleDatetime = "title_datetime"
        case datetimeTitle = "datetime_title"

        var id: String { rawValue }

        var label: String {
            switch self {
            case .title: return "Название"
            case .titleDatetime: return "Название — Дата и время"
            case .datetimeTitle: return "Дата и время — Название"
            }
        }
    }

    enum YellowWaveAudioFormat: String, CaseIterable, Identifiable {
        case lossless = "lossless"
        case mp3 = "mp3"

        var id: String { rawValue }

        var label: String {
            switch self {
            case .lossless: return "Lossless (FLAC / AAC)"
            case .mp3: return "MP3 (до 320 kbps)"
            }
        }
    }
}
