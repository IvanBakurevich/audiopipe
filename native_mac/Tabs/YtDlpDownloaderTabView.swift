import SwiftUI

/// --- ВКЛАДКА 1: КОНТЕЙНЕР ЗАГРУЗКИ YT-DLP (YOUTUBE / SOUNDCLOUD) ---
struct YtDlpDownloaderTabView: View {
    @ObservedObject var runner: BridgeRunner

    @State private var tabMode: AppConfig.YtDlpTabMode = .byUrl
    @State private var url: String = ""
    @State private var saveDir: String = AppConfig.defaultContentDir

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Общая верхняя панель: переключатель режимов + директория сохранения на всю ширину
            HStack(spacing: 12) {
                Picker("", selection: $tabMode) {
                    ForEach(AppConfig.YtDlpTabMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 250)

                HStack(spacing: 6) {
                    Text("Директория сохранения:")
                        .font(.caption.bold())
                        .foregroundColor(.secondary)
                        .fixedSize()
                    TextField("Путь сохранения...", text: $saveDir)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: .infinity)
                    Button("📁 Выбрать") {
                        runner.pickPath(chooseDirectory: true, initialPath: saveDir) { saveDir = $0 }
                    }
                    .fixedSize()
                }
            }

            if tabMode == .byUrl {
                YtDlpUrlDownloadView(
                    runner: runner,
                    url: $url,
                    saveDir: $saveDir
                )
            } else {
                YtDlpSearchBatchView(
                    runner: runner,
                    saveDir: $saveDir,
                    onSelectUrl: { selectedUrl in
                        url = selectedUrl
                        tabMode = .byUrl
                    }
                )
            }
        }
        .padding(.top, 4)
    }
}
