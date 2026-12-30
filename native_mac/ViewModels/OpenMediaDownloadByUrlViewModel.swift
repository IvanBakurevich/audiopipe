import Foundation
import SwiftUI

/// --- VIEWMODEL ПОДВКЛАДКИ 1: ЗАГРУЗКА ПО ССЫЛКЕ (URL) ---
@MainActor
final class OpenMediaDownloadByUrlViewModel: BaseOpenMediaDownloadViewModel {
    @Published var url: String = "" {
        didSet {
            if oldValue != url {
                let analysis = OpenMediaUrlAnalyzer.analyze(trimmedUrl)
                resolveMode = analysis.defaultMode
            }
        }
    }

    @Published var resolveMode: OpenMediaUrlResolveMode = .single
    @Published var resolvedPlaylistTitle: String? = nil

    var resolvedItems: [OpenMediaTrackItem] {
        get { items }
        set { items = newValue }
    }

    var trimmedUrl: String {
        url.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var urlAnalysis: OpenMediaUrlAnalysis {
        OpenMediaUrlAnalyzer.analyze(trimmedUrl)
    }

    func resolveUrl() {
        let targetUrl = trimmedUrl
        let mode = resolveMode
        guard urlAnalysis.isValid else { return }

        items = []
        resolvedPlaylistTitle = nil

        let args = [
            "ytdlp-resolve",
            "--url", targetUrl,
            "--mode", mode.rawValue,
        ]

        runner.fetchJson(
            args: args,
            statusMessage: "⏳ Получение информации по ссылке (\(mode.label))...",
            as: OpenMediaResolveResponse.self
        ) { [weak self] response in
            guard let self else { return }
            self.resolvedPlaylistTitle = response.playlistTitle
            self.items = response.items

            let skippedNote = response.skippedCount > 0
                ? " (⚠️ пропущено недоступных: \(response.skippedCount))"
                : ""

            if let title = response.playlistTitle, !title.isEmpty {
                self.createSubfolder = true
                self.subfolderName = title
                self.runner.logs += "✅ Плейлист «\(title)»: найдено треков — \(response.items.count)\(skippedNote)\n"
            } else {
                let trackTitle = response.items.first?.title ?? "Трек"
                self.runner.logs += "✅ Найдено: \(trackTitle)\(skippedNote)\n"
            }
        }
    }
}
