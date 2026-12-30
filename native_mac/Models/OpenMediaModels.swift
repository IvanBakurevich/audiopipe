import Foundation

/// Элемент найденного трека или видео (строка таблицы выбора)
struct OpenMediaTrackItem: Identifiable, Codable, Hashable {
    let id: String
    let source: String // "YT" или "SC"
    let title: String
    let channel: String
    let duration: String
    let url: String
    var isSelected: Bool

    enum CodingKeys: String, CodingKey {
        case id, source, title, channel, duration, url, isSelected
    }

    init(
        id: String = UUID().uuidString,
        source: String,
        title: String,
        channel: String,
        duration: String,
        url: String,
        isSelected: Bool = true
    ) {
        self.id = id
        self.source = source
        self.title = title
        self.channel = channel
        self.duration = duration
        self.url = url
        self.isSelected = isSelected
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        source = try container.decode(String.self, forKey: .source)
        title = try container.decode(String.self, forKey: .title)
        channel = try container.decodeIfPresent(String.self, forKey: .channel) ?? ""
        duration = try container.decodeIfPresent(String.self, forKey: .duration) ?? "--:--"
        url = try container.decode(String.self, forKey: .url)
        isSelected = try container.decodeIfPresent(Bool.self, forKey: .isSelected) ?? true
    }
}

/// Ответ Python-бэкенда при разборе ссылки или поиске треков
struct OpenMediaResolveResponse: Codable {
    let playlistTitle: String?
    let items: [OpenMediaTrackItem]
    let skippedCount: Int
    let totalInputCount: Int
    let inputDuplicatesRemoved: Int
    let resultDuplicatesRemoved: Int
    let notFoundQueries: [String]

    enum CodingKeys: String, CodingKey {
        case playlistTitle = "playlist_title"
        case items
        case skippedCount = "skipped_count"
        case totalInputCount = "total_input_count"
        case inputDuplicatesRemoved = "input_duplicates_removed"
        case resultDuplicatesRemoved = "result_duplicates_removed"
        case notFoundQueries = "not_found_queries"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        playlistTitle = try container.decodeIfPresent(String.self, forKey: .playlistTitle)
        items = try container.decode([OpenMediaTrackItem].self, forKey: .items)
        skippedCount = try container.decodeIfPresent(Int.self, forKey: .skippedCount) ?? 0
        totalInputCount = try container.decodeIfPresent(Int.self, forKey: .totalInputCount) ?? 0
        inputDuplicatesRemoved = try container.decodeIfPresent(Int.self, forKey: .inputDuplicatesRemoved) ?? 0
        resultDuplicatesRemoved = try container.decodeIfPresent(Int.self, forKey: .resultDuplicatesRemoved) ?? 0
        notFoundQueries = try container.decodeIfPresent([String].self, forKey: .notFoundQueries) ?? []
    }
}

/// DTO запроса на скачивание выбранных треков
struct OpenMediaDownloadRequest {
    let items: [OpenMediaTrackItem]
    let outputDir: String
    let format: AppConfig.OpenMediaDownloadFormat
    let namingPattern: AppConfig.OpenMediaTrackNamingPattern
    let createSubfolder: Bool
    let subfolderName: String

    func toCliArguments() -> [String]? {
        let payload = items.map { ["url": $0.url, "title": $0.title] }
        guard let itemsData = try? JSONEncoder().encode(payload),
              let itemsJson = String(data: itemsData, encoding: .utf8)
        else {
            return nil
        }

        var args = [
            "ytdlp-download",
            "--items-json", itemsJson,
            "--out", outputDir,
            "--format", format.rawValue,
            "--pattern", namingPattern.rawValue,
        ]
        if createSubfolder {
            args.append("--create-subfolder")
            args.append(contentsOf: ["--subfolder-name", subfolderName])
        }
        return args
    }
}
