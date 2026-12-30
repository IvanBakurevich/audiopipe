import SwiftUI

/// --- РЕЖИМ 1: ЗАГРУЗКА YT-DLP ПО ССЫЛКЕ (URL) ---
struct YtDlpUrlDownloadView: View {
    @ObservedObject var runner: BridgeRunner
    @ObservedObject var viewModel: YtDlpUrlViewModel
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
                                            Text("YouTube:")
                                                .font(.caption.bold())
                                                .foregroundStyle(.primary)
                                            Text(verbatim: "https://youtube.com")
                                            Text(verbatim: "https://youtube.com")
                                            Text(verbatim: "https://youtube.com  (Джем)")
                                        }
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.secondary)

                                        Divider()

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("SoundCloud:")
                                                .font(.caption.bold())
                                                .foregroundStyle(.primary)
                                            Text(verbatim: "https://soundcloud.com")
                                            Text(verbatim: "https://soundcloud.com")
                                        }
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.secondary)
                                    }
                                    .padding(12)
                                    .frame(width: 430)
                                }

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
                                    viewModel.resolveUrl(runner: runner)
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

                        Button(action: {
                            viewModel.resolveUrl(runner: runner)
                        }) {
                            Label("Найти", systemImage: "magnifyingglass")
                        }
                        .buttonStyle(.bordered)
                        .disabled(runner.isRunning || !viewModel.urlAnalysis.isValid)
                    }

                    // Строка 2 и 3: Общая таблица треков и настройки скачивания
                    YtDlpTrackSelectionSection(
                        runner: runner,
                        items: $viewModel.resolvedItems,
                        saveDir: $saveDir,
                        downloadFormat: $viewModel.downloadFormat,
                        trackNamingPattern: $viewModel.trackNamingPattern,
                        createSubfolder: $viewModel.createSubfolder,
                        subfolderName: $viewModel.subfolderName,
                        emptyPlaceholderText: "Вставьте ссылку на трек или плейлист и нажмите «Найти», чтобы загрузить список дорожек",
                        isSubfolderControlsDisabled: false,
                        onDownload: { request in
                            viewModel.downloadTracks(request: request, runner: runner)
                        }
                    )
                }
                .padding(4)
            }
            .frame(maxHeight: .infinity)

            // Нижняя панель кнопок
            YtDlpBottomActionBar(
                runner: runner,
                selectedItems: viewModel.selectedItems,
                downloadFormat: viewModel.downloadFormat,
                onStartDownload: {
                    viewModel.downloadSelected(runner: runner, saveDir: saveDir)
                }
            )
        }
    }
}
