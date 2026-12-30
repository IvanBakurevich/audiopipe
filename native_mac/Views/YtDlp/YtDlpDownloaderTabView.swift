import SwiftUI

/// --- ВКЛАДКА 1: КОНТЕЙНЕР ЗАГРУЗКИ YT-DLP (YOUTUBE / SOUNDCLOUD) ---
struct YtDlpDownloaderTabView: View {
    @ObservedObject var urlViewModel: YtDlpUrlViewModel
    @ObservedObject var titleViewModel: YtDlpTitleSearchViewModel
    @ObservedObject var batchViewModel: YtDlpBatchListViewModel
    @Binding var tabMode: AppConfig.YtDlpTabMode
    @Binding var saveDir: String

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
                    viewModel: urlViewModel,
                    saveDir: $saveDir
                )
            case .byTitle:
                YtDlpTitleSearchView(
                    viewModel: titleViewModel,
                    saveDir: $saveDir
                )
            case .byBatch:
                YtDlpBatchListView(
                    viewModel: batchViewModel,
                    saveDir: $saveDir
                )
            }
        }
        .padding(.top, 4)
    }
}
