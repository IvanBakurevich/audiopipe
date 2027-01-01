import SwiftUI
import UniformTypeIdentifiers

/// --- КОМПОНЕНТ: КНОПКА ВЫБОРА ФАЙЛА ИЛИ ПАПКИ (...) ---
struct FilePickerButton: View {
    enum SelectionMode: String, CaseIterable, Identifiable {
        case directory
        case file
        case fileOrDirectory

        var id: String { rawValue }

        var helpText: String {
            switch self {
            case .directory: return "Выбрать папку"
            case .file: return "Выбрать файл"
            case .fileOrDirectory: return "Выбрать файл или папку"
            }
        }
    }

    @Binding var path: String
    var mode: SelectionMode = .directory
    var allowedTypes: [UTType]? = nil

    var body: some View {
        Button {
            SystemFilePicker.pick(
                mode: mode,
                initialPath: path,
                allowedTypes: allowedTypes
            ) { selectedPath in
                path = selectedPath
            }
        } label: {
            Image(systemName: "ellipsis")
                .frame(minWidth: 16, minHeight: 16)
        }
        .fixedSize()
        .nativeButtonHover()
        .help(mode.helpText)
    }
}
