import Foundation
import SwiftUI

/// --- БАЗОВАЯ VIEWMODEL ДЛЯ ВСЕХ ПОДВКЛАДОК YT-DLP ---
@MainActor
class BaseOpenMediaDownloadViewModel: ObservableObject {
    let runner = BridgeRunner()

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
    }

    var selectedItems: [OpenMediaTrackItem] {
        items.filter { $0.isSelected }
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
