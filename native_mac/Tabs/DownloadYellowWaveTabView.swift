import SwiftUI

// --- ВКЛАДКА 2: YELLOWWAVE ---
struct DownloadYellowWaveTabView: View {
    @ObservedObject var runner: BridgeRunner

    @State private var url: String = ""
    @State private var saveDir: String = AppConfig.defaultContentDir
    @State private var trackNamingPattern: AppConfig.TrackNamingPattern = .indexArtistTitle
    @State private var createPlaylistSubfolder: Bool = true
    @State private var playlistFolderPattern: AppConfig.PlaylistFolderPattern = .datetimeTitle
    @State private var audioFormat: AppConfig.YellowWaveAudioFormat = .mp3
    @State private var showSecrets: Bool = false

    @AppStorage("yw_oauth_token") private var token: String = ""
    @AppStorage("yw_api_base_url") private var apiBaseUrl: String = ""
    @AppStorage("yw_web_base_url") private var webBaseUrl: String = ""
    @AppStorage("yw_client_header_name") private var clientHeaderName: String = ""
    @AppStorage("yw_client_header_value") private var clientHeaderValue: String = ""
    @AppStorage("yw_sign_key") private var signKey: String = ""

    private var isSingleTrackUrl: Bool {
        url.range(of: #"/track/\d+"#, options: .regularExpression) != nil
    }

    private var isFormInvalid: Bool {
        url.trimmingCharacters(in: .whitespaces).isEmpty
        || token.trimmingCharacters(in: .whitespaces).isEmpty
        || apiBaseUrl.trimmingCharacters(in: .whitespaces).isEmpty
        || webBaseUrl.trimmingCharacters(in: .whitespaces).isEmpty
        || clientHeaderName.trimmingCharacters(in: .whitespaces).isEmpty
        || clientHeaderValue.trimmingCharacters(in: .whitespaces).isEmpty
        || signKey.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // 1. Рабочая зона (меняется при каждом скачивании)
            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Ссылка на плейлист или трек")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                        TextField("Вставьте URL плейлиста или трека...", text: $url)
                            .textFieldStyle(.roundedBorder)
                    }

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Директория сохранения")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            HStack {
                                TextField("Путь сохранения...", text: $saveDir)
                                    .textFieldStyle(.roundedBorder)
                                Button("📁 Папка") {
                                    runner.pickPath(chooseDirectory: true, initialPath: saveDir) { saveDir = $0 }
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Шаблон имени файла")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $trackNamingPattern) {
                                    ForEach(AppConfig.TrackNamingPattern.allCases) { pattern in
                                    Text(pattern.label).tag(pattern)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 210)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Формат аудио")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $audioFormat) {
                                    ForEach(AppConfig.YellowWaveAudioFormat.allCases) { pattern in
                                    Text(pattern.label).tag(pattern)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 175)
                        }
                    }
                    HStack(spacing: 12) {
                        Toggle("Создавать подпапку для плейлиста", isOn: $createPlaylistSubfolder)
                            .toggleStyle(.checkbox)
                            .disabled(isSingleTrackUrl)

                        Spacer()

                        HStack(spacing: 6) {
                            Text("Имя подпапки:")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $playlistFolderPattern) {
                                    ForEach(AppConfig.PlaylistFolderPattern.allCases) { pattern in
                                    Text(pattern.label).tag(pattern)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 280)
                        }
                        .disabled(isSingleTrackUrl || !createPlaylistSubfolder)
                    }

                }
                .padding(4)
            }

            // 2. Единовременные настройки (сетка 3x2 с автосохранением и маскировкой)
            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Авторизация и настройки клиента (автосохранение)")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)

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
                .padding(4)
            }

            Spacer()

            HStack(spacing: 12) {
                Button(action: {
                    var args = [
                        "yellow-wave",
                        "--url", url,
                        "--token", token,
                        "--out", saveDir,
                        "--api-url", apiBaseUrl,
                        "--web-url", webBaseUrl,
                        "--header-name", clientHeaderName,
                        "--header-val", clientHeaderValue,
                        "--sign-key", signKey,
                        "--pattern", trackNamingPattern.rawValue,
                        "--format", audioFormat.rawValue,
                        "--playlist-folder-pattern", playlistFolderPattern.rawValue
                    ]
                    if createPlaylistSubfolder { args.append("--create-playlist-folder") }
                    
                    runner.execute(args: args)
                }) {
                    Text(runner.isRunning ? "Выполняется..." : "Начать загрузку")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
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

// --- ВСПОМОГАТЕЛЬНЫЙ КОМПОНЕНТ СКРЫТИЯ ЧУВСТВИТЕЛЬНЫХ ПОЛЕЙ ---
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
