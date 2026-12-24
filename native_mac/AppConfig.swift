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

    static let targetFormats = ["MP3", "M4A", "WAV", "FLAC"]
    static let renameFilters = ["ВСЕ АУДИО", "ВСЕ МЕДИА (АУДИО + ВИДЕО)"] + targetFormats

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
