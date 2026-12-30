import SwiftUI

/// --- ВКЛАДКА 2: YELLOWWAVE ---
struct YellowWaveDownloaderTabView: View {
    @ObservedObject var runner: BridgeRunner

    @State private var url: String = ""
    @State private var saveDir: String = AppConfig.defaultContentDir
    @State private var trackNamingPattern: AppConfig.TrackNamingPattern = .indexArtistTitle
    @State private var createPlaylistSubfolder: Bool = true
    @State private var playlistFolderPattern: AppConfig.PlaylistFolderPattern = .datetimeTitle
    @State private var audioFormat: AppConfig.YellowWaveAudioFormat = .mp3

    @State private var showSecrets: Bool = false
    @State private var showClientPopover: Bool = false
    @State private var showUrlExamplesPopover: Bool = false

    @AppStorage("yw_oauth_token") private var token: String = ""
    @AppStorage("yw_api_base_url") private var apiBaseUrl: String = ""
    @AppStorage("yw_web_base_url") private var webBaseUrl: String = ""
    @AppStorage("yw_client_header_name") private var clientHeaderName: String = ""
    @AppStorage("yw_client_header_value") private var clientHeaderValue: String = ""
    @AppStorage("yw_sign_key") private var signKey: String = ""

    private var trimmedUrl: String {
        url.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var normalizedWebBaseUrl: String {
        var base = webBaseUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        while base.hasSuffix("/") {
            base.removeLast()
        }
        return base
    }

    private var isValidSupportedUrl: Bool {
        guard !trimmedUrl.isEmpty,
              let parsed = URL(string: trimmedUrl),
              let scheme = parsed.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              parsed.host != nil
        else {
            return false
        }

        let base = normalizedWebBaseUrl
        guard !base.isEmpty else {
            return parsed.path.count > 1
        }

        let requiredPrefix = base + "/"
        guard trimmedUrl.lowercased().hasPrefix(requiredPrefix.lowercased()) else {
            return false
        }

        let suffix = String(trimmedUrl.dropFirst(requiredPrefix.count))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return !suffix.isEmpty
    }

    private var showInvalidUrlError: Bool {
        !trimmedUrl.isEmpty && !isValidSupportedUrl
    }

    private var isSingleTrackUrl: Bool {
        trimmedUrl.range(of: #"/track/\d+"#, options: .regularExpression) != nil
    }

    private var areClientSettingsComplete: Bool {
        !token.trimmingCharacters(in: .whitespaces).isEmpty
            && !apiBaseUrl.trimmingCharacters(in: .whitespaces).isEmpty
            && !webBaseUrl.trimmingCharacters(in: .whitespaces).isEmpty
            && !clientHeaderName.trimmingCharacters(in: .whitespaces).isEmpty
            && !clientHeaderValue.trimmingCharacters(in: .whitespaces).isEmpty
            && !signKey.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var isFormInvalid: Bool {
        !isValidSupportedUrl || !areClientSettingsComplete
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // 1. Рабочая зона (4 сбалансированные строки)
            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    // Строка 1: Заголовок + поповер с примерами + индикатор ошибки + поле URL
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("Ссылка на плейлист или трек")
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
                                        Text("Отдельный трек:")
                                            .font(.caption.bold())
                                            .foregroundStyle(.primary)
                                        Text(verbatim: "{web-base-url}/album/111/track/111")
                                        Text(verbatim: "{web-base-url}/playlists/123e4567-e89b-42d3-a456-426614174000")
                                        Text(verbatim: "{web-base-url}/playlists/lk.123e4567-e89b-42d3-a456-426614174000")
                                    }
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                                }
                            }

                            Spacer()

                            if showInvalidUrlError {
                                Text("⚠️ Укажите корректную ссылку (должна начинаться с Web Base URL)")
                                    .font(.caption2)
                                    .foregroundColor(.red)
                            }
                        }

