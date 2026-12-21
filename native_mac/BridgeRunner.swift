import SwiftUI
import AppKit

// --- МОСТ К PYTHON CORE ---
@MainActor
class BridgeRunner: ObservableObject {
    @Published var logs: String = ""
    @Published var isRunning: Bool = false

    private let pythonPath = "/Users/ivanbakureivch/Documents/Ect/AudioPipe/.venv/bin/python"
    private let cliScriptPath = "/Users/ivanbakureivch/Documents/Ect/AudioPipe/cli.py"

    func pickPath(chooseDirectory: Bool, initialPath: String? = nil, completion: @escaping (String) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = !chooseDirectory
        panel.canChooseDirectories = chooseDirectory
        panel.allowsMultipleSelection = false
        panel.prompt = chooseDirectory ? "Выбрать папку" : "Выбрать файл"

        let startDir = (initialPath?.isEmpty == false) ? initialPath! : AppConfig.defaultContentDir
        if FileManager.default.fileExists(atPath: startDir) {
            panel.directoryURL = URL(fileURLWithPath: startDir)
        }

        if panel.runModal() == .OK, let url = panel.url {
            completion(url.path)
        }
    }

    func execute(args: [String]) {
        guard FileManager.default.fileExists(atPath: pythonPath) else {
            logs = "❌ Не найден Python по пути:\n\(pythonPath)\nПроверьте виртуальное окружение .venv."
            return
        }
        guard FileManager.default.fileExists(atPath: cliScriptPath) else {
            logs = "❌ Не найден скрипт диспетчера:\n\(cliScriptPath)"
            return
        }

        isRunning = true
        logs = ""

        let pyExec = pythonPath
        let script = cliScriptPath

        Task.detached { [weak self] in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: pyExec)
            process.arguments = [script] + args

            var env = ProcessInfo.processInfo.environment
            env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:" + (env["PATH"] ?? "")
            env["PYTHONUNBUFFERED"] = "1"
            process.environment = env

            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe

            let runner = self
            pipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                if !data.isEmpty, let str = String(data: data, encoding: .utf8) {
                    Task { @MainActor in
                        runner?.logs += str
                    }
                }
            }

            do {
                try process.run()
                process.waitUntilExit()
            } catch {
                Task { @MainActor [weak self] in
                    self?.logs += "\n❌ Ошибка запуска процесса: \(error.localizedDescription)"
                }
            }

            pipe.fileHandleForReading.readabilityHandler = nil
            await MainActor.run { [weak self] in
                self?.isRunning = false
            }
        }
    }
}
