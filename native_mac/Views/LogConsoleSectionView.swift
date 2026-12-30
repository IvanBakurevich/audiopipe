import SwiftUI

struct LogConsoleSectionView: View {
    @ObservedObject var runner: BridgeRunner

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Журнал выполнения")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                Spacer()
                if !runner.logs.isEmpty && !runner.isRunning {
                    Button("Очистить") {
                        runner.logs = ""
                    }
                    .buttonStyle(.borderless)
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
            }

            ScrollViewReader { proxy in
                ScrollView {
                    Text(runner.logs.isEmpty ? "Здесь будет отображаться статус выполнения..." : runner.logs)
                        .font(.system(.callout, design: .monospaced))
                        .foregroundColor(runner.logs.isEmpty ? .secondary : .primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                        .padding(10)
                        .id("bottom")
                }
                .background(Color(NSColor.textBackgroundColor))
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.25)))
                .onChange(of: runner.logs) {
                    proxy.scrollTo("bottom", anchor: .bottom)
                }
            }
        }
        .padding(.top, 6)
        .frame(maxHeight: .infinity)
    }
}
