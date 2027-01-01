import SwiftUI
import UniformTypeIdentifiers

/// --- РЕЖИМ 3: ПАКЕТНЫЙ ПОДБОР ПО ТРЕКЛИСТУ ИЛИ .TXT ФАЙЛУ ---
struct OpenMediaDownloadByTitleBatchView: View {
    @ObservedObject var viewModel: OpenMediaDownloadByTitleBatchViewModel
    @Binding var saveDir: String

    @State private var showEditorSheet: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupBox {
                VStack(alignment: .leading, spacing: 6) {
                    // Строка 1: Список треков + Из файла -> Источник (дропдаун 130pt) -> Приоритет аудио -> Найти
                    HStack(alignment: .bottom, spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text("Список названий треков (по одному на строке)")
                                    .font(.caption.bold())
                                    .foregroundColor(.secondary)

                                if let fileName = viewModel.loadedFileName {
                                    Text("• файл: \(fileName)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                            }

                            HStack(spacing: 6) {
                                Button {
                                    showEditorSheet = true
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "square.and.pencil")
                                        Text(viewModel.parsedQueries.isEmpty
                                            ? "Ввести или отредактировать список..."
                                            : "Список треков: \(viewModel.parsedQueries.count) строк (изменить...)")
                                            .lineLimit(1)
                                        Spacer()
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                .nativeButtonHover()
                                .sheet(isPresented: $showEditorSheet) {
                                    OpenMediaBatchEditorSheet(initialText: viewModel.batchText) { updatedText in
                                        viewModel.batchText = updatedText
                                        viewModel.loadedFileName = nil
                                    }
                                }
                                Button(action: importFromTxtFile) {
                                    Label("Из файла", systemImage: "doc.text")
                                }
                                .nativeButtonHover()
                                .fixedSize()
                                .help("Загрузить список треков из текстового файла (.txt)")
                            }
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Источник")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $viewModel.searchSource) {
                                ForEach(AppConfig.OpenMediaByTitleBatchSource.allCases) { src in
                                    Text(src.label).tag(src)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 130)
                        }

                        OpenMediaPreferAudioToggleView(isOn: $viewModel.preferCleanAudio)

                        SearchActionButton(
                            isDisabled: viewModel.runner.isRunning || viewModel.parsedQueries.isEmpty,
                            action: viewModel.searchBatch
                        )
                    }
                    Divider()
                    // Строка 2 и 3: Общая таблица треков и настройки скачивания
                    OpenMediaTrackSelectionSectionView(
                        viewModel: viewModel,
                        emptyPlaceholderText: "Введите список треков вручную или загрузите .txt файл, затем нажмите «Найти»"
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

    private func importFromTxtFile() {
        SystemFilePicker.pick(
            mode: .file,
            initialPath: saveDir,
            allowedTypes: [.plainText]
        ) { filePath in
            viewModel.importFromFile(path: filePath)
        }
    }
}
