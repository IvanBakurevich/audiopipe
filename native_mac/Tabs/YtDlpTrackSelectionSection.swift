import SwiftUI

/// --- ОБЩИЙ КОМПОНЕНТ: ТАБЛИЦА ВЫБОРА ТРЕКОВ, ПАНЕЛЬ НАСТРОЕК И КНОПКИ ЗАГРУЗКИ ---
struct YtDlpTrackSelectionSection: View {
    @ObservedObject var runner: BridgeRunner
    @Binding var items: [YtDlpTrackItem]
    @Binding var saveDir: String

    @Binding var downloadFormat: AppConfig.YtDlpDownloadFormat
    @Binding var trackNamingPattern: AppConfig.YtDlpTrackNamingPattern
    @Binding var createSubfolder: Bool
    @Binding var subfolderName: String

    let emptyPlaceholderText: String
    let isSubfolderControlsDisabled: Bool
    let onDownload: (YtDlpDownloadRequest) -> Void

    private var selectedItems: [YtDlpTrackItem] {
        items.filter { $0.isSelected }
    }

    private var areAllSelected: Bool {
        !items.isEmpty && selectedItems.count == items.count
    }

    private func selectionBinding(for item: YtDlpTrackItem) -> Binding<Bool> {
        Binding(
            get: {
                items.first(where: { $0.id == item.id })?.isSelected ?? false
            },
            set: { newValue in
                if let index = items.firstIndex(where: { $0.id == item.id }) {
                    items[index].isSelected = newValue
                }
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Интерактивный чек-лист найденных треков
            if items.isEmpty {
                Text(emptyPlaceholderText)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 4) {
                    // Мини-тулбар таблицы
                    HStack {
                        Button(areAllSelected ? "Снять выделение" : "Выбрать все") {
                            let targetState = !areAllSelected
                            for idx in items.indices {
                                items[idx].isSelected = targetState
                            }
                        }
                        .buttonStyle(.borderless)
                        .font(.caption2)

                        Spacer()

                        Text("Найдено: \(items.count) • Выбрано: \(selectedItems.count)")
                            .font(.caption2)
                            .foregroundColor(.secondary)

                        Button("Очистить список") {
                            items.removeAll()
                        }
                        .buttonStyle(.borderless)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    }

                    ScrollView {
                        VStack(spacing: 3) {
                            ForEach(items) { item in
                                HStack(spacing: 8) {
                                    Toggle("", isOn: selectionBinding(for: item))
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
                                        .frame(maxWidth: 150, alignment: .trailing)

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

            // Панель настроек скачивания для выбранных треков (без PlaylistFolderPattern)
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

                HStack(spacing: 6) {
                    Toggle("Подпапка:", isOn: $createSubfolder)
                        .toggleStyle(.checkbox)
                        .font(.caption.bold())
                        .fixedSize()
                        .disabled(isSubfolderControlsDisabled)

                    TextField("Имя папки...", text: $subfolderName)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 155)
                        .disabled(isSubfolderControlsDisabled || !createSubfolder)
                        .opacity((isSubfolderControlsDisabled || !createSubfolder) ? 0.55 : 1.0)
                }
                .opacity(isSubfolderControlsDisabled ? 0.55 : 1.0)
            }
        }
    }
}

/// --- ОБЩАЯ НИЖНЯЯ ПАНЕЛЬ КНОПОК ЗАГРУЗКИ И ОСТАНОВКИ ---
struct YtDlpBottomActionBar: View {
    @ObservedObject var runner: BridgeRunner
    let selectedItems: [YtDlpTrackItem]
    let downloadFormat: AppConfig.YtDlpDownloadFormat
    let onStartDownload: () -> Void

    @State private var showFormatFallbackAlert: Bool = false

    private var hasAudioOnlySources: Bool {
        selectedItems.contains { $0.source == "SC" }
    }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: {
                if downloadFormat.isVideoFormat, hasAudioOnlySources {
                    showFormatFallbackAlert = true
                } else {
                    onStartDownload()
                }
            }) {
                Text(runner.isRunning
                    ? "Выполняется..."
                    : (selectedItems.isEmpty ? "Скачать выбранные" : "Скачать выбранные (\(selectedItems.count))"))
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
        .alert("Часть треков не содержит видео", isPresented: $showFormatFallbackAlert) {
            Button("Продолжить") {
                onStartDownload()
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Выбран видеоформат (MP4), но в списке есть треки из SoundCloud, доступные только в виде аудио (M4A). Они будут сохранены как аудиофайлы. Продолжить?")
        }
    }
}

/// --- ОБЩИЙ ЧЕКБОКС «ПРИОРИТЕТ АУДИО» С ПОДСКАЗКОЙ (?) ---
struct YtDlpPreferAudioToggle: View {
    @Binding var isOn: Bool
    @State private var showHintPopover: Bool = false

    private let hintText = "Добавляет уточнение «Audio» к поисковому запросу, снижая вероятность попадания видеоклипов.\nРаботает только для YouTube."

    var body: some View {
        HStack(spacing: 4) {
            Toggle("Приоритет аудио", isOn: $isOn)
                .toggleStyle(.checkbox)
                .font(.caption.bold())
                .fixedSize()

            Button(action: {
                showHintPopover.toggle()
            }) {
                Image(systemName: "questionmark.circle")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.borderless)
            .help(hintText)
            .popover(isPresented: $showHintPopover, arrowEdge: .bottom) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Приоритет аудио")
                        .font(.headline)
                    Text(hintText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(12)
                .frame(width: 310)
            }
        }
        .padding(.bottom, 3)
    }
}
