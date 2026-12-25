import SwiftUI

// --- ВКЛАДКА 1: ЗАГРУЗКА МЕДИА ---
struct DownloadYoutubeTabView: View {
    @ObservedObject var runner: BridgeRunner
    @State private var query: String = ""
    @State private var mode: String = "Только аудио (MP3, макс. качество)"
    @State private var saveDir: String = AppConfig.defaultContentDir

    private let modes = [
        "Только аудио (MP3, макс. качество)",
        "Видео (MP4, макс. качество)",
        "Плейлист целиком в MP3"
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Ссылка или поисковый запрос")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                        TextField("Вставьте URL (YouTube / SoundCloud) или введите название", text: $query)
                            .textFieldStyle(.roundedBorder)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Директория сохранения")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                        HStack {
                            TextField("Путь сохранения...", text: $saveDir)
                                .textFieldStyle(.roundedBorder)
                            Button("📁 Выбрать папку") {
                                runner.pickPath(chooseDirectory: true, initialPath: saveDir) { saveDir = $0 }
                            }
                        }
                    }
                }
                .padding(4)
            }

            GroupBox {
                HStack {
                    Picker("Режим загрузки:", selection: $mode) {
                        ForEach(modes, id: \.self) { Text($0) }
                    }
                    .pickerStyle(.menu)
                }
                .padding(4)
            }

           Spacer(minLength: 0)

            Button(action: {
                runner.execute(args: ["download", "--query", query, "--mode", mode, "--out", saveDir])
            }) {
                Text(runner.isRunning ? "Выполняется..." : "Начать загрузку")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(StyleConfig.BrandProminentButtonStyle())
            .controlSize(.large)
            .disabled(runner.isRunning || query.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.top, 8)
    }
}
