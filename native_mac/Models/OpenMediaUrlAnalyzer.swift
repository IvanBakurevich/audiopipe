import Foundation

/// Режимы разбора прямой ссылки на первой подвкладке
enum OpenMediaUrlResolveMode: String, CaseIterable, Identifiable {
    case single
    case playlist
    case jamUrl25 = "jam_url_25"
    case jamUrl50 = "jam_url_50"
    case jamTrack25 = "jam_track_25"
    case jamTrack50 = "jam_track_50"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .single: return "Только трек"
        case .playlist: return "Весь плейлист"
        case .jamUrl25: return "Джем из ссылки (25)"
        case .jamUrl50: return "Джем из ссылки (50)"
        case .jamTrack25: return "Джем по треку (25)"
        case .jamTrack50: return "Джем по треку (50)"
        }
    }
}

/// Результат анализа вставленной ссылки: валидность, доступные опции и рекомендуемый режим
struct OpenMediaUrlAnalysis {
    let isValid: Bool
    let isInvalidInput: Bool
    let availableModes: [OpenMediaUrlResolveMode]
    let defaultMode: OpenMediaUrlResolveMode

    static let empty = OpenMediaUrlAnalysis(
        isValid: false,
        isInvalidInput: false,
        availableModes: [.single],
        defaultMode: .single
    )
}

/// Изолированный анализатор ссылок YouTube и SoundCloud
enum OpenMediaUrlAnalyzer {
    static func analyze(_ rawUrl: String) -> OpenMediaUrlAnalysis {
        let trimmed = rawUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .empty
        }

        guard let parsed = URL(string: trimmed),
              let scheme = parsed.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = parsed.host?.lowercased()
        else {
            return OpenMediaUrlAnalysis(isValid: false, isInvalidInput: true, availableModes: [.single], defaultMode: .single)
        }

        let isYoutube = host == "youtu.be" || host == "youtube.com" || host.hasSuffix(".youtube.com")
        let isSoundCloud = host == "soundcloud.com" || host.hasSuffix(".soundcloud.com")
        let hasPath = parsed.path.count > 1 || (parsed.query?.isEmpty == false)

        guard (isYoutube || isSoundCloud) && hasPath else {
            return OpenMediaUrlAnalysis(isValid: false, isInvalidInput: true, availableModes: [.single], defaultMode: .single)
        }

        if isYoutube {
            return analyzeYoutube(parsed)
        } else {
            return analyzeSoundCloud(parsed)
        }
    }

    private static func analyzeYoutube(_ url: URL) -> OpenMediaUrlAnalysis {
        let pathLower = url.path.lowercased()
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let queryItems = components?.queryItems ?? []

        let videoId = queryItems.first(where: { $0.name.lowercased() == "v" })?.value
        let listId = queryItems.first(where: { $0.name.lowercased() == "list" })?.value
        let isShortVideo = url.host?.lowercased() == "youtu.be" && url.path.count > 1
        let isDedicatedPlaylistPage = pathLower.hasPrefix("/playlist")

        let hasVideo = (videoId?.isEmpty == false) || isShortVideo
        let hasList = (listId?.isEmpty == false)
        let isJamList = listId?.lowercased().hasPrefix("rd") == true

        // 1. Чистая страница плейлиста (/playlist?list=...) без конкретного видео
        if isDedicatedPlaylistPage && hasList && !hasVideo {
            return OpenMediaUrlAnalysis(
                isValid: true,
                isInvalidInput: false,
                availableModes: [.playlist],
                defaultMode: .playlist
            )
        }

        // 2. Ссылка с конкретным видео + привязанным списком (?v=XX&list=YY)
        if hasVideo && hasList {
            if isJamList {
                return OpenMediaUrlAnalysis(
                    isValid: true,
                    isInvalidInput: false,
                    availableModes: [.jamUrl25, .jamUrl50, .jamTrack25, .jamTrack50, .single],
                    defaultMode: .jamUrl25
                )
            }
            return OpenMediaUrlAnalysis(
                isValid: true,
                isInvalidInput: false,
                availableModes: [.playlist, .single, .jamTrack25, .jamTrack50],
                defaultMode: .playlist
            )
        }

        // 3. Одиночное видео без list= -> скачать трек или сгенерировать Джем по треку (25/50)
        if hasVideo {
            return OpenMediaUrlAnalysis(
                isValid: true,
                isInvalidInput: false,
                availableModes: [.single, .jamTrack25, .jamTrack50],
                defaultMode: .single
            )
        }

        return OpenMediaUrlAnalysis(isValid: true, isInvalidInput: false, availableModes: [.single], defaultMode: .single)
    }

    private static func analyzeSoundCloud(_ url: URL) -> OpenMediaUrlAnalysis {
        let pathLower = url.path.lowercased()
        let queryLower = (url.query ?? "").lowercased()

        // Чистый плейлист/альбом SoundCloud (/author/sets/album)
        if pathLower.contains("/sets/") {
            return OpenMediaUrlAnalysis(
                isValid: true,
                isInvalidInput: false,
                availableModes: [.playlist],
                defaultMode: .playlist
            )
        }

        // Одиночный трек, открытый из сета (/author/track?in=author/sets/album)
        if queryLower.contains("in=") && queryLower.contains("/sets/") {
            return OpenMediaUrlAnalysis(
                isValid: true,
                isInvalidInput: false,
                availableModes: [.single, .playlist],
                defaultMode: .single
            )
        }

        // Обычный одиночный трек SoundCloud
        return OpenMediaUrlAnalysis(
            isValid: true,
            isInvalidInput: false,
            availableModes: [.single],
            defaultMode: .single
        )
    }
}
