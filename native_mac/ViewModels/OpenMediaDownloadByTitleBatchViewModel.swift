import Foundation
import SwiftUI

/// --- VIEWMODEL ПОДВКЛАДКИ 3: ПАКЕТНЫЙ ПОДБОР ПО ТРЕКЛИСТУ ИЛИ ФАЙЛУ ---
@MainActor
final class OpenMediaDownloadByTitleBatchViewModel: BaseOpenMediaDownloadViewModel {
    @Published var batchText: String = ""
    @Published var loadedFileName: String? = nil
    @Published var searchSource: AppConfig.OpenMediaByTitleBatchSource = .youtube
    @Published var preferCleanAudio: Bool = true

    init() {
        super.init(
            downloadFormat: .mp3Best,
            trackNamingPattern: .indexTitle,
            createSubfolder: true,
            subfolderName: "Custom Mix"
        )
    }

    var searchResults: [OpenMediaTrackItem] {
        get { items }
        set { items = newValue }
    }

    var parsedQueries: [String] {
        batchText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    func importFromFile(path: String) {
        guard let content = try? String(contentsOfFile: path, encoding: .utf8) else {
            runner.logs = "❌ Не удалось прочитать текстовый файл: \(path)\n"
            return
        }
        batchText = content
        let fileURL = URL(fileURLWithPath: path)
        loadedFileName = fileURL.lastPathComponent
        let baseName = fileURL.deletingPathExtension().lastPathComponent
        if !baseName.isEmpty {
            subfolderName = baseName
        }
    }

    func searchBatch() {
        let queries = parsedQueries
        guard !queries.isEmpty else { return }

        items = []

        guard let jsonData = try? JSONEncoder().encode(queries),
              let jsonString = String(data: jsonData, encoding: .utf8)
        else {
            runner.logs = "❌ Не удалось сформировать список запросов.\n"
            return
        }

        var args = ["ytdlp-search", "--source", searchSource.rawValue, "--batch-json", jsonString]
        if preferCleanAudio {
            args.append("--prefer-audio")
        }

        runner.fetchJson(
            args: args,
            statusMessage: "⏳ Пакетный поиск по списку (\(queries.count) строк, источник: \(searchSource.label))...",
            as: OpenMediaResolveResponse.self
        ) { [weak self] response in
            guard let self else { return }
            self.items = response.items

            if response.inputDuplicatesRemoved > 0 {
                self.runner.logs += "ℹ️ Убрано дубликатов из списка ввода: \(response.inputDuplicatesRemoved)\n"
            }
            if response.resultDuplicatesRemoved > 0 {
                self.runner.logs += "ℹ️ Убрано дубликатов в результатах поиска: \(response.resultDuplicatesRemoved)\n"
            }
            if !response.notFoundQueries.isEmpty {
                let joined = response.notFoundQueries.joined(separator: ", ")
                self.runner.logs += "⚠️ Не найдено (\(response.notFoundQueries.count)): \(joined)\n"
            }

            if response.items.isEmpty {
                self.runner.logs += "⚠️ По указанному списку треков ничего не найдено.\n"
            } else {
                self.runner.logs += "✅ Готово! Подобрано треков: \(response.items.count)\n"
            }
        }
    }
}
