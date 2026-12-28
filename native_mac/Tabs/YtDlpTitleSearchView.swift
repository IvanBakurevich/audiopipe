import SwiftUI

/// --- РЕЖИМ 2: ПОИСК ОДИНОЧНОГО ТРЕКА ПО НАЗВАНИЮ (ТОП-5) ---
struct YtDlpTitleSearchView: View {
    @ObservedObject var runner: BridgeRunner
    @Binding var saveDir: String

    @State private var searchQuery: String = ""
    @State private var searchSource: AppConfig.YtDlpSearchSource = .both
    @State private var preferCleanAudio: Bool = true
    @State private var searchResults: [YtDlpTrackItem] = []

    @State private var downloadFormat: AppConfig.YtDlpDownloadFormat = .mp3Best
    @State private var trackNamingPattern: AppConfig.YtDlpTrackNamingPattern = .title
    @State private var createSubfolder: Bool = false
    @State private var subfolderName: String = "Custom Mix"

    private var selectedItems: [YtDlpTrackItem] {
        searchResults.filter { $0.isSelected }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupBox {
                VStack(alignment: .leading, spacing: 6) {
                    // Строка 1: Название трека -> Источник (дропдаун) -> Приоритет аудио -> Найти
                    HStack(alignment: .bottom, spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Название трека (Топ-5 результатов)")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            TextField("Например: Kanye West - Carnival...", text: $searchQuery)
                                .textFieldStyle(.roundedBorder)
                                .onSubmit {
                                    let trimmed = searchQuery.trimmingCharacters(in: .whitespaces)
                                    if !trimmed.isEmpty {
                                        searchSingle(query: trimmed, source: searchSource, preferAudio: preferCleanAudio)
                                    }
                                }
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Источник")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $searchSource) {
                                ForEach(AppConfig.YtDlpSearchSource.allCases) { src in
                                    Text(src.label).tag(src)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 130)
                        }
                        YtDlpPreferAudioToggle(isOn: $preferCleanAudio)

                        Button(action: {
                            let trimmed = searchQuery.trimmingCharacters(in: .whitespaces)
                            if !trimmed.isEmpty {
                                searchSingle(query: trimmed, source: searchSource, preferAudio: preferCleanAudio)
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
                        emptyPlaceholderText: "Введите название трека и нажмите «Найти», чтобы сравнить варианты с YouTube и SoundCloud",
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

    private func searchSingle(query: String, source: AppConfig.YtDlpSearchSource, preferAudio: Bool) {
        searchResults = []

        var args = ["ytdlp-search", "--source", source.rawValue, "--query", query]
        if preferAudio {
            args.append("--prefer-audio")
        }

        runner.fetchJson(
            args: args,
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

    private func downloadTracks(request: YtDlpDownloadRequest) {
        guard let args = request.toCliArguments() else {
            runner.logs = "❌ Не удалось сформировать список ссылок для загрузки.\n"
            return
        }
        runner.execute(args: args)
    }
}
