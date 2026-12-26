import SwiftUI

struct YtDlpSearchResultItem: Identifiable {
    let id = UUID()
    let source: String // "YT" или "SC"
    let title: String
    let channel: String
    let duration: String
    let url: String
}

/// --- РЕЖИМ 2: ПОИСК И ПАКЕТНЫЕ СПИСКИ YT-DLP ---
struct YtDlpSearchBatchView: View {
    @ObservedObject var runner: BridgeRunner
    @Binding var saveDir: String
    let onSelectUrl: (String) -> Void

    @State private var searchQuery: String = ""
    @State private var searchSource: AppConfig.YtDlpSearchSource = .youtube
    @State private var searchResults: [YtDlpSearchResultItem] = []

    // Многострочный ввод списка треков (поповер)
    @State private var showBatchPopover: Bool = false
    @State private var batchText: String = ""
    @State private var batchSubfolderName: String = "Custom Mix"

    private var isTxtFileSelected: Bool {
        let trimmed = searchQuery.trimmingCharacters(in: .whitespaces)
        return trimmed.lowercased().hasSuffix(".txt") && FileManager.default.fileExists(atPath: trimmed)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupBox {
                VStack(alignment: .leading, spacing: 6) {
                    // Строка поиска или выбора .txt файла
                    HStack(spacing: 8) {
                        TextField("Введите название трека или выберите .txt файл со списком...", text: $searchQuery)
                            .textFieldStyle(.roundedBorder)

                        Button("📄 .txt") {
                            runner.pickPath(chooseDirectory: false, initialPath: saveDir) { searchQuery = $0 }
                        }
                        .help("Выбрать текстовый файл со списком названий (по одному на строку)")

                        Button("📝 Список") {
                            showBatchPopover.toggle()
                        }
                        .help("Вставить список названий треков вручную")
                        .popover(isPresented: $showBatchPopover, arrowEdge: .bottom) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Пакетная загрузка по списку названий")
                                    .font(.headline)
                                Text("Вставьте названия треков (по одному на строке). Для каждой строки будет скачан лучший результат из выбранного источника.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)

                                TextEditor(text: $batchText)
                                    .font(.system(.callout, design: .monospaced))
                                    .frame(height: 150)
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.gray.opacity(0.3)))

                                HStack {
                                    Text("Подпапка:")
                                        .font(.caption.bold())
                                    TextField("Название папки...", text: $batchSubfolderName)
                                        .textFieldStyle(.roundedBorder)
                                    Button("Скачать список") {
                                        showBatchPopover = false
                                        // TODO: Вызов CLI для пакетной загрузки текста
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .disabled(batchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                                }
                            }
                            .padding(14)
                            .frame(width: 440)
                        }

                        Picker("", selection: $searchSource) {
                            ForEach(AppConfig.YtDlpSearchSource.allCases) { src in
                                Text(src.label).tag(src)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .frame(width: 190)
                    }

                    // Компактная область результатов поиска
                    if searchResults.isEmpty {
                        HStack {
                            Spacer()
                            Text(isTxtFileSelected
                                ? "Выбран файл списка: \((searchQuery as NSString).lastPathComponent). Нажмите «Скачать треки из .txt файла»."
                                : "Введите запрос и нажмите «Найти (Топ-5)», чтобы проверить наличие аудиодорожки")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.vertical, 34)
                            Spacer()
                        }
                    } else {
                        ScrollView {
                            VStack(spacing: 4) {
                                ForEach(searchResults) { item in
                                    HStack(spacing: 8) {
                                        Text(item.source)
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 2)
                                            .background(item.source == "YT" ? Color.red.opacity(0.2) : Color.orange.opacity(0.2))
                                            .cornerRadius(4)

                                        Text(item.title)
                                            .font(.caption)
                                            .lineLimit(1)

                                        Spacer()

                                        Text(item.channel)
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)

                                        Text(item.duration)
                                            .font(.caption2.monospacedDigit())
                                            .foregroundColor(.secondary)

                                        Button("Взять URL →") {
                                            onSelectUrl(item.url)
                                        }
                                        .buttonStyle(.bordered)
                                        .controlSize(.mini)
                                    }
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(Color(NSColor.controlBackgroundColor))
                                    .cornerRadius(5)
                                }
                            }
                        }
                        .frame(height: 88)
                    }
                }
                .padding(4)
            }

            Spacer(minLength: 0)

            // Нижняя панель кнопок для режима поиска / пакета
            HStack(spacing: 12) {
                Button(action: {
                    // TODO: Подключим реальный вызов Python поиска или пакетного скачивания
                }) {
                    Text(isTxtFileSelected ? "Скачать треки из .txt файла" : "Найти (Топ-5)")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(StyleConfig.BrandProminentButtonStyle())
                .disabled(runner.isRunning || searchQuery.trimmingCharacters(in: .whitespaces).isEmpty)

                Button(action: {
                    runner.stop()
                }) {
                    Text("⏹ Остановить")
                        .frame(width: 130)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(!runner.isRunning)
            }
        }
    }
}
