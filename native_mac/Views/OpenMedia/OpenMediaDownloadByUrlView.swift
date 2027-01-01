import SwiftUI

/// --- РЕЖИМ 1: ЗАГРУЗКА YT-DLP ПО ССЫЛКЕ (URL) ---
struct OpenMediaDownloadByUrlView: View {
    @ObservedObject var viewModel: OpenMediaDownloadByUrlViewModel
    @Binding var saveDir: String

    @State private var showUrlExamplesPopover: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupBox {
                VStack(alignment: .leading, spacing: 6) {
                    // Строка 1: Поле URL -> Режим (контекстный дропдаун) -> Кнопка Найти
                    HStack(alignment: .bottom, spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text("Ссылка на видео, трек или плейлист (YouTube / SoundCloud)")
                                    .font(.caption.bold())
                                    .foregroundColor(.secondary)

                                OpenMediaUrlResolveModesHelpPopoverButton()

                                Spacer()

                                if viewModel.urlAnalysis.isInvalidInput {
                                    Text("⚠️ Укажите корректную ссылку на YouTube или SoundCloud")
                                        .font(.caption2)
                                        .foregroundColor(.red)
                                }
                            }

                            TextField("https://youtube.com... или https://soundcloud.com...", text: $viewModel.url)
                                .textFieldStyle(.roundedBorder)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(viewModel.urlAnalysis.isInvalidInput ? Color.red.opacity(0.8) : Color.clear, lineWidth: 1)
                                )
                                .onSubmit {
                                    viewModel.resolveUrl()
                                }
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Режим")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $viewModel.resolveMode) {
                                ForEach(viewModel.urlAnalysis.availableModes) { mode in
                                    Text(mode.label).tag(mode)
                                }
                            }
                            .id(viewModel.urlAnalysis.availableModes.map(\.rawValue).joined())
                            .labelsHidden()
                            .frame(width: 175)
                            .disabled(!viewModel.urlAnalysis.isValid || viewModel.urlAnalysis.availableModes.count <= 1)
                        }
                        SearchActionButton(
                            isDisabled: viewModel.runner.isRunning || !viewModel.urlAnalysis.isValid,
                            action: viewModel.resolveUrl
                        )
                    }
                    Divider()
                    // Строка 2 и 3: Общая таблица треков и настройки скачивания
                    OpenMediaTrackSelectionSectionView(
                        viewModel: viewModel,
                        emptyPlaceholderText: "Вставьте ссылку на трек или плейлист и нажмите «Найти», чтобы загрузить список дорожек"
                    )
                    Divider()
                    OpenMediaDownloadOptionsBarView(
                        viewModel: viewModel
                    )
                }
                .padding(4)
            }
            .frame(maxHeight: .infinity)

            // Нижняя панель кнопок
            OpenMediaBottomActionBarView(
                viewModel: viewModel,
                saveDir: $saveDir
            )
        }
    }
}
