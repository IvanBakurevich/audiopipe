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

    static let yellowWaveNamingPatterns = [
        "001 - Исполнитель - Название",
        "001 - Название",
        "Исполнитель - Название",
        "Название"
    ]

    static let yellowWaveQualityModes = [
    "Lossless (FLAC / AAC)",
    "MP3 (до 320 kbps)"
    ]   

}
