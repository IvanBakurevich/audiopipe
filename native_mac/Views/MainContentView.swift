import AppKit
import SwiftUI

/// --- ГЛАВНОЕ ОКНО С ВКЛАДКАМИ ---
struct MainContentView: View {
    // Изолированные ViewModel (со своими BridgeRunner) для 1-й вкладки
    @StateObject private var openMediaDownloadByUrlViewModel = OpenMediaDownloadByUrlViewModel()
    @StateObject private var openMediaDownloadByTitleViewModel = OpenMediaDownloadByTitleViewModel()
    @StateObject private var openMediaDownloadByTitleBatchViewModel = OpenMediaDownloadByTitleBatchViewModel()
    @State private var openMediaTabMode: AppConfig.OpenMediaTabMode = .byUrl
    @State private var openMediaSaveDir: String = AppConfig.defaultContentDir

    // Изолированные раннеры для остальных 3 вкладок
    @StateObject private var yellowWaveRunner = BridgeRunner()
    @StateObject private var converterRunner = BridgeRunner()
    @StateObject private var enumeratorRunner = BridgeRunner()

    @State private var selectedTab: AppConfig.AppTab = .openMedia
    @State private var topPaneHeight: CGFloat = 310

    private var activeRunner: BridgeRunner {
        switch selectedTab {
        case .openMedia:
            switch openMediaTabMode {
            case .byUrl: return openMediaDownloadByUrlViewModel.runner
            case .byTitle: return openMediaDownloadByTitleViewModel.runner
            case .byTitleBatch: return openMediaDownloadByTitleBatchViewModel.runner
            }
        case .yellowWave:
            return yellowWaveRunner
        case .converter:
            return converterRunner
        case .enumerator:
            return enumeratorRunner
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Шапка и панель вкладок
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
                    ForEach(AppConfig.AppTab.allCases) { tab in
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
                        case .openMedia:
                            OpenMediaDownloadTabView(
                                urlViewModel: openMediaDownloadByUrlViewModel,
                                titleViewModel: openMediaDownloadByTitleViewModel,
                                batchViewModel: openMediaDownloadByTitleBatchViewModel,
                                tabMode: $openMediaTabMode,
                                saveDir: $openMediaSaveDir
                            )
                        case .yellowWave:
                            YellowWaveDownloaderTabView(runner: yellowWaveRunner)
                        case .converter:
                            ConverterTabView(runner: converterRunner)
                        case .enumerator:
                            EnumeratorTabView(runner: enumeratorRunner)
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

                    // Нижняя часть: журнал выполнения активной вкладки
                    LogConsoleSectionView(runner: activeRunner)
                }
            }
        }
        .padding(20)
    }
}
