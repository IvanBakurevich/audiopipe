import Combine
import Foundation
import SwiftUI

/// --- БАЗОВАЯ VIEWMODEL ДЛЯ ВСЕХ ПОДВКЛАДОК OPENMEDIA ---
@MainActor
class BaseOpenMediaDownloadViewModel: ObservableObject {
    let runner = BridgeRunner()
    private var runnerCancellable: AnyCancellable?

    @Published var items: [OpenMediaTrackItem] = []
    @Published var downloadFormat: AppConfig.OpenMediaDownloadFormat
    @Published var trackNamingPattern: AppConfig.OpenMediaTrackNamingPattern
    @Published var createSubfolder: Bool
    @Published var subfolderName: String

    init(
        downloadFormat: AppConfig.OpenMediaDownloadFormat = .mp3Best,
        trackNamingPattern: AppConfig.OpenMediaTrackNamingPattern = .title,
        createSubfolder: Bool = false,
        subfolderName: String = ""
    ) {
        self.downloadFormat = downloadFormat
        self.trackNamingPattern = trackNamingPattern
        self.createSubfolder = createSubfolder
        self.subfolderName = subfolderName

        // Пробрасываем события изменения runner (isRunning / logs) наверх в ViewModel для мгновенного обновления UI
        runnerCancellable = runner.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
    }

    var selectedItems: [OpenMediaTrackItem] {
        items.filter { $0.isSelected }
    }

    /// Форматированная суммарная длительность выбранных треков (например, "35:56" или "1 ч 14 мин")
    var formattedSelectedDuration: String? {
        DurationFormatter.sumFormatted(selectedItems.map(\.duration))
    }

    func downloadSelected(saveDir: String) {
        let request = OpenMediaDownloadRequest(
            items: selectedItems,
            outputDir: saveDir,
            format: downloadFormat,
            namingPattern: trackNamingPattern,
            createSubfolder: createSubfolder,
            subfolderName: subfolderName
        )
        downloadTracks(request: request)
    }

    func downloadTracks(request: OpenMediaDownloadRequest) {
        guard let args = request.toCliArguments() else {
            runner.logs = "❌ Не удалось сформировать список ссылок для загрузки.\n"
            return
        }
        runner.execute(args: args)
    }
}
