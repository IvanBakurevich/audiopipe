import SwiftUI

struct YtDlpSearchResultItem: Identifiable {
    let id = UUID()
    let source: String // "YT" или "SC"
    let title: String
    let channel: String
    let duration: String
    let url: String
    var isSelected: Bool
}

/// --- РЕЖИМ 2: ПОИСК И МНОГОСТРОЧНЫЕ СПИСКИ YT-DLP ---
struct YtDlpSearchBatchView: View {
    @ObservedObject var runner: BridgeRunner
    @Binding var saveDir: String

    // Поиск и источник
    @State private var searchQuery: String = ""
    @State private var searchSource: AppConfig.YtDlpSearchSource = .youtube
    // @State private var searchResults: [YtDlpSearchResultItem] = []
    @State private var searchResults: [YtDlpSearchResultItem] = [
        YtDlpSearchResultItem(source: "YT", title: "The Weeknd - Blinding Lights (Official Audio)", channel: "The Weeknd", duration: "03:22", url: "https://youtube.com", isSelected: true),
        YtDlpSearchResultItem(source: "SC", title: "Kavinsky - Nightcall", channel: "Kavinsky", duration: "04:19", url: "https://soundcloud.com", isSelected: true),
        YtDlpSearchResultItem(source: "YT", title: "Daft Punk - Instant Crush (feat. Julian Casablancas)", channel: "Daft Punk", duration: "05:37", url: "https://youtube.com", isSelected: true),
        YtDlpSearchResultItem(source: "YT", title: "M83 - Midnight City", channel: "M83", duration: "04:03", url: "https://youtube.com", isSelected: true),
        YtDlpSearchResultItem(source: "SC", title: "Tame Impala - The Less I Know The Better", channel: "Tame Impala", duration: "03:36", url: "https://soundcloud.com", isSelected: true),
        YtDlpSearchResultItem(source: "YT", title: "Arctic Monkeys - Do I Wanna Know?", channel: "Official Arctic Monkeys", duration: "04:32", url: "https://youtube.com", isSelected: true),
        YtDlpSearchResultItem(source: "YT", title: "Gorillaz - Feel Good Inc.", channel: "Gorillaz", duration: "03:42", url: "https://youtube.com", isSelected: true),
        YtDlpSearchResultItem(source: "SC", title: "Justice - D.A.N.C.E.", channel: "Justice", duration: "04:02", url: "https://soundcloud.com", isSelected: true),
    ]

    // Многострочный ввод списка треков (поповер)
    @State private var showBatchPopover: Bool = false
    @State private var batchText: String = ""

    // Параметры скачивания выбранных треков
    @State private var downloadFormat: AppConfig.YtDlpDownloadFormat = .mp3Best
    @State private var trackNamingPattern: AppConfig.YtDlpTrackNamingPattern = .indexTitle
    @State private var createSubfolder: Bool = false
    @State private var subfolderName: String = "Custom Mix"

    private var selectedItems: [YtDlpSearchResultItem] {
        searchResults.filter { $0.isSelected }
    }