                        TextField(
                            normalizedWebBaseUrl.isEmpty ? "Вставьте URL плейлиста или трека..." : "\(normalizedWebBaseUrl)/...",
                            text: $url
                        )
                        .textFieldStyle(.roundedBorder)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(showInvalidUrlError ? Color.red.opacity(0.8) : Color.clear, lineWidth: 1)
                        )
                    }

                    // Строка 2: Директория сохранения + кнопка выбора папки
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Директория сохранения")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                        HStack(spacing: 8) {
                            TextField("Путь сохранения...", text: $saveDir)
                                .textFieldStyle(.roundedBorder)
                            Button("📁 Выбрать папку") {
                                SystemFilePicker.pick(chooseDirectory: true, initialPath: saveDir) { saveDir = $0 }
                            }
                        }
                    }

                    // Строка 3: Шаблон имени файла + Формат аудио (50/50)
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Шаблон имени файла")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $trackNamingPattern) {
                                ForEach(AppConfig.TrackNamingPattern.allCases) { pattern in
                                    Text(pattern.label).tag(pattern)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: .infinity)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Формат аудио")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $audioFormat) {
                                ForEach(AppConfig.YellowWaveAudioFormat.allCases) { format in
                                    Text(format.label).tag(format)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: .infinity)
                        }
                    }

                    Divider()

                    // Строка 4: Настройки плейлиста
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Text("Настройки плейлиста")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)

                            if isSingleTrackUrl {
                                Text("(недоступно для ссылки на одиночный трек)")
                                    .font(.caption2)
                                    .foregroundColor(.secondary.opacity(0.8))
                            }
                        }

                        HStack(spacing: 14) {
                            Toggle("Создать подпапку", isOn: $createPlaylistSubfolder)
                                .toggleStyle(.checkbox)
                                .font(.caption.bold())
                                .fixedSize()
                                .disabled(isSingleTrackUrl)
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
                            .disabled(isSingleTrackUrl || !createPlaylistSubfolder)
                        }
                    }
                    .opacity(isSingleTrackUrl ? 0.55 : 1.0)
                }
                .padding(6)
            }
            // 2. Компактная панель настроек клиента со всплывающим окном (.popover)
            GroupBox {
                HStack {
                    HStack(spacing: 6) {
                        Text("Авторизация и настройки клиента (автосохранение)")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                        if areClientSettingsComplete {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.caption)
                        } else {
                            Text("• требуется заполнение")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        }
                    }
                    Spacer()
                    Button(action: {
                        showClientPopover.toggle()
                    }) {
                        Label("Настроить параметры", systemImage: "slider.horizontal.3")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .popover(isPresented: $showClientPopover, arrowEdge: .top) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Авторизация и настройки клиента")
                                    .font(.headline)
                                Spacer()
                                Button(action: {
                                    showSecrets.toggle()
                                }) {
                                    Label(
                                        showSecrets ? "Скрыть данные" : "Показать данные",
                                        systemImage: showSecrets ? "eye.slash" : "eye"
                                    )
                                    .font(.caption)
                                }
                                .buttonStyle(.borderless)
                                .foregroundColor(.accentColor)
                            }
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("OAuth-токен")
                                        .font(.caption2.bold())
                                        .foregroundColor(.secondary)
                                    SecretOrPlainField(
                                        placeholder: "Токен аккаунта...",
                                        text: $token,
                                        isRevealed: showSecrets
                                    )
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("API Base URL")
                                        .font(.caption2.bold())
                                        .foregroundColor(.secondary)
                                    SecretOrPlainField(
                                        placeholder: "https://example.com",
                                        text: $apiBaseUrl,
                                        isRevealed: showSecrets
                                    )
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Web Base URL")
                                        .font(.caption2.bold())
                                        .foregroundColor(.secondary)
                                    SecretOrPlainField(
                                        placeholder: "https://example.com",
                                        text: $webBaseUrl,
                                        isRevealed: showSecrets
                                    )
                                }
                            }
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Client Header Name")
                                        .font(.caption2.bold())
                                        .foregroundColor(.secondary)
                                    SecretOrPlainField(
                                        placeholder: "X-Client-Header",
                                        text: $clientHeaderName,
                                        isRevealed: showSecrets
                                    )
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Client Header Value")
                                        .font(.caption2.bold())
                                        .foregroundColor(.secondary)
                                    SecretOrPlainField(
                                        placeholder: "App/1.0",
                                        text: $clientHeaderValue,
                                        isRevealed: showSecrets
                                    )
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Sign Key")
                                        .font(.caption2.bold())
                                        .foregroundColor(.secondary)
                                    SecretOrPlainField(
                                        placeholder: "Секретный ключ...",
                                        text: $signKey,
                                        isRevealed: showSecrets
                                    )
                                }
                            }
                        }
                        .padding(14)
                        .frame(width: 680)
                    }
                }
                .padding(4)
            }
            Spacer(minLength: 0)
            HStack(spacing: 12) {
                Button(action: {
                    let effectiveCreateSubfolder = createPlaylistSubfolder && !isSingleTrackUrl
                    var args = [
                        "yellow-wave",
                        "--url", trimmedUrl,
                        "--token", token,
                        "--out", saveDir,
                        "--api-url", apiBaseUrl,
                        "--web-url", webBaseUrl,
                        "--header-name", clientHeaderName,
                        "--header-val", clientHeaderValue,
                        "--sign-key", signKey,
                        "--pattern", trackNamingPattern.rawValue,
                        "--format", audioFormat.rawValue,
                    ]
                    if effectiveCreateSubfolder {
                        args.append("--create-playlist-folder")
                        args.append(contentsOf: ["--playlist-folder-pattern", playlistFolderPattern.rawValue])
                    }
                    runner.execute(args: args)
                }) {
                    Text(runner.isRunning ? "Выполняется..." : "Начать загрузку")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(StyleConfig.BrandProminentButtonStyle())
                .controlSize(.large)
                .disabled(runner.isRunning || isFormInvalid)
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
        .padding(.top, 6)
    }
}

/// --- ВСПОМОГАТЕЛЬНЫЙ КОМПОНЕНТ СКРЫТИЯ ЧУВСТВИТЕЛЬНЫХ ПОЛЕЙ ---
private struct SecretOrPlainField: View {
    let placeholder: String
    @Binding var text: String
    let isRevealed: Bool
    var body: some View {
        Group {
            if isRevealed {
                TextField(placeholder, text: $text)
            } else {
                SecureField(placeholder, text: $text)
            }
        }
        .textFieldStyle(.roundedBorder)
    }
}
