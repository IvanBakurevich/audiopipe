import SwiftUI

/// --- РЕЖИМ 1: ЗАГРУЗКА YT-DLP ПО ССЫЛКЕ (URL) ---
struct YtDlpUrlDownloadView: View {
    @ObservedObject var runner: BridgeRunner
    @Binding var url: String
    @Binding var saveDir: String

    @State private var resolveMode: YtDlpUrlResolveMode = .single
    @State private var resolvedItems: [YtDlpTrackItem] = []
    @State private var resolvedPlaylistTitle: String? = nil

    @State private var downloadFormat: AppConfig.YtDlpDownloadFormat = .mp3Best
    @State private var trackNamingPattern: AppConfig.YtDlpTrackNamingPattern = .title
    @State private var createSubfolder: Bool = false
    @State private var subfolderName: String = ""

    @State private var showUrlExamplesPopover: Bool = false

    private var trimmedUrl: String {
        url.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var urlAnalysis: YtDlpUrlAnalysis {
        YtDlpUrlAnalyzer.analyze(trimmedUrl)
    }

    private var selectedItems: [YtDlpTrackItem] {
        resolvedItems.filter { $0.isSelected }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupBox {
                VStack(alignment: .leading, spacing: 6) {
                    // Строка 1: Поле URL -> Режим (контекстный дропдаун) -> Кнопка Найти
                    HStack(alignment: .bottom, spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text("Ссылка на видео, трек или плейлист (YouTube / SoundCloud)")
                                    .font(.caption.bold())
                                    .foregroundColor(.secondary)

                                Button(action: {
                                    showUrlExamplesPopover.toggle()
                                }) {
                                    Image(systemName: "questionmark.circle")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .buttonStyle(.borderless)
                                .help("Показать примеры поддерживаемых ссылок")
                                .popover(isPresented: $showUrlExamplesPopover, arrowEdge: .trailing) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("Примеры поддерживаемых ссылок")
                                            .font(.headline)

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("YouTube:")
                                                .font(.caption.bold())
                                                .foregroundStyle(.primary)
                                            Text(verbatim: "https://youtube.com")
                                            Text(verbatim: "https://youtube.com")
                                            Text(verbatim: "https://youtube.com  (Джем)")
                                        }
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.secondary)

                                        Divider()

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("SoundCloud:")
                                                .font(.caption.bold())
                                                .foregroundStyle(.primary)
                                            Text(verbatim: "https://soundcloud.com")
                                            Text(verbatim: "https://soundcloud.com")
                                        }
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.secondary)
                                    }
                                    .padding(12)
                                    .frame(width: 430)
                                }

                                Spacer()

                                if urlAnalysis.isInvalidInput {
                                    Text("⚠️ Укажите корректную ссылку на YouTube или SoundCloud")
                                        .font(.caption2)
                                        .foregroundColor(.red)
                                }
                            }

                            TextField("https://youtube.com... или https://soundcloud.com...", text: $url)
                                .textFieldStyle(.roundedBorder)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(urlAnalysis.isInvalidInput ? Color.red.opacity(0.8) : Color.clear, lineWidth: 1)
                                )
                                .onChange(of: url) { _, newValue in
                                    let analysis = YtDlpUrlAnalyzer.analyze(newValue)
                                    resolveMode = analysis.defaultMode
                                }
                                .onSubmit {
                                    if urlAnalysis.isValid {
                                        resolveUrl(targetUrl: trimmedUrl, mode: resolveMode)
                                    }
                                }
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Режим")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $resolveMode) {
                                ForEach(urlAnalysis.availableModes) { mode in
                                    Text(mode.label).tag(mode)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 175)
                            .disabled(!urlAnalysis.isValid || urlAnalysis.availableModes.count <= 1)
                        }

                        Button(action: {
                            resolveUrl(targetUrl: trimmedUrl, mode: resolveMode)
                        }) {
                            Label("Найти", systemImage: "magnifyingglass")
                        }
                        .buttonStyle(.bordered)
                        .disabled(runner.isRunning || !urlAnalysis.isValid)
                    }

                    // Строка 2 и 3: Общая таблица треков и настройки скачивания
                    YtDlpTrackSelectionSection(
                        runner: runner,
                        items: $resolvedItems,
                        saveDir: $saveDir,
                        downloadFormat: $downloadFormat,
                        trackNamingPattern: $trackNamingPattern,
                        createSubfolder: $createSubfolder,
                        subfolderName: $subfolderName,
                        emptyPlaceholderText: "Вставьте ссылку на трек или плейлист и нажмите «Найти», чтобы загрузить список дорожек",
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

    private func resolveUrl(targetUrl: String, mode: YtDlpUrlResolveMode) {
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
        ) { response in
            resolvedPlaylistTitle = response.playlistTitle
            resolvedItems = response.items

            let skippedNote = response.skippedCount > 0
                ? " (⚠️ пропущено недоступных: \(response.skippedCount))"
                : ""

            if let title = response.playlistTitle, !title.isEmpty {
                createSubfolder = true
                subfolderName = title
                runner.logs += "✅ Плейлист «\(title)»: найдено треков — \(response.items.count)\(skippedNote)\n"
            } else {
                let trackTitle = response.items.first?.title ?? "Трек"
                runner.logs += "✅ Найдено: \(trackTitle)\(skippedNote)\n"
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
