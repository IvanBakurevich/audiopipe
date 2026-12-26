import AppKit
import SwiftUI

/// --- МОСТ К PYTHON CORE ---
@MainActor
class BridgeRunner: ObservableObject {
    @Published var logs: String = ""
    @Published var isRunning: Bool = false

    private var activeProcess: Process?

    /// Ищем скрипт внутри самого бандла AudioPipe.app/Contents/Resources/python_core/cli.py
    private var cliScriptPath: String? {
        Bundle.main.path(forResource: "cli", ofType: "py", inDirectory: "python_core")
    }

    /// Ищем Python: сначала в .venv внутри бандла, затем в Homebrew / системных путях
    private var pythonPath: String? {
        var candidates: [String] = []

        if let bundledVenvPython = Bundle.main.path(forResource: "python", ofType: nil, inDirectory: "python_core/.venv/bin") {
            candidates.append(bundledVenvPython)
        }

        candidates.append(contentsOf: [
            "/opt/homebrew/bin/python3",
            "/usr/local/bin/python3",
            "/usr/bin/python3",
        ])

        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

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

    func stop() {
        guard let process = activeProcess, process.isRunning else { return }
        // Посылаем SIGINT (эквивалент Ctrl+C), чтобы Python корректно удалил .tmp файл и вывел итог
        kill(process.processIdentifier, SIGINT)
    }

    func execute(args: [String]) {
        guard let script = cliScriptPath else {
            logs = "❌ Внутри AudioPipe.app не найден встроенный скрипт cli.py.\nПересоберите приложение через build.sh."
            return
        }
        guard let pyExec = pythonPath else {
            logs = "❌ На этом Mac не найден интерпретатор Python 3 (проверены .venv, /opt/homebrew/bin/python3, /usr/local/bin/python3, /usr/bin/python3)."
            return
        }

        isRunning = true
        logs = ""

        let coreDir = URL(fileURLWithPath: script).deletingLastPathComponent().path
        let depsDir = URL(fileURLWithPath: coreDir).appendingPathComponent("deps").path

        var pythonPaths = [coreDir]
        if FileManager.default.fileExists(atPath: depsDir) {
            pythonPaths.append(depsDir)
        }
        let combinedPythonPath = pythonPaths.joined(separator: ":")

        Task.detached { [weak self] in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: pyExec)
            process.arguments = [script] + args
            process.currentDirectoryURL = URL(fileURLWithPath: coreDir)

            var env = ProcessInfo.processInfo.environment
            env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:" + (env["PATH"] ?? "")
            env["PYTHONUNBUFFERED"] = "1"
            env["PYTHONPATH"] = combinedPythonPath
            process.environment = env

            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe

            await MainActor.run { [weak self] in
                self?.activeProcess = process
            }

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
                self?.activeProcess = nil
                self?.isRunning = false
            }
        }
    }
}
