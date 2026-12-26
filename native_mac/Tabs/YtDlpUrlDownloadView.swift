import SwiftUI

/// --- РЕЖИМ 1: ЗАГРУЗКА YT-DLP ПО ССЫЛКЕ (URL) ---
struct YtDlpUrlDownloadView: View {
    @ObservedObject var runner: BridgeRunner
    @Binding var url: String
    @Binding var saveDir: String

    @State private var downloadFormat: AppConfig.YtDlpDownloadFormat = .mp3Best
    @State private var trackNamingPattern: AppConfig.YtDlpTrackNamingPattern = .title
    @State private var createPlaylistSubfolder: Bool = true
    @State private var playlistFolderPattern: AppConfig.PlaylistFolderPattern = .title
    @State private var reversePlaylist: Bool = false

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

    private var isPlaylistUrl: Bool {
        guard isValidSupportedUrl else { return false }
        let lower = trimmedUrl.lowercased()
        return lower.contains("list=") || lower.contains("/sets/")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    // Строка 1: Заголовок + поповер с примерами + индикатор ошибки + поле URL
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

                        TextField("https://youtube.com... или https://soundcloud.com...", text: $url)
                            .textFieldStyle(.roundedBorder)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(showInvalidUrlError ? Color.red.opacity(0.8) : Color.clear, lineWidth: 1)
                            )
                    }

                    // Строка 2: Шаблон имени файла + Формат скачивания
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Шаблон имени файла")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $trackNamingPattern) {
                                ForEach(AppConfig.YtDlpTrackNamingPattern.allCases) { pattern in
                                    Text(pattern.label).tag(pattern)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: .infinity)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Формат скачивания")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $downloadFormat) {
                                ForEach(AppConfig.YtDlpDownloadFormat.allCases) { format in
                                    Text(format.label).tag(format)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: .infinity)
                        }
                    }

                    Divider()

                    // Строка 3: Настройки плейлиста (активны только для плейлистов)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Text("Настройки плейлиста")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)

                            if !isPlaylistUrl {
                                Text("(доступно при вставке ссылки на плейлист или альбом)")
                                    .font(.caption2)
                                    .foregroundColor(.secondary.opacity(0.8))
                            }
                        }

                        HStack(spacing: 14) {
                            Toggle("Создать подпапку", isOn: $createPlaylistSubfolder)
                                .toggleStyle(.checkbox)
                                .font(.caption.bold())
                                .fixedSize()
                                .disabled(!isPlaylistUrl)

                            Toggle("Реверсивный порядок", isOn: $reversePlaylist)
                                .toggleStyle(.checkbox)
                                .font(.caption.bold())
                                .fixedSize()
                                .disabled(!isPlaylistUrl)

                            Spacer()

                            HStack(spacing: 6) {
                                Text("Шаблон имени подпапки:")
                                    .font(.caption.bold())
                                    .foregroundColor(.secondary)
                                    .fixedSize()
                                Picker("", selection: $playlistFolderPattern) {
                                    ForEach(AppConfig.PlaylistFolderPattern.allCases) { pattern in
                                        Text(pattern.label).tag(pattern)
                                    }
                                }
                                .labelsHidden()
                                .frame(width: 220)
                            }
                            .disabled(!isPlaylistUrl || !createPlaylistSubfolder)
                        }
                    }
                    .opacity(isPlaylistUrl ? 1.0 : 0.55)
                }
                .padding(4)
            }

            Spacer(minLength: 0)

            // Кнопки управления
            HStack(spacing: 12) {
                Button(action: {
                    let effectiveSubfolder = createPlaylistSubfolder && isPlaylistUrl
                    let effectiveReverse = reversePlaylist && isPlaylistUrl
                    var args = [
                        "download",
                        "--query", trimmedUrl,
                        "--format", downloadFormat.rawValue,
                        "--pattern", trackNamingPattern.rawValue,
                        "--out", saveDir,
                    ]
                    if effectiveSubfolder {
                        args.append("--create-playlist-folder")
                        args.append(contentsOf: ["--playlist-folder-pattern", playlistFolderPattern.rawValue])
                    }
                    if effectiveReverse {
                        args.append("--reverse")
                    }
                    runner.execute(args: args)
                }) {
                    Text(runner.isRunning ? "Выполняется..." : "Начать загрузку")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(StyleConfig.BrandProminentButtonStyle())
                .disabled(runner.isRunning || !isValidSupportedUrl)
                Button(action: {
                    runner.stop()
                }) {
                    Text("⏹ Остановить")
                        .frame(width: 130)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(!runner.isRunning)
            }
        }
    }
}
