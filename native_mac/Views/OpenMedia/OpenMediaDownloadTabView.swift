import SwiftUI

/// --- ВКЛАДКА 1: КОНТЕЙНЕР ЗАГРУЗКИ OPENMEDIA (YOUTUBE / SOUNDCLOUD) ---
struct OpenMediaDownloadTabView: View {
    @ObservedObject var urlViewModel: OpenMediaDownloadByUrlViewModel
    @ObservedObject var titleViewModel: OpenMediaDownloadByTitleViewModel
    @ObservedObject var batchViewModel: OpenMediaDownloadByTitleBatchViewModel
    @Binding var tabMode: AppConfig.OpenMediaTabMode
    @Binding var saveDir: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Общая верхняя панель: переключатель режимов + директория сохранения на всю ширину
            HStack(spacing: 12) {
                Picker("", selection: $tabMode) {
                    ForEach(AppConfig.OpenMediaTabMode.allCases) { mode in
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
                OpenMediaDownloadByUrlView(
                    viewModel: urlViewModel,
                    saveDir: $saveDir
                )
            case .byTitle:
                OpenMediaDownloadByTitleView(
                    viewModel: titleViewModel,
                    saveDir: $saveDir
                )
            case .byTitleBatch:
                OpenMediaDownloadByTitleBatchView(
                    viewModel: batchViewModel,
                    saveDir: $saveDir
                )
            }
        }
        .padding(.top, 4)
    }
}
