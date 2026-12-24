import SwiftUI
import AppKit

@main
struct AudioPipeApp: App {
    init() {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    var body: some Scene {
        WindowGroup {
            MainContentView()
                // Задаем минимальный размер, меньше которого окно нельзя сжать,
                // и разрешаем растягиваться на весь экран (.infinity)
                .frame(minWidth: 900, maxWidth: .infinity, minHeight: 720, maxHeight: .infinity)

        }
        // Начальный размер окна при первом запуске
        .defaultSize(width: 720, height: 600)
    }
}

// --- ГЛАВНОЕ ОКНО С ВКЛАДКАМИ ---
struct MainContentView: View {
    @StateObject private var runner = BridgeRunner()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                if let appIcon = NSApp.applicationIconImage {
                    Image(nsImage: appIcon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 40, height: 40)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("AudioPipe")
                        .font(.title2.bold())
                    Text("Модульный конвейер загрузки, конвертации и организации аудиотеки")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }

            TabView {
                DownloadYoutubeTabView(runner: runner)
                    .tabItem { Label("Загрузка Youtube", systemImage: "arrow.down.circle") }

                DownloadYellowWaveTabView(runner: runner)
                    .tabItem { Label("Загрузка YellowWave", systemImage: "music.note.list") }

                ConvertTabView(runner: runner)
                    .tabItem { Label("Конвертация медиа", systemImage: "arrow.triangle.2.circlepath") }

                RenameTabView(runner: runner)
                    .tabItem { Label("Нумерация треков", systemImage: "list.number") }
            }
            .frame(height: 275)
            .fixedSize(horizontal: false, vertical: true)

            Divider()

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
        .padding(20)
    }
}
