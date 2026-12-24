import SwiftUI

// --- ВКЛАДКА 4: НУМЕРАЦИЯ ТРЕКОВ ---
struct RenameTabView: View {
    @ObservedObject var runner: BridgeRunner
    @State private var folderPath: String = AppConfig.defaultContentDir
    @State private var fileFilter: AppConfig.MediaFileFilter = .allAudio
    @State private var postfix: String = "_ENUMERATED"
    @State private var saveInCurrent: Bool = false
    @State private var dryRun: Bool = false

    @State private var showInPlaceAlert: Bool = false
    @State private var showUndoAlert: Bool = false
    @State private var showFormatsPopover: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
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
                        .help("Показать список поддерживаемых форматов")
                        .popover(isPresented: $showFormatsPopover, arrowEdge: .trailing) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Поддерживаемые форматы")
                                    .font(.headline)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("🎵 Аудио:")
                                        .font(.caption.bold())
                                    Text(".mp3, .m4a, .aac, .flac, .wav, .ogg")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("🎬 Видео:")
                                        .font(.caption.bold())
                                    Text(".mp4, .avi, .mkv, .mov, .wmv, .flv, .webm")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(12)
                            .frame(width: 320)
                        }
                    }

                    HStack {
                        TextField("Укажите путь к директории...", text: $folderPath)
                            .textFieldStyle(.roundedBorder)
                        Button("📁 Выбрать папку") {
                            runner.pickPath(chooseDirectory: true, initialPath: folderPath) { folderPath = $0 }
                        }
                    }
                }
                .padding(4)
            }

            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top, spacing: 24) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Фильтр файлов")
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
                            Text("Суффикс новой директории")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            TextField("_ENUMERATED", text: $postfix)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 180)
                                .disabled(saveInCurrent)
                        }
                        .opacity(saveInCurrent ? 0.55 : 1.0)

                        Spacer()
                    }

                    Divider()

                    HStack(spacing: 24) {
                        VStack(alignment: .leading, spacing: 2) {
                            Toggle("Сохранять в исходную директорию", isOn: $saveInCurrent)
                            Text("Переименовать файлы на месте (создаст точку отката)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Toggle("Предпросмотр (Dry Run)", isOn: $dryRun)
                            Text("Показать итоговый порядок в журнале без изменения файлов")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(4)
            }

            HStack(spacing: 12) {
                Button(action: {
                    if saveInCurrent && !dryRun {
                        showInPlaceAlert = true
                    } else {
                        runRename()
                    }
                }) {
                    Text(runner.isRunning ? "Выполняется..." : (dryRun ? "Показать предпросмотр" : "Отсортировать и пронумеровать"))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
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
            Button("Отмена", role: .cancel) { }
            Button("Переименовать", role: .destructive) {
                runRename()
            }
        } message: {
            Text("Включен режим «Сохранять в исходную директорию». Исходные имена файлов в выбранной папке будут изменены напрямую (для безопасности автоматически создастся точка отката). Продолжить?")
        }
        .alert("Откатить последнее переименование?", isPresented: $showUndoAlert) {
            Button("Отмена", role: .cancel) { }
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
            "--postfix", postfix
        ]
        if saveInCurrent { args.append("--in-current") }
        if dryRun { args.append("--dry-run") }
        runner.execute(args: args)
    }
}
