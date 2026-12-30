import Foundation
import SwiftUI

/// --- VIEWMODEL ПОДВКЛАДКИ 2: ПОИСК ОДИНОЧНОГО ТРЕКА ПО НАЗВАНИЮ ---
@MainActor
final class YtDlpTitleSearchViewModel: BaseYtDlpViewModel {
    @Published var searchQuery: String = ""
    @Published var searchSource: AppConfig.YtDlpSearchSource = .both
    @Published var preferCleanAudio: Bool = true

    init() {
        super.init(
            downloadFormat: .mp3Best,
            trackNamingPattern: .title,
            createSubfolder: false,
            subfolderName: "Custom Mix"
        )
    }

    var searchResults: [YtDlpTrackItem] {
        get { items }
        set { items = newValue }
    }

    func searchSingle() {
        let trimmed = searchQuery.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }

        items = []
        var args = ["ytdlp-search", "--source", searchSource.rawValue, "--query", trimmed]
        if preferCleanAudio {
            args.append("--prefer-audio")
        }

        runner.fetchJson(
            args: args,
            statusMessage: "⏳ Поиск «\(trimmed)» (\(searchSource.label))...",
            as: YtDlpResolveResponse.self
        ) { [weak self] response in
            guard let self else { return }
            self.items = response.items
            if response.items.isEmpty {
                self.runner.logs += "⚠️ По запросу «\(trimmed)» ничего не найдено.\n"
            } else {
                self.runner.logs += "✅ Найдено вариантов: \(response.items.count)\n"
            }
        }
    }
}
