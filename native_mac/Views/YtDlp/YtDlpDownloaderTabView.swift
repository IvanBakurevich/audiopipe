import SwiftUI

struct YtDlpDownloaderTabView: View {
    @ObservedObject var runner: BridgeRunner
    @ObservedObject var urlViewModel: YtDlpUrlViewModel
    @Binding var saveDir: String

    @State private var tabMode: AppConfig.YtDlpTabMode = .byUrl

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
                .frame(width: 355)

                HStack(spacing: 6) {
                    Text("Директория сохранения:")
                        .font(.caption.bold())
                        .foregroundColor(.secondary)
                        .fixedSize()
                    TextField("Путь сохранения...", text: $saveDir)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: .infinity)
                    Button("📁 Выбрать") {
                        SystemFilePicker.pick(chooseDirectory: true, initialPath: saveDir) { saveDir = $0 }
                    }
                    .fixedSize()
                }
            }

            switch tabMode {
            case .byUrl:
                YtDlpUrlDownloadView(
                    runner: runner,
                    viewModel: urlViewModel,
                    saveDir: $saveDir
                )
            case .byTitle:
                YtDlpTitleSearchView(
                    runner: runner,
                    saveDir: $saveDir
                )
            case .byBatch:
                YtDlpBatchListView(
                    runner: runner,
                    saveDir: $saveDir
                )
            }
        }
        .padding(.top, 4)
    }
}
