import SwiftUI

/// --- КОМПОНЕНТ: ПАНЕЛЬ НАСТРОЕК СОХРАНЕНИЯ (ФОРМАТ, ИМЯ, ПОДПАПКА) ---
struct OpenMediaDownloadOptionsBarView: View {
    @ObservedObject var viewModel: BaseOpenMediaDownloadViewModel

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Text("Формат:")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                    .fixedSize()
                Picker("", selection: $viewModel.downloadFormat) {
                    ForEach(AppConfig.OpenMediaDownloadFormat.allCases) { format in
                        Text(format.label).tag(format)
                    }
                }
                .labelsHidden()
                .frame(width: 225)
            }

            HStack(spacing: 6) {
                Text("Имя:")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                    .fixedSize()
                Picker("", selection: $viewModel.trackNamingPattern) {
                    ForEach(AppConfig.OpenMediaTrackNamingPattern.allCases) { pattern in
                        Text(pattern.label).tag(pattern)
                    }
                }
                .labelsHidden()
                .frame(width: 145)
            }

            Spacer()

            HStack(spacing: 6) {
                Toggle("Подпапка:", isOn: $viewModel.createSubfolder)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.caption.bold())
                    .fixedSize()

                TextField("Имя папки...", text: $viewModel.subfolderName)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 155)
                    .disabled(!viewModel.createSubfolder)
                    .opacity(viewModel.createSubfolder ? 1.0 : 0.55)
            }
        }
    }
}
