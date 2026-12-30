import SwiftUI

/// --- КОМПОНЕНТ: НИЖНЯЯ ПАНЕЛЬ КНОПОК ЗАГРУЗКИ И ОСТАНОВКИ ---
struct OpenMediaBottomActionBarView: View {
    @ObservedObject var viewModel: BaseOpenMediaDownloadViewModel
    @Binding var saveDir: String

    @State private var showFormatFallbackAlert: Bool = false

    private var hasAudioOnlySources: Bool {
        viewModel.selectedItems.contains { $0.source == "SC" }
    }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: {
                if viewModel.downloadFormat.isVideoFormat, hasAudioOnlySources {
                    showFormatFallbackAlert = true
                } else {
                    viewModel.downloadSelected(saveDir: saveDir)
                }
            }) {
                Text(viewModel.runner.isRunning
                    ? "Выполняется..."
                    : (viewModel.selectedItems.isEmpty ? "Скачать выбранные" : "Скачать выбранные (\(viewModel.selectedItems.count))"))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(StyleConfig.BrandProminentButtonStyle())
            .disabled(viewModel.runner.isRunning || viewModel.selectedItems.isEmpty)

            Button(action: {
                viewModel.runner.stop()
            }) {
                Text("⏹ Остановить")
                    .frame(width: 130)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(!viewModel.runner.isRunning)
        }
        .alert("Часть треков не содержит видео", isPresented: $showFormatFallbackAlert) {
            Button("Продолжить") {
                viewModel.downloadSelected(saveDir: saveDir)
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Выбран видеоформат (MP4), но в списке есть треки из SoundCloud, доступные только в виде аудио (M4A). Они будут сохранены как аудиофайлы. Продолжить?")
        }
    }
}
