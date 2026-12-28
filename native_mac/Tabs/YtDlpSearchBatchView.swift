import SwiftUI

/// --- РЕЖИМ 2: ПОИСК И МНОГОСТРОЧНЫЕ СПИСКИ YT-DLP ---
struct YtDlpSearchBatchView: View {
    @ObservedObject var runner: BridgeRunner
    @Binding var saveDir: String

    // Поиск и источник
    @State private var searchQuery: String = ""
    @State private var searchSource: AppConfig.YtDlpSearchSource = .youtube
    @State private var searchResults: [YtDlpTrackItem] = []

    // Многострочный ввод списка треков (поповер)
    @State private var showBatchPopover: Bool = false
    @State private var batchText: String = ""

    // Параметры скачивания выбранных треков
    @State private var downloadFormat: AppConfig.YtDlpDownloadFormat = .mp3Best
    @State private var trackNamingPattern: AppConfig.YtDlpTrackNamingPattern = .indexTitle
    @State private var createSubfolder: Bool = false
    @State private var subfolderName: String = "Custom Mix"

    private var selectedItems: [YtDlpTrackItem] {
        searchResults.filter { $0.isSelected }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupBox {
                VStack(alignment: .leading, spacing: 6) {
                    // Строка 1: Однострочный поиск + кнопка многострочного списка + источник + кнопка Найти
                    HStack(spacing: 8) {
                        TextField("Введите название трека для поиска (Топ-5)...", text: $searchQuery)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit {
                                let trimmed = searchQuery.trimmingCharacters(in: .whitespaces)
                                if !trimmed.isEmpty {
                                    searchSingle(query: trimmed, source: searchSource)
                                }
                            }

                        Button(action: {
                            showBatchPopover.toggle()
                        }) {
                            Label("Список", systemImage: "text.badge.plus")
                        }
                        .help("Вставить многострочный список названий треков")
                        .popover(isPresented: $showBatchPopover, arrowEdge: .bottom) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Поиск по списку названий")
                                    .font(.headline)
                                Text("Вставьте названия треков (по одному на строке). Для каждой строки будет найден лучший вариант из выбранного источника.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)

                                TextEditor(text: $batchText)
                                    .font(.system(.callout, design: .monospaced))
                                    .frame(height: 160)
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.gray.opacity(0.3)))

                                HStack {
                                    Button("Очистить") {
                                        batchText = ""
                                    }
                                    .buttonStyle(.borderless)
                                    .foregroundColor(.secondary)

                                    Spacer()

                                    Button("Найти треки по списку") {
                                        let queries = batchText
                                            .components(separatedBy: .newlines)
                                            .map { $0.trimmingCharacters(in: .whitespaces) }
                                            .filter { !$0.isEmpty }
                                        showBatchPopover = false
                                        if !queries.isEmpty {
                                            searchBatch(queries: queries, source: searchSource)
                                        }
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .disabled(batchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                                }
                            }
                            .padding(14)
                            .frame(width: 440)
                        }

                        Picker("", selection: $searchSource) {
                            ForEach(AppConfig.YtDlpSearchSource.allCases) { src in
                                Text(src.label).tag(src)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .frame(width: 185)

                        Button(action: {
                            let trimmed = searchQuery.trimmingCharacters(in: .whitespaces)
                            if !trimmed.isEmpty {
                                searchSingle(query: trimmed, source: searchSource)
                            }
                        }) {
                            Label("Найти", systemImage: "magnifyingglass")
                        }
                        .buttonStyle(.bordered)
                        .disabled(runner.isRunning || searchQuery.trimmingCharacters(in: .whitespaces).isEmpty)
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
                        emptyPlaceholderText: "Введите название трека или вставьте треклист через «Список», чтобы подобрать аудиодорожки",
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

    private func searchSingle(query: String, source: AppConfig.YtDlpSearchSource) {
        runner.fetchJson(
            args: ["ytdlp-search", "--source", source.rawValue, "--query", query],
            statusMessage: "⏳ Поиск «\(query)» (\(source.label))...",
            as: YtDlpResolveResponse.self
        ) { response in
            searchResults = response.items
            if response.items.isEmpty {
                runner.logs += "⚠️ По запросу «\(query)» ничего не найдено.\n"
            } else {
                runner.logs += "✅ Найдено вариантов: \(response.items.count)\n"
            }
        }
    }

    private func searchBatch(queries: [String], source: AppConfig.YtDlpSearchSource) {
        guard let jsonData = try? JSONEncoder().encode(queries),
              let jsonString = String(data: jsonData, encoding: .utf8)
        else {
            runner.logs = "❌ Не удалось сформировать список запросов.\n"
            return
        }

        runner.fetchJson(
            args: ["ytdlp-search", "--source", source.rawValue, "--batch-json", jsonString],
            statusMessage: "⏳ Пакетный поиск по списку (\(queries.count) строк, источник: \(source.label))...",
            as: YtDlpResolveResponse.self
        ) { response in
            searchResults = response.items
            if response.items.isEmpty {
                runner.logs += "⚠️ По указанному списку треков ничего не найдено.\n"
            } else {
                runner.logs += "✅ Подобрано треков: \(response.items.count) (из \(queries.count) запросов)\n"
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