    private var areAllSelected: Bool {
        !searchResults.isEmpty && selectedItems.count == searchResults.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupBox {
                VStack(alignment: .leading, spacing: 6) {
                    // Строка 1: Однострочный поиск + кнопка многострочного списка + источник + кнопка Найти
                    HStack(spacing: 8) {
                        TextField("Введите название трека для поиска (Топ-5)...", text: $searchQuery)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit {
                                triggerSingleSearch()
                            }

                        Button(action: {
                            showBatchPopover.toggle()
                        }) {
                            Label("Список", systemImage: "text.badge.plus")
                        }
                        .help("Вставить многострочный список названий треков")
                        .popover(isPresented: $showBatchPopover, arrowEdge: .bottom) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Поиск по списку названий")
                                    .font(.headline)
                                Text("Вставьте названия треков (по одному на строке). Для каждой строки будет найден лучший вариант из выбранного источника.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)

                                TextEditor(text: $batchText)
                                    .font(.system(.callout, design: .monospaced))
                                    .frame(height: 160)
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.gray.opacity(0.3)))

                                HStack {
                                    Button("Очистить") {
                                        batchText = ""
                                    }
                                    .buttonStyle(.borderless)
                                    .foregroundColor(.secondary)

                                    Spacer()

                                    Button("Найти треки по списку") {
                                        showBatchPopover = false
                                        triggerBatchSearch()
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
                        .frame(width: 185)

                        Button(action: triggerSingleSearch) {
                            Label("Найти", systemImage: "magnifyingglass")
                        }
                        .buttonStyle(.bordered)
                        .disabled(runner.isRunning || searchQuery.trimmingCharacters(in: .whitespaces).isEmpty)
                    }

                    // Строка 2: Интерактивный чек-лист (растягивается на всё доступное место)
                    if searchResults.isEmpty {
                        Text("Введите название трека или вставьте треклист через «Список», чтобы подобрать аудиодорожки")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        VStack(spacing: 4) {
                            // Мини-тулбар таблицы
                            HStack {
                                Button(areAllSelected ? "Снять выделение" : "Выбрать все") {
                                    let targetState = !areAllSelected
                                    for idx in searchResults.indices {
                                        searchResults[idx].isSelected = targetState
                                    }
                                }
                                .buttonStyle(.borderless)
                                .font(.caption2)

                                Spacer()

                                Text("Найдено: \(searchResults.count) • Выбрано: \(selectedItems.count)")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)

                                Button("Очистить список") {
                                    searchResults.removeAll()
                                }
                                .buttonStyle(.borderless)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            }

                            ScrollView {
                                VStack(spacing: 3) {
                                    ForEach($searchResults) { $item in
                                        HStack(spacing: 8) {
                                            Toggle("", isOn: $item.isSelected)
                                                .toggleStyle(.checkbox)
                                                .labelsHidden()

                                            Text(item.source)
                                                .font(.caption2.bold())
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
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
                                                .frame(maxWidth: 140, alignment: .trailing)

                                            Text(item.duration)
                                                .font(.caption2.monospacedDigit())
                                                .foregroundColor(.secondary)
                                                .frame(width: 44, alignment: .trailing)
                                        }
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color(NSColor.controlBackgroundColor))
                                        .cornerRadius(5)
                                    }
                                }
                            }
                            .frame(maxHeight: .infinity)
                        }
                    }

                    Divider()

                    // Строка 3: Настройки скачивания для выбранных треков
                    HStack(spacing: 12) {
                        HStack(spacing: 6) {
                            Text("Формат:")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                                .fixedSize()
                            Picker("", selection: $downloadFormat) {
                                ForEach(AppConfig.YtDlpDownloadFormat.allCases) { format in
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
                            Picker("", selection: $trackNamingPattern) {
                                ForEach(AppConfig.YtDlpTrackNamingPattern.allCases) { pattern in
                                    Text(pattern.label).tag(pattern)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 145)
                        }
                        Spacer()
                        Toggle("Подпапка:", isOn: $createSubfolder)
                            .toggleStyle(.checkbox)
                            .font(.caption.bold())
                            .fixedSize()
                        TextField("Имя папки...", text: $subfolderName)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 135)
                            .disabled(!createSubfolder)
                            .opacity(createSubfolder ? 1.0 : 0.55)
                    }
                }
                .padding(4)
            }
            .frame(maxHeight: .infinity)
            // Нижняя панель кнопок
            HStack(spacing: 12) {
                Button(action: {
                    downloadSelectedItems()
                }) {
                    Text(runner.isRunning
                        ? "Выполняется..."
                        : (selectedItems.isEmpty ? "Скачать выбранные" : "Скачать выбранные ((selectedItems.count))"))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(StyleConfig.BrandProminentButtonStyle())
                .disabled(runner.isRunning || selectedItems.isEmpty)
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

    private func triggerSingleSearch() {
        // TODO: Вызов CLI поиска Топ-5 для searchQuery
    }

    private func triggerBatchSearch() {
        // TODO: Вызов CLI поиска Топ-1 для каждой строки batchText
    }

    private func downloadSelectedItems() {
        // TODO: Передача массива selectedItems.map(.url) в CLI для скачивания
    }
}
