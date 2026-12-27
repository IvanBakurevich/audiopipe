import Foundation

/// Элемент найденного трека или видео (строка таблицы выбора)
struct YtDlpTrackItem: Identifiable, Codable, Hashable {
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
struct YtDlpResolveResponse: Codable {
    let playlistTitle: String?
    let items: [YtDlpTrackItem]

    enum CodingKeys: String, CodingKey {
        case playlistTitle = "playlist_title"
        case items
    }
}

/// DTO запроса на скачивание выбранных треков
struct YtDlpDownloadRequest {
    let urls: [String]
    let outputDir: String
    let format: AppConfig.YtDlpDownloadFormat
    let namingPattern: AppConfig.YtDlpTrackNamingPattern
    let createSubfolder: Bool
    let subfolderName: String
}
