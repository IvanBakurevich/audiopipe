import AppKit
import Foundation
import UniformTypeIdentifiers

/// Системный диалог macOS (Finder) для выбора папок и файлов
enum SystemFilePicker {
    @MainActor
    static func pick(
        mode: FilePickerButton.SelectionMode = .directory,
        initialPath: String? = nil,
        allowedTypes: [UTType]? = nil,
        completion: @escaping (String) -> Void
    ) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false

        switch mode {
        case .directory:
            panel.canChooseFiles = false
            panel.canChooseDirectories = true
            panel.prompt = "Выбрать папку"
        case .file:
            panel.canChooseFiles = true
            panel.canChooseDirectories = false
            panel.prompt = "Выбрать файл"
        case .fileOrDirectory:
            panel.canChooseFiles = true
            panel.canChooseDirectories = true
            panel.prompt = "Выбрать"
        }

        if let allowedTypes, mode != .directory {
            panel.allowedContentTypes = allowedTypes
        }

        let startDir = (initialPath?.isEmpty == false) ? initialPath! : AppConfig.defaultContentDir
        if FileManager.default.fileExists(atPath: startDir) {
            let url = URL(fileURLWithPath: startDir)
            var isDir: ObjCBool = false
            FileManager.default.fileExists(atPath: startDir, isDirectory: &isDir)
            panel.directoryURL = isDir.boolValue ? url : url.deletingLastPathComponent()
        }

        if panel.runModal() == .OK, let url = panel.url {
            completion(url.path)
        }
    }
}
