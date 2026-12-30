import SwiftUI

/// --- ВКЛАДКА 3: КОНВЕРТАЦИЯ МЕДИА ---
struct ConverterTabView: View {
    @ObservedObject var runner: BridgeRunner

    @State private var inputPath: String = AppConfig.defaultContentDir
    @State private var fileFilter: AppConfig.MediaFileFilter = .allAudio
    @State private var targetFormat: AppConfig.TargetAudioFormat = .mp3
    @State private var postfix: String = "(Converted)"
    @State private var saveInCurrent: Bool = false
    @State private var deleteSource: Bool = false
    @State private var dryRun: Bool = false

    @State private var showDeleteAlert: Bool = false
    @State private var showFormatsPopover: Bool = false

    private var isSingleFileSelected: Bool {
        var isDir: ObjCBool = false
        let trimmed = inputPath.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, FileManager.default.fileExists(atPath: trimmed, isDirectory: &isDir) else {
            return false
        }
        return !isDir.boolValue
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Блок 1: Выбор исходного объекта
            GroupBox {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text("Исходный файл или директория")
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
                                    Text("🎬 Видео (извлечение аудиодорожки):")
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
                        TextField("Укажите путь или выберите объект через Finder...", text: $inputPath)
                            .textFieldStyle(.roundedBorder)
                        Button("📄 Выбрать файл") {
                            SystemFilePicker.pick(chooseDirectory: false, initialPath: inputPath) { inputPath = $0 }
                        }
                        Button("📁 Выбрать папку") {
                            SystemFilePicker.pick(chooseDirectory: true, initialPath: inputPath) { inputPath = $0 }
                        }
                    }
                }
                .padding(4)
            }

            // Блок 2: Параметры конвертации, пути и безопасности
            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    // Строка 1: Что и во что конвертируем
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
                            .disabled(isSingleFileSelected)

                            Text(isSingleFileSelected ? "Выбран одиночный файл" : "Форматы: \(fileFilter.extensionsHint)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .frame(width: 285, alignment: .leading)
                        .opacity(isSingleFileSelected ? 0.6 : 1.0)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Целевой формат")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $targetFormat) {
                                ForEach(AppConfig.TargetAudioFormat.allCases) { format in
                                    Text(format.label).tag(format)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 150)

                            Text(targetFormat.qualityHint)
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

                        Divider()
                            .frame(height: 48)

                        // Правая колонка: удаление исходников и предпросмотр
                        VStack(alignment: .leading, spacing: 6) {
                            VStack(alignment: .leading, spacing: 1) {
                                Toggle("Удалить исходные файлы", isOn: $deleteSource)
                                    .toggleStyle(.checkbox)
                                Text("Только после успешной конвертации")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }

                            VStack(alignment: .leading, spacing: 1) {
                                Toggle("Предпросмотр (Dry Run)", isOn: $dryRun)
                                    .toggleStyle(.checkbox)
                                Text("Показать план в журнале без запуска ffmpeg")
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

            Button(action: {
                if deleteSource, !dryRun {
                    showDeleteAlert = true
                } else {
                    runConvert()
                }
            }) {
                Text(runner.isRunning ? "Выполняется..." : (dryRun ? "Показать предпросмотр" : "Начать конвертацию"))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(StyleConfig.BrandProminentButtonStyle())
            .controlSize(.large)
            .disabled(runner.isRunning || inputPath.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.top, 6)
        .alert("Удалить исходные файлы после конвертации?", isPresented: $showDeleteAlert) {
            Button("Отмена", role: .cancel) {}
            Button("Удалить и конвертировать", role: .destructive) {
                runConvert()
            }
        } message: {
            Text("После успешной конвертации исходные файлы будут безвозвратно удалены с диска (файлы, при конвертации которых возникнет ошибка, останутся нетронутыми). Продолжить?")
        }
    }

    private func runConvert() {
        var args = [
            "convert",
            "--path", inputPath,
            "--filter", fileFilter.rawValue,
            "--format", targetFormat.rawValue,
            "--postfix", postfix,
        ]
        if saveInCurrent { args.append("--in-current") }
        if deleteSource { args.append("--delete-source") }
        if dryRun { args.append("--dry-run") }
        runner.execute(args: args)
    }
}
