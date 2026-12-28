import SwiftUI

/// --- РЕЖИМ 1: ЗАГРУЗКА YT-DLP ПО ССЫЛКЕ (URL) ---
struct YtDlpUrlDownloadView: View {
    @ObservedObject var runner: BridgeRunner
    @Binding var url: String
    @Binding var saveDir: String

    @State private var resolvedItems: [YtDlpTrackItem] = []
    @State private var resolvedPlaylistTitle: String? = nil

    @State private var downloadFormat: AppConfig.YtDlpDownloadFormat = .mp3Best
    @State private var trackNamingPattern: AppConfig.YtDlpTrackNamingPattern = .title
    @State private var createSubfolder: Bool = true
    @State private var subfolderName: String = ""

    @State private var showUrlExamplesPopover: Bool = false
    @State private var showJamLimitAlert: Bool = false

    private var trimmedUrl: String {
        url.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isValidSupportedUrl: Bool {
        guard !trimmedUrl.isEmpty,
              let parsed = URL(string: trimmedUrl),
              let scheme = parsed.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = parsed.host?.lowercased()
        else {
            return false
        }

        let isYoutube = host == "youtu.be"
            || host == "youtube.com"
            || host.hasSuffix(".youtube.com")
        let isSoundCloud = host == "soundcloud.com"
            || host.hasSuffix(".soundcloud.com")

        // Проверяем, что после домена есть конкретный путь (а не просто главная страница)
        let hasPath = parsed.path.count > 1 || (parsed.query?.isEmpty == false)
        return (isYoutube || isSoundCloud) && hasPath
    }

    private var showInvalidUrlError: Bool {
        !trimmedUrl.isEmpty && !isValidSupportedUrl
    }

    private var isPlaylistContext: Bool {
        if resolvedPlaylistTitle != nil { return true }
        guard isValidSupportedUrl, let parsed = URL(string: trimmedUrl) else { return false }
        let pathLower = parsed.path.lowercased()
        let queryLower = (parsed.query ?? "").lowercased()
        return pathLower.contains("/sets/") || queryLower.contains("list=")
    }

    private var isYoutubeJamUrl: Bool {
        guard isValidSupportedUrl, let parsed = URL(string: trimmedUrl) else { return false }
        let queryLower = (parsed.query ?? "").lowercased()
        return queryLower.contains("list=rd")
    }

    private var selectedItems: [YtDlpTrackItem] {
        resolvedItems.filter { $0.isSelected }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupBox {
                VStack(alignment: .leading, spacing: 6) {
                    // Строка 1: Заголовок + поповер с примерами + индикатор ошибки + поле URL + кнопка Найти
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
                                        Text(verbatim: "https://www.youtube.com/watch?v=-xx")
                                        Text(verbatim: "https://www.youtube.com/watch?v=xx&list=yy")
                                        Text(verbatim: "https://www.youtube.com/watch?v=xx&list=RD-yy  (Джем)")
                                    }
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)

                                    Divider()

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("SoundCloud:")
                                            .font(.caption.bold())
                                            .foregroundStyle(.primary)
                                        Text(verbatim: "https://soundcloud.com/author/title")
                                        Text(verbatim: "https://soundcloud.com/author/sets/title")
                                    }
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                                }
                                .padding(12)
                                .frame(width: 430)
                            }

                            Spacer()

                            if showInvalidUrlError {
                                Text("⚠️ Укажите корректную ссылку на YouTube или SoundCloud")
                                    .font(.caption2)
                                    .foregroundColor(.red)
                            }
                        }

                        HStack(spacing: 8) {
                            TextField("https://youtube.com... или https://soundcloud.com...", text: $url)
                                .textFieldStyle(.roundedBorder)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(showInvalidUrlError ? Color.red.opacity(0.8) : Color.clear, lineWidth: 1)
                                )
                                .onSubmit {
                                    if isValidSupportedUrl {
                                        handleFindButtonTap()
                                    }
                                }

                            Button(action: handleFindButtonTap) {
                                Label("Найти", systemImage: "magnifyingglass")
                            }
                            .buttonStyle(.bordered)
                            .disabled(runner.isRunning || !isValidSupportedUrl)
                        }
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
                        isSubfolderControlsDisabled: !isPlaylistContext,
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
                        createSubfolder: createSubfolder && isPlaylistContext, // в YtDlpSearchBatchView просто: createSubfolder
                        subfolderName: subfolderName
                    )
                    downloadTracks(request: request)
                }
            )
        }
        .alert("Обнаружен YouTube Джем (Mix)", isPresented: $showJamLimitAlert) {
            Button("Загрузить 50 треков") {
                resolveUrl(targetUrl: trimmedUrl, limit: 50)
            }
            Button("Загрузить весь джем") {
                resolveUrl(targetUrl: trimmedUrl, limit: nil)
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Динамический плейлист может содержать более 1000 треков, и его полный разбор займёт 15–30 секунд.")
        }
    }

    private func handleFindButtonTap() {
        if isYoutubeJamUrl {
            showJamLimitAlert = true
        } else {
            resolveUrl(targetUrl: trimmedUrl, limit: nil)
        }
    }

    private func resolveUrl(targetUrl: String, limit: Int?) {
        resolvedItems = []
        resolvedPlaylistTitle = nil

        var args = ["ytdlp-resolve", "--url", targetUrl]
        if let limit {
            args.append(contentsOf: ["--limit", String(limit)])
        }

        runner.fetchJson(
            args: args,
            statusMessage: "⏳ Получение информации по ссылке...",
            as: YtDlpResolveResponse.self
        ) { response in
            resolvedPlaylistTitle = response.playlistTitle
            resolvedItems = response.items

            let skippedNote = response.skippedCount > 0
                ? " (⚠️ пропущено недоступных: \(response.skippedCount))"
                : ""

            if let title = response.playlistTitle, !title.isEmpty {
                subfolderName = title
                runner.logs += "✅ Плейлист «\(title)»: найдено треков — \(response.items.count)\(skippedNote)\n"
            } else {
                subfolderName = ""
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
