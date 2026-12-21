import SwiftUI

// --- ВКЛАДКА 2: КОНВЕРТАЦИЯ МЕДИА ---
struct ConvertTabView: View {
    @ObservedObject var runner: BridgeRunner
    @State private var inputPath: String = AppConfig.defaultContentDir
    @State private var targetFormat: String = "MP3"
    @State private var postfix: String = "_FORMATTED"
    @State private var saveInCurrent: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GroupBox {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Исходный файл или директория")
                        .font(.caption.bold())
                        .foregroundColor(.secondary)
                    HStack {
                        TextField("Укажите путь или выберите объект через Finder...", text: $inputPath)
                            .textFieldStyle(.roundedBorder)
                        Button("📄 Выбрать файл") {
                            runner.pickPath(chooseDirectory: false, initialPath: inputPath) { inputPath = $0 }
                        }
                        Button("📁 Выбрать папку") {
                            runner.pickPath(chooseDirectory: true, initialPath: inputPath) { inputPath = $0 }
                        }
                    }
                }
                .padding(4)
            }

            GroupBox {
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Целевой формат")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                        Picker("", selection: $targetFormat) {
                            ForEach(AppConfig.targetFormats, id: \.self) { Text($0) }
                        }
                        .labelsHidden()
                        .frame(width: 120)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Суффикс новой директории")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                        TextField("_FORMATTED", text: $postfix)
                            .textFieldStyle(.roundedBorder)
                            .disabled(saveInCurrent)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Toggle("Сохранять в исходную директорию", isOn: $saveInCurrent)
                        Text("Отключите, чтобы создать отдельную папку")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(4)
            }

            Spacer()

            Button(action: {
                var args = ["convert", "--path", inputPath, "--format", targetFormat, "--postfix", postfix]
                if saveInCurrent { args.append("--in-current") }
                runner.execute(args: args)
            }) {
                Text(runner.isRunning ? "Выполняется..." : "Начать конвертацию")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(runner.isRunning || inputPath.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.top, 8)
    }
}
