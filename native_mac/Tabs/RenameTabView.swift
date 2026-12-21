import SwiftUI

// --- ВКЛАДКА 3: НУМЕРАЦИЯ ТРЕКОВ ---
struct RenameTabView: View {
    @ObservedObject var runner: BridgeRunner
    @State private var folderPath: String = AppConfig.defaultContentDir
    @State private var fileFilter: String = "ВСЕ АУДИО"
    @State private var postfix: String = "_ENUMERATED"
    @State private var saveInCurrent: Bool = false
    @State private var dryRun: Bool = false

    @State private var showInPlaceAlert: Bool = false
    @State private var showUndoAlert: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GroupBox {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Исходная директория")
                        .font(.caption.bold())
                        .foregroundColor(.secondary)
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
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Фильтр файлов")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Picker("", selection: $fileFilter) {
                                ForEach(AppConfig.renameFilters, id: \.self) { Text($0) }
                            }
                            .labelsHidden()
                            .frame(width: 240)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Суффикс новой директории")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            TextField("_ENUMERATED", text: $postfix)
                                .textFieldStyle(.roundedBorder)
                                .disabled(saveInCurrent)
                        }
                    }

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

            Spacer()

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
        .padding(.top, 8)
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
            "--filter", fileFilter,
            "--postfix", postfix
        ]
        if saveInCurrent { args.append("--in-current") }
        if dryRun { args.append("--dry-run") }
        runner.execute(args: args)
    }
}
