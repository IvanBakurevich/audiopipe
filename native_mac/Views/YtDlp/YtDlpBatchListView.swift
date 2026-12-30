import SwiftUI
import UniformTypeIdentifiers

/// --- РЕЖИМ 3: ПАКЕТНЫЙ ПОДБОР ПО ТРЕКЛИСТУ ИЛИ .TXT ФАЙЛУ ---
struct YtDlpBatchListView: View {
    @ObservedObject var runner: BridgeRunner
    @Binding var saveDir: String

    // Сохранённый текст списка и черновик для поповера
    @State private var batchText: String = ""
    @State private var draftText: String = ""
    @State private var showEditorSheet: Bool = false
    @State private var loadedFileName: String? = nil

    @State private var searchSource: AppConfig.YtDlpBatchSource = .youtube
    @State private var preferCleanAudio: Bool = true
    @State private var searchResults: [YtDlpTrackItem] = []

    @State private var downloadFormat: AppConfig.YtDlpDownloadFormat = .mp3Best
    @State private var trackNamingPattern: AppConfig.YtDlpTrackNamingPattern = .indexTitle
    @State private var createSubfolder: Bool = true
    @State private var subfolderName: String = "Custom Mix"

    private var parsedQueries: [String] {
        batchText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private var selectedItems: [YtDlpTrackItem] {
        searchResults.filter { $0.isSelected }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupBox {
                VStack(alignment: .leading, spacing: 6) {
                    // Строка 1: Список треков + Из файла -> Источник (дропдаун 130pt) -> Приоритет аудио -> Найти
                    HStack(alignment: .bottom, spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text("Список названий треков (по одному на строке)")
                                    .font(.caption.bold())
                                    .foregroundColor(.secondary)

                                if let fileName = loadedFileName {
                                    Text("• файл: \(fileName)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                            }

                            HStack(spacing: 6) {
                                Button(action: {
                                    draftText = batchText
                                    showEditorSheet.toggle()
                                }) {
                                    HStack(spacing: 6) {
                                        Image(systemName: "square.and.pencil")
                                        Text(parsedQueries.isEmpty
                                            ? "Ввести или отредактировать список..."
                                            : "Список треков: \(parsedQueries.count) строк (изменить...)")
                                            .lineLimit(1)
                                        Spacer()
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered)
                                .sheet(isPresented: $showEditorSheet) {
                                    VStack(alignment: .leading, spacing: 10) {
                                        Text("Редактор списка треков")
                                            .font(.headline)
                                        Text("Вставьте или отредактируйте названия треков (по одному на строке). Нажмите «Сохранить», чтобы применить изменения.")
                                            .font(.caption)
                                            .foregroundColor(.secondary)

                                        TextEditor(text: $draftText)
                                            .font(.system(.callout, design: .monospaced))
                                            .frame(height: 220)
                                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.gray.opacity(0.3)))

                                        HStack {
                                            Button("Очистить") {
                                                draftText = ""
                                            }
                                            .buttonStyle(.borderless)
                                            .foregroundColor(.secondary)

                                            Spacer()

                                            Button("Отмена") {
                                                closeEditorAndClearFocus()
                                            }
                                            .buttonStyle(.bordered)
                                            .keyboardShortcut(.cancelAction)

                                            Button("Сохранить") {
                                                batchText = draftText
                                                loadedFileName = nil
                                                closeEditorAndClearFocus()
                                            }
                                            .buttonStyle(.borderedProminent)
                                            .keyboardShortcut(.return, modifiers: .command)
                                        }
                                    }
                                    .padding(16)
                                    .frame(width: 480)
                                }

                                Button(action: importFromTxtFile) {
                                    Label("Из файла", systemImage: "doc.text")
                                }
                                .buttonStyle(.bordered)
                                .fixedSize()
                                .help("Загрузить список треков из текстового файла (.txt)")
                            }
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Источник")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $searchSource) {
                                ForEach(AppConfig.YtDlpBatchSource.allCases) { src in
                                    Text(src.label).tag(src)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 130)
                        }

                        YtDlpPreferAudioToggle(isOn: $preferCleanAudio)
                        Button(action: {
                            searchBatch(queries: parsedQueries, source: searchSource, preferAudio: preferCleanAudio)
                        }) {
                            Label("Найти", systemImage: "magnifyingglass")
                        }
                        .buttonStyle(.bordered)
                        .disabled(runner.isRunning || parsedQueries.isEmpty)
                    }

                    // Строка 2 и 3: Общая таблица треков и настройки скачивания
                    YtDlpTrackSelectionSection(
                        runner: runner,
                        items: $searchResults,
                        saveDir: $saveDir,
                        downloadFormat: $downloadFormat,
                        trackNamingPattern: $trackNamingPattern,
                        createSubfolder: $createSubfolder,
                        subfolderName: $subfolderName,
                        emptyPlaceholderText: "Введите список треков вручную или загрузите .txt файл, затем нажмите «Найти»",
                        isSubfolderControlsDisabled: false,
                        onDownload: downloadTracks
                    )
                }
                .padding(4)
            }
            .frame(maxHeight: .infinity)

            // Нижняя панель кнопок
            YtDlpBottomActionBar(
                runner: runner,
                selectedItems: selectedItems,
                downloadFormat: downloadFormat,
                onStartDownload: {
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
            )
        }
    }

    private func closeEditorAndClearFocus() {
        showEditorSheet = false
        DispatchQueue.main.async {
            NSApp.keyWindow?.makeFirstResponder(nil)
        }
    }

    private func importFromTxtFile() {
        SystemFilePicker.pick(chooseDirectory: false, initialPath: saveDir, allowedTypes: [.plainText]) { filePath in
            guard let content = try? String(contentsOfFile: filePath, encoding: .utf8) else {
                runner.logs = "❌ Не удалось прочитать текстовый файл: \(filePath)\n"
                return
            }
            batchText = content
            let fileURL = URL(fileURLWithPath: filePath)
            loadedFileName = fileURL.lastPathComponent
            let baseName = fileURL.deletingPathExtension().lastPathComponent
            if !baseName.isEmpty {
                subfolderName = baseName
            }
        }
    }

    private func searchBatch(queries: [String], source: AppConfig.YtDlpBatchSource, preferAudio: Bool) {
        searchResults = []
        guard let jsonData = try? JSONEncoder().encode(queries),
              let jsonString = String(data: jsonData, encoding: .utf8)
        else {
            runner.logs = "❌ Не удалось сформировать список запросов.\n"
            return
        }
        var args = ["ytdlp-search", "--source", source.rawValue, "--batch-json", jsonString]
        if preferAudio {
            args.append("--prefer-audio")
        }
        runner.fetchJson(
            args: args,
            statusMessage: "⏳ Пакетный поиск по списку (\(queries.count) строк, источник: \(source.label))...",
            as: YtDlpResolveResponse.self
        ) { response in
            searchResults = response.items

            if response.inputDuplicatesRemoved > 0 {
                runner.logs += "ℹ️ Убрано дубликатов из списка ввода: \(response.inputDuplicatesRemoved)\n"
            }
            if response.resultDuplicatesRemoved > 0 {
                runner.logs += "ℹ️ Убрано дубликатов в результатах поиска: \(response.resultDuplicatesRemoved)\n"
            }
            if !response.notFoundQueries.isEmpty {
                let joined = response.notFoundQueries.joined(separator: ", ")
                runner.logs += "⚠️ Не найдено (\(response.notFoundQueries.count)): \(joined)\n"
            }

            if response.items.isEmpty {
                runner.logs += "⚠️ По указанному списку треков ничего не найдено.\n"
            } else {
                runner.logs += "✅ Готово! Подобрано треков: \(response.items.count)\n"
            }
        }
    }

    private func downloadTracks(request: YtDlpDownloadRequest) {
        guard let args = request.toCliArguments() else {
            runner.logs = "❌ Не удалось сформировать список ссылок для загрузки.\n"
            return
        }
        runner.execute(args: args)
    }
}
