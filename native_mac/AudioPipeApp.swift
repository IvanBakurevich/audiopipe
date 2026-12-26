import AppKit
import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case ytdlp = "Загрузка Youtube/SoundCloud"
    case yellowWave = "Загрузка YellowWave"
    case convert = "Конвертация медиа"
    case rename = "Нумерация медиа"

    var id: String { rawValue }
}

@main
struct AudioPipeApp: App {
    init() {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    var body: some Scene {
        WindowGroup {
            MainContentView()
                .frame(minWidth: 900, maxWidth: .infinity, minHeight: 680, maxHeight: .infinity)
        }
        .defaultSize(width: 900, height: 700)
    }
}

/// --- ГЛАВНОЕ ОКНО С ВКЛАДКАМИ ---
struct MainContentView: View {
    @StateObject private var runner = BridgeRunner()
    @State private var selectedTab: AppTab = .ytdlp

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

            // Яркая кастомная панель вкладок
            HStack(spacing: 6) {
                ForEach(AppTab.allCases) { tab in
                    let isSelected = selectedTab == tab
                    Button(action: {
                        selectedTab = tab
                    }) {
                        HStack(spacing: 6) {
                            Text(tab.rawValue)
                                .font(.callout.weight(isSelected ? .semibold : .regular))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 7)
                                .fill(isSelected ? AnyShapeStyle(StyleConfig.brandGradient) : AnyShapeStyle(Color.clear))
                        )
                        .foregroundColor(isSelected ? .white : .secondary)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(NSColor.controlBackgroundColor))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.gray.opacity(0.25), lineWidth: 1)
                    )
            )

            // Содержимое активной вкладки с единой высотой
            Group {
                switch selectedTab {
                case .ytdlp:
                    YtDlpDownloaderTabView(runner: runner)
                case .yellowWave:
                    YellowWaveDownloaderTabView(runner: runner)
                case .convert:
                    ConverterTabView(runner: runner)
                case .rename:
                    EnumeratorTabView(runner: runner)
                }
            }
            .frame(height: 295, alignment: .top)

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
