import AppKit
import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case ytDlp = "Загрузка Youtube/SoundCloud"
    case yellowWave = "Загрузка YellowWave"
    case convert = "Конвертация медиа"
    case rename = "Нумерация медиа"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .ytDlp: return "arrow.down.circle"
        case .yellowWave: return "music.note.list"
        case .convert: return "arrow.triangle.2.circlepath"
        case .rename: return "list.number"
        }
    }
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
    @StateObject private var ytdlpUrlVM = YtDlpUrlViewModel()
    @State private var ytdlpSaveDir: String = AppConfig.defaultContentDir
    @State private var selectedTab: AppTab = .ytDlp
    @State private var topPaneHeight: CGFloat = 310

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Шапка и панель вкладок с боковыми отступами 20pt
            VStack(alignment: .leading, spacing: 12) {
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
                                Image(systemName: tab.icon)
                                    .font(.callout)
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
            }

            GeometryReader { geo in
                let maxTopHeight = max(300, geo.size.height - 140)
                let clampedTopHeight = min(max(300, topPaneHeight), maxTopHeight)

                VStack(spacing: 0) {
                    // Верхняя часть: содержимое активной вкладки (высота фиксирована в State)
                    Group {
                        switch selectedTab {
                        case .ytDlp:
                            YtDlpDownloaderTabView(
                                runner: runner,
                                urlViewModel: ytdlpUrlVM,
                                saveDir: $ytdlpSaveDir
                            )
                        case .yellowWave:
                            YellowWaveDownloaderTabView(runner: runner)
                        case .convert:
                            ConverterTabView(runner: runner)
                        case .rename:
                            EnumeratorTabView(runner: runner)
                        }
                    }
                    .padding(.bottom, 8)
                    .frame(height: clampedTopHeight, alignment: .top)

                    // Интерактивный ползунок с фиксацией позиции
                    ZStack {
                        Divider()
                        Capsule()
                            .fill(Color.gray.opacity(0.45))
                            .frame(width: 36, height: 4)
                    }
                    .frame(height: 12)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onHover { hovering in
                        if hovering {
                            NSCursor.resizeUpDown.push()
                        } else {
                            NSCursor.pop()
                        }
                    }
                    .gesture(
                        DragGesture(minimumDistance: 1)
                            .onChanged { value in
                                let newHeight = clampedTopHeight + value.translation.height
                                topPaneHeight = min(max(300, newHeight), maxTopHeight)
                            }
                    )

                    // Нижняя часть: журнал выполнения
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
        }
        .padding(20)
    }
}
