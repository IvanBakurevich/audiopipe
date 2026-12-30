import Foundation
import SwiftUI

/// --- МОСТ К PYTHON CORE (С ИЗОЛИРОВАННЫМ ЖУРНАЛОМ ДЛЯ КАЖДОЙ ВКЛАДКИ) ---
@MainActor
class BridgeRunner: ObservableObject {
    @Published var logs: String = ""
    @Published var isRunning: Bool = false

    private var activeProcess: Process?

    /// Ищем скрипт внутри самого бандла AudioPipe.app/Contents/Resources/python_core/cli.py
    private static var cliScriptPath: String? {
        Bundle.main.path(forResource: "cli", ofType: "py", inDirectory: "python_core")
    }

    /// Ищем Python: сначала в .venv внутри бандла, затем в Homebrew / системных путях
    private static var pythonPath: String? {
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

    /// Единая фабрика настроенного Python-процесса (убирает дублирование между execute и fetchJson)
    private func makeProcess(args: [String]) -> (process: Process?, error: String?) {
        guard let script = Self.cliScriptPath else {
            return (nil, "❌ Внутри AudioPipe.app не найден встроенный скрипт cli.py.\nПересоберите приложение через build.sh.")
        }
        guard let pyExec = Self.pythonPath else {
            return (nil, "❌ На этом Mac не найден интерпретатор Python 3 (проверены .venv, /opt/homebrew/bin/python3, /usr/local/bin/python3, /usr/bin/python3).")
        }

        let coreDir = URL(fileURLWithPath: script).deletingLastPathComponent().path
        let depsDir = URL(fileURLWithPath: coreDir).appendingPathComponent("deps").path

        var pythonPaths = [coreDir]
        if FileManager.default.fileExists(atPath: depsDir) {
            pythonPaths.append(depsDir)
        }

        var env = ProcessInfo.processInfo.environment
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:" + (env["PATH"] ?? "")
        env["PYTHONUNBUFFERED"] = "1"
        env["PYTHONPATH"] = pythonPaths.joined(separator: ":")

        let process = Process()
        process.executableURL = URL(fileURLWithPath: pyExec)
        process.arguments = [script] + args
        process.currentDirectoryURL = URL(fileURLWithPath: coreDir)
        process.environment = env

        return (process, nil)
    }

    func stop() {
        guard let process = activeProcess, process.isRunning else { return }
        // Посылаем SIGINT (эквивалент Ctrl+C), чтобы Python корректно удалил .tmp файл и вывел итог
        kill(process.processIdentifier, SIGINT)
    }

    func execute(args: [String]) {
        guard !isRunning else { return }

        let prepared = makeProcess(args: args)
        guard let process = prepared.process else {
            logs = prepared.error ?? "❌ Не удалось подготовить процесс."
            return
        }

        isRunning = true
        logs = ""

        Task.detached { [weak self] in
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

    /// Выполняет CLI-команду, возвращающую JSON-структуру в stdout, без засорения журнала техническим выводом
    func fetchJson<T: Decodable & Sendable>(
        args: [String],
        statusMessage: String,
        as _: T.Type,
        completion: @escaping @MainActor (T) -> Void
    ) {
        guard !isRunning else { return }

        let prepared = makeProcess(args: args)
        guard let process = prepared.process else {
            logs = prepared.error ?? "❌ Не удалось подготовить процесс."
            return
        }

        isRunning = true
        logs = statusMessage + "\n"

        Task.detached { [weak self] in
            let outPipe = Pipe()
            let errPipe = Pipe()
            process.standardOutput = outPipe
            process.standardError = errPipe

            await MainActor.run { [weak self] in
                self?.activeProcess = process
            }

            do {
                try process.run()
                let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
                let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()

                await MainActor.run { [weak self] in
                    self?.activeProcess = nil
                    self?.isRunning = false

                    if process.terminationStatus == 130 || process.terminationReason == .uncaughtSignal {
                        self?.logs += "⏹ Поиск остановлен пользователем.\n"
                        return
                    }

                    if process.terminationStatus != 0 {
                        let errText = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Неизвестная ошибка"
                        self?.logs += "❌ Ошибка поиска:\n\(errText)\n"
                        return
                    }

                    do {
                        let decoded = try JSONDecoder().decode(T.self, from: outData)
                        completion(decoded)
                    } catch {
                        let rawOut = String(data: outData, encoding: .utf8) ?? ""
                        self?.logs += "❌ Ошибка разбора ответа JSON: \(error.localizedDescription)\n\(rawOut)\n"
                    }
                }
            } catch {
                await MainActor.run { [weak self] in
                    self?.activeProcess = nil
                    self?.isRunning = false
                    self?.logs += "❌ Ошибка запуска процесса: \(error.localizedDescription)\n"
                }
            }
        }
    }
}
