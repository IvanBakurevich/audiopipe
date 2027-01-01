import SwiftUI

/// --- КОМПОНЕНТ: МОДАЛЬНЫЙ РЕДАКТОР СПИСКА ТРЕКОВ ---
struct OpenMediaBatchEditorSheet: View {
    let initialText: String
    let onSave: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draftText: String

    init(initialText: String, onSave: @escaping (String) -> Void) {
        self.initialText = initialText
        self.onSave = onSave
        _draftText = State(initialValue: initialText)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Редактор списка треков")
                .font(.headline)

            Text("Вставьте или отредактируйте названия треков (по одному на строке). Нажмите «Сохранить», чтобы применить изменения.")
                .font(.caption)
                .foregroundColor(.secondary)

            TextEditor(text: $draftText)
                .font(.system(.callout, design: .monospaced))
                .frame(height: 220)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.gray.opacity(0.3))
                )

            HStack {
                Button("Очистить") {
                    draftText = ""
                }
                .buttonStyle(.borderless)
                .foregroundColor(.secondary)

                Spacer()

                Button("Отмена") {
                    closeAndClearFocus()
                }
                .keyboardShortcut(.cancelAction)

                Button("Сохранить") {
                    onSave(draftText)
                    closeAndClearFocus()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return, modifiers: .command)
            }
        }
        .padding(16)
        .frame(width: 480)
    }

    private func closeAndClearFocus() {
        dismiss()
        DispatchQueue.main.async {
            NSApp.keyWindow?.makeFirstResponder(nil)
        }
    }
}
