import SwiftUI

/// --- ВКЛАДКА 4: НУМЕРАЦИЯ ТРЕКОВ ---
struct EnumeratorTabView: View {
    @ObservedObject var runner: BridgeRunner

    @State private var folderPath: String = AppConfig.defaultContentDir
    @State private var fileFilter: AppConfig.MediaFileFilter = .allAudio
    @State private var postfix: String = "(Enumerated)"
    @State private var saveInCurrent: Bool = false
    @State private var dryRun: Bool = false

    @State private var showInPlaceAlert: Bool = false
    @State private var showUndoAlert: Bool = false
    @State private var showFormatsPopover: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Блок 1: Выбор исходной директории + справка по форматам и тегам
            GroupBox {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text("Исходная директория")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)

                        Button(action: {
                            showFormatsPopover.toggle()
                        }) {
                            Image(systemName: "questionmark.circle")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.borderless)
                        .help("Показать поддерживаемые форматы и правила сортировки")
                        .popover(isPresented: $showFormatsPopover, arrowEdge: .trailing) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Поддерживаемые форматы и сортировка")
                                    .font(.headline)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("🎵 Аудио:")
                                        .font(.caption.bold())
                                    Text(".mp3, .m4a, .aac, .flac, .wav, .ogg")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("🎬 Видео:")
                                        .font(.caption.bold())
                                    Text(".mp4, .avi, .mkv, .mov, .wmv, .flv, .webm")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Divider()
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("🏷️ Теги приоритета в именах файлов:")
                                        .font(.caption.bold())
                                    Text("[PRIMARY-1], [PRIMARY], 000 - всегда ставятся в начало списка перед остальными треками.")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(12)
                            .frame(width: 340)
                        }
                    }

                    HStack {
                        TextField("Укажите путь к директории...", text: $folderPath)
                            .textFieldStyle(.roundedBorder)
                        Button("📁 Выбрать папку") {
                            SystemFilePicker.pick(chooseDirectory: true, initialPath: folderPath) { folderPath = $0 }
                        }
                    }
                }
                .padding(4)
            }

            // Блок 2: Фильтр файлов, место сохранения и режим запуска (эталонная сетка)
            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    // Строка 1: Фильтр исходных файлов + памятка по приоритетам
                    HStack(alignment: .top, spacing: 24) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Фильтр исходных файлов")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $fileFilter) {
                                ForEach(AppConfig.MediaFileFilter.allCases) { filter in
                                    Text(filter.label).tag(filter)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 220)

                            Text("Форматы: \(fileFilter.extensionsHint)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .frame(width: 285, alignment: .leading)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Порядок сортировки")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Text("1. Теги [PRIMARY-N], [PRIMARY] и префикс 000")
                                .font(.caption)
                            Text("2. Существующие номера (001, 002...) → Алфавит")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }

                        Spacer()
                    }

                    Divider()

                    // Строка 2: Куда сохраняем (слева) и безопасность / Dry Run (справа)
                    HStack(alignment: .top, spacing: 24) {
                        // Левая колонка: место сохранения + связанный суффикс
                        VStack(alignment: .leading, spacing: 6) {
                            Toggle("Сохранять в исходную папку", isOn: $saveInCurrent)
                                .toggleStyle(.checkbox)

                            HStack(spacing: 6) {
                                Text("Суффикс новой папки:")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                TextField("(Enumerated)", text: $postfix)
                                    .textFieldStyle(.roundedBorder)
                                    .frame(width: 140)
                            }
                            .disabled(saveInCurrent)
                            .opacity(saveInCurrent ? 0.55 : 1.0)
                        }
                        .frame(width: 285, alignment: .leading)

                        Divider()
                            .frame(height: 48)

                        // Правая колонка: предпросмотр и информация об откате
                        VStack(alignment: .leading, spacing: 6) {
                            VStack(alignment: .leading, spacing: 1) {
                                Toggle("Предпросмотр (Dry Run)", isOn: $dryRun)
                                    .toggleStyle(.checkbox)
                                Text("Показать итоговый порядок в журнале без изменения файлов")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }

                            HStack(spacing: 4) {
                                Image(systemName: "arrow.uturn.backward.circle")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                Text("При работе в исходной папке создаётся точка отката")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }

                        Spacer()
                    }
                }
                .padding(4)
            }

            Spacer(minLength: 0)

            // Кнопки запуска и отката
            HStack(spacing: 12) {
                Button(action: {
                    if saveInCurrent, !dryRun {
                        showInPlaceAlert = true
                    } else {
                        runRename()
                    }
                }) {
                    Text(runner.isRunning ? "Выполняется..." : (dryRun ? "Показать предпросмотр" : "Отсортировать и пронумеровать"))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(StyleConfig.BrandProminentButtonStyle())
                .controlSize(.large)
                .disabled(runner.isRunning || folderPath.trimmingCharacters(in: .whitespaces).isEmpty)

                Button(action: {
                    showUndoAlert = true
                }) {
                    Text("↩️ Откатить")
                        .frame(width: 130)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(runner.isRunning || folderPath.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(.top, 6)
        .alert("Переименовать исходные файлы на месте?", isPresented: $showInPlaceAlert) {
            Button("Отмена", role: .cancel) {}
            Button("Переименовать", role: .destructive) {
                runRename()
            }
        } message: {
            Text("Включен режим «Сохранять в исходную папку». Исходные имена файлов в выбранной папке будут изменены напрямую (для безопасности автоматически создастся точка отката). Продолжить?")
        }
        .alert("Откатить последнее переименование?", isPresented: $showUndoAlert) {
            Button("Отмена", role: .cancel) {}
            Button("Откатить", role: .destructive) {
                runner.execute(args: ["undo", "--path", folderPath])
            }
        } message: {
            Text("Файлам в выбранной директории будут возвращены их исходные имена из журнала отката (.audiopipe_undo.json). Продолжить?")
        }
    }

    private func runRename() {
        var args = [
            "rename",
            "--path", folderPath,
            "--filter", fileFilter.rawValue,
            "--postfix", postfix,
        ]
        if saveInCurrent { args.append("--in-current") }
        if dryRun { args.append("--dry-run") }
        runner.execute(args: args)
    }
}
