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
        guard isValidSupportedUrl else { return false }
        let lower = trimmedUrl.lowercased()
        return lower.contains("list=") || lower.contains("/sets/")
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
                                        Text(verbatim: "https://www.youtube.com/watch?v=-XXXX")
                                        Text(verbatim: "https://www.youtube.com/watch?v=XXXX&list=YYYY")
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
                                .frame(width: 390)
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
                                        resolveUrl(targetUrl: trimmedUrl)
                                    }
                                }

                            Button(action: {
                                resolveUrl(targetUrl: trimmedUrl)
                            }) {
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
                selectedCount: selectedItems.count,
                onStartDownload: {
                    let request = YtDlpDownloadRequest(
                        urls: selectedItems.map(\.url),
                        outputDir: saveDir,
                        format: downloadFormat,
                        namingPattern: trackNamingPattern,
                        createSubfolder: createSubfolder && isPlaylistContext,
                        subfolderName: subfolderName
                    )
                    downloadTracks(request: request)
                }
            )
        }
    }

    private func resolveUrl(targetUrl: String) {
        // TODO: Заменим на реальный вызов CLI разбора ссылки (ytdlp-resolve)
        let isDemoPlaylist = targetUrl.lowercased().contains("list=") || targetUrl.lowercased().contains("/sets/")
        if isDemoPlaylist {
            let demoResponse = YtDlpResolveResponse(
                playlistTitle: "VULTURES 1",
                items: [
                    YtDlpTrackItem(source: "YT", title: "STARS", channel: "¥$ - Topic", duration: "01:55", url: "https://youtube.com", isSelected: true),
                    YtDlpTrackItem(source: "YT", title: "KEYS TO MY LIFE", channel: "¥$ - Topic", duration: "02:54", url: "https://youtube.com", isSelected: true),
                    YtDlpTrackItem(source: "YT", title: "CARNIVAL", channel: "¥$ - Topic", duration: "04:24", url: "https://youtube.com", isSelected: true),
                ]
            )
            resolvedPlaylistTitle = demoResponse.playlistTitle
            resolvedItems = demoResponse.items
            if let title = demoResponse.playlistTitle {
                subfolderName = title
            }
        } else {
            let demoResponse = YtDlpResolveResponse(
                playlistTitle: nil,
                items: [
                    YtDlpTrackItem(source: "YT", title: "CARNIVAL (Official Audio)", channel: "¥$ - Topic", duration: "04:24", url: targetUrl, isSelected: true),
                ]
            )
            resolvedPlaylistTitle = nil
            resolvedItems = demoResponse.items
            subfolderName = ""
        }
    }

    private func downloadTracks(request _: YtDlpDownloadRequest) {
        // TODO: Подключим реальный вызов CLI скачивания выбранных URL (ytdlp-download)
    }
}
