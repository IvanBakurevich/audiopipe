import SwiftUI

/// --- КОМПОНЕНТ: ЧЕКБОКС «ПРИОРИТЕТ АУДИО» С ПОДСКАЗКОЙ (?) ---
struct OpenMediaPreferAudioToggleView: View {
    @Binding var isOn: Bool
    @State private var showHintPopover: Bool = false

    private let hintText = "Добавляет уточнение «Audio» к поисковому запросу, снижая вероятность попадания видеоклипов.\nРаботает только для YouTube."

    var body: some View {
        HStack(spacing: 4) {
            Toggle("Приоритет аудио", isOn: $isOn)
                .toggleStyle(.switch)
                .controlSize(.small)
                .font(.caption.bold())
                .fixedSize()

            Button(action: {
                showHintPopover.toggle()
            }) {
                Image(systemName: "questionmark.circle")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.borderless)
            .help(hintText)
            .popover(isPresented: $showHintPopover, arrowEdge: .bottom) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Приоритет аудио")
                        .font(.headline)
                    Text(hintText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(12)
                .frame(width: 310)
            }
        }
        .padding(.bottom, 3)
    }
}
