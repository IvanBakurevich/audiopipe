import Foundation
import SwiftUI

/// --- VIEWMODEL ПОДВКЛАДКИ 1: ЗАГРУЗКА ПО ССЫЛКЕ (URL) ---
@MainActor
final class YtDlpUrlViewModel: ObservableObject {
    @Published var url: String = "" {
        didSet {
            // Пересчитываем доступные режимы только если сама строка URL реально изменилась
            if oldValue != url {
                let analysis = YtDlpUrlAnalyzer.analyze(trimmedUrl)
                resolveMode = analysis.defaultMode
            }
        }
    }

    @Published var resolveMode: YtDlpUrlResolveMode = .single
    @Published var resolvedItems: [YtDlpTrackItem] = []
    @Published var resolvedPlaylistTitle: String? = nil

    @Published var downloadFormat: AppConfig.YtDlpDownloadFormat = .mp3Best
    @Published var trackNamingPattern: AppConfig.YtDlpTrackNamingPattern = .title
    @Published var createSubfolder: Bool = false
    @Published var subfolderName: String = ""

    var trimmedUrl: String {
        url.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var urlAnalysis: YtDlpUrlAnalysis {
        YtDlpUrlAnalyzer.analyze(trimmedUrl)
    }

    var selectedItems: [YtDlpTrackItem] {
        resolvedItems.filter { $0.isSelected }
    }

    func resolveUrl(runner: BridgeRunner) {
        let targetUrl = trimmedUrl
        let mode = resolveMode
        guard urlAnalysis.isValid else { return }

        resolvedItems = []
        resolvedPlaylistTitle = nil

        let args = [
            "ytdlp-resolve",
            "--url", targetUrl,
            "--mode", mode.rawValue,
        ]

        runner.fetchJson(
            args: args,
            statusMessage: "⏳ Получение информации по ссылке (\(mode.label))...",
            as: YtDlpResolveResponse.self
        ) { [weak self] response in
            guard let self else { return }
            self.resolvedPlaylistTitle = response.playlistTitle
            self.resolvedItems = response.items

            let skippedNote = response.skippedCount > 0
                ? " (⚠️ пропущено недоступных: \(response.skippedCount))"
                : ""

            if let title = response.playlistTitle, !title.isEmpty {
                self.createSubfolder = true
                self.subfolderName = title
                runner.logs += "✅ Плейлист «\(title)»: найдено треков — \(response.items.count)\(skippedNote)\n"
            } else {
                let trackTitle = response.items.first?.title ?? "Трек"
                runner.logs += "✅ Найдено: \(trackTitle)\(skippedNote)\n"
            }
        }
    }

    func downloadSelected(runner: BridgeRunner, saveDir: String) {
        let request = YtDlpDownloadRequest(
            items: selectedItems,
            outputDir: saveDir,
            format: downloadFormat,
            namingPattern: trackNamingPattern,
            createSubfolder: createSubfolder,
            subfolderName: subfolderName
        )
        downloadTracks(request: request, runner: runner)
    }

    func downloadTracks(request: YtDlpDownloadRequest, runner: BridgeRunner) {
        guard let args = request.toCliArguments() else {
            runner.logs = "❌ Не удалось сформировать список ссылок для загрузки.\n"
            return
        }
        runner.execute(args: args)
    }
}
