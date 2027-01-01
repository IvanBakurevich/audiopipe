import SwiftUI
import UniformTypeIdentifiers

/// --- РЕЖИМ 3: ПАКЕТНЫЙ ПОДБОР ПО ТРЕКЛИСТУ ИЛИ .TXT ФАЙЛУ ---
struct OpenMediaDownloadByTitleBatchView: View {
    @ObservedObject var viewModel: OpenMediaDownloadByTitleBatchViewModel
    @Binding var saveDir: String

    @State private var draftText: String = ""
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
                                Button(action: {
                                    draftText = viewModel.batchText
                                    showEditorSheet = true
                                }) {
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
                                .buttonStyle(.bordered)
                                .nativeButtonHover()
                                .sheet(isPresented: $showEditorSheet) {
                                    VStack(alignment: .leading, spacing: 10) {
                                        Text("Редактор списка треков")
                                            .font(.headline)
                                        Text("Вставьте или отредактируйте названия треков (по одному на строке). Нажмите «Сохранить», чтобы применить изменения.")
                                            .font(.caption)
                                            .foregroundColor(.secondary)

                                        TextEditor(text: $draftText)
                                            .font(.system(.callout, design: .monospaced))
                                            .frame(height: 220)
                                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.gray.opacity(0.3)))

                                        HStack {
                                            Button("Очистить") {
                                                draftText = ""
                                            }
                                            .buttonStyle(.borderless)
                                            .foregroundColor(.secondary)

                                            Spacer()

                                            Button("Отмена") {
                                                closeEditorAndClearFocus()
                                            }
                                            .buttonStyle(.bordered)
                                            .keyboardShortcut(.cancelAction)

                                            Button("Сохранить") {
                                                viewModel.batchText = draftText
                                                viewModel.loadedFileName = nil
                                                closeEditorAndClearFocus()
                                            }
                                            .buttonStyle(.borderedProminent)
                                            .keyboardShortcut(.return, modifiers: .command)
                                        }
                                    }
                                    .padding(16)
                                    .frame(width: 480)
                                }

                                Button(action: importFromTxtFile) {
                                    Label("Из файла", systemImage: "doc.text")
                                }
                                .buttonStyle(.bordered)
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

                        Button(action: {
                            viewModel.searchBatch()
                        }) {
                            Label("Найти", systemImage: "magnifyingglass")
                        }
                        .buttonStyle(.bordered)
                        .nativeButtonHover()
                        .disabled(viewModel.runner.isRunning || viewModel.parsedQueries.isEmpty)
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

    private func closeEditorAndClearFocus() {
        showEditorSheet = false
        DispatchQueue.main.async {
            NSApp.keyWindow?.makeFirstResponder(nil)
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
