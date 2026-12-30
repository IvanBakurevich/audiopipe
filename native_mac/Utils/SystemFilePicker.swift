import AppKit
import Foundation
import UniformTypeIdentifiers

/// Системный диалог macOS (Finder) для выбора папок и файлов
enum SystemFilePicker {
    @MainActor
    static func pick(
        chooseDirectory: Bool,
        initialPath: String? = nil,
        allowedTypes: [UTType]? = nil,
        completion: @escaping (String) -> Void
    ) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = !chooseDirectory
        panel.canChooseDirectories = chooseDirectory
        panel.allowsMultipleSelection = false
        panel.prompt = chooseDirectory ? "Выбрать папку" : "Выбрать файл"

        if let allowedTypes, !chooseDirectory {
            panel.allowedContentTypes = allowedTypes
        }

        let startDir = (initialPath?.isEmpty == false) ? initialPath! : AppConfig.defaultContentDir
        if FileManager.default.fileExists(atPath: startDir) {
            panel.directoryURL = URL(fileURLWithPath: startDir)
        }

        if panel.runModal() == .OK, let url = panel.url {
            completion(url.path)
        }
    }
}
