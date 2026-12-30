import SwiftUI

/// --- РЕЖИМ 2: ПОИСК ОДИНОЧНОГО ТРЕКА ПО НАЗВАНИЮ (ТОП-5) ---
struct YtDlpTitleSearchView: View {
    @ObservedObject var viewModel: YtDlpTitleSearchViewModel
    @Binding var saveDir: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupBox {
                VStack(alignment: .leading, spacing: 6) {
                    // Строка 1: Название трека -> Источник (дропдаун) -> Приоритет аудио -> Найти
                    HStack(alignment: .bottom, spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Название трека (Топ-5 результатов)")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            TextField("Например: Kanye West - Carnival...", text: $viewModel.searchQuery)
                                .textFieldStyle(.roundedBorder)
                                .onSubmit {
                                    viewModel.searchSingle()
                                }
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Источник")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $viewModel.searchSource) {
                                ForEach(AppConfig.YtDlpSearchSource.allCases) { src in
                                    Text(src.label).tag(src)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 130)
                        }

                        YtDlpPreferAudioToggle(isOn: $viewModel.preferCleanAudio)

                        Button(action: {
                            viewModel.searchSingle()
                        }) {
                            Label("Найти", systemImage: "magnifyingglass")
                        }
                        .buttonStyle(.bordered)
                        .disabled(viewModel.runner.isRunning || viewModel.searchQuery.trimmingCharacters(in: .whitespaces).isEmpty)
                    }

                    // Строка 2 и 3: Общая таблица треков и настройки скачивания
                    YtDlpTrackSelectionSection(
                        runner: viewModel.runner,
                        items: $viewModel.searchResults,
                        saveDir: $saveDir,
                        downloadFormat: $viewModel.downloadFormat,
                        trackNamingPattern: $viewModel.trackNamingPattern,
                        createSubfolder: $viewModel.createSubfolder,
                        subfolderName: $viewModel.subfolderName,
                        emptyPlaceholderText: "Введите название трека и нажмите «Найти», чтобы сравнить варианты с YouTube и SoundCloud",
                        isSubfolderControlsDisabled: false,
                        onDownload: { request in
                            viewModel.downloadTracks(request: request)
                        }
                    )
                }
                .padding(4)
            }
            .frame(maxHeight: .infinity)

            // Нижняя панель кнопок
            YtDlpBottomActionBar(
                runner: viewModel.runner,
                selectedItems: viewModel.selectedItems,
                downloadFormat: viewModel.downloadFormat,
                onStartDownload: {
                    viewModel.downloadSelected(saveDir: saveDir)
                }
            )
        }
    }
}
