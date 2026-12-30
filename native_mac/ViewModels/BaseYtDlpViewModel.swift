import Foundation
import SwiftUI

/// --- БАЗОВАЯ VIEWMODEL ДЛЯ ВСЕХ ПОДВКЛАДОК YT-DLP ---
@MainActor
class BaseYtDlpViewModel: ObservableObject {
    let runner = BridgeRunner()

    @Published var items: [YtDlpTrackItem] = []
    @Published var downloadFormat: AppConfig.YtDlpDownloadFormat
    @Published var trackNamingPattern: AppConfig.YtDlpTrackNamingPattern
    @Published var createSubfolder: Bool
    @Published var subfolderName: String

    init(
        downloadFormat: AppConfig.YtDlpDownloadFormat = .mp3Best,
        trackNamingPattern: AppConfig.YtDlpTrackNamingPattern = .title,
        createSubfolder: Bool = false,
        subfolderName: String = ""
    ) {
        self.downloadFormat = downloadFormat
        self.trackNamingPattern = trackNamingPattern
        self.createSubfolder = createSubfolder
        self.subfolderName = subfolderName
    }

    var selectedItems: [YtDlpTrackItem] {
        items.filter { $0.isSelected }
    }

    func downloadSelected(saveDir: String) {
        let request = YtDlpDownloadRequest(
            items: selectedItems,
            outputDir: saveDir,
            format: downloadFormat,
            namingPattern: trackNamingPattern,
            createSubfolder: createSubfolder,
            subfolderName: subfolderName
        )
        downloadTracks(request: request)
    }

    func downloadTracks(request: YtDlpDownloadRequest) {
        guard let args = request.toCliArguments() else {
            runner.logs = "❌ Не удалось сформировать список ссылок для загрузки.\n"
            return
        }
        runner.execute(args: args)
    }
}
