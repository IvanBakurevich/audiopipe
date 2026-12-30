import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// --- КОМПОНЕНТ: ТАБЛИЦА ВЫБОРА ТРЕКОВ ---
struct OpenMediaTrackSelectionSectionView: View {
    @ObservedObject var viewModel: BaseOpenMediaDownloadViewModel
    let emptyPlaceholderText: String

    @State private var draggedItem: OpenMediaTrackItem?

    private var areAllSelected: Bool {
        !viewModel.items.isEmpty && viewModel.selectedItems.count == viewModel.items.count
    }

    private func selectionBinding(for item: OpenMediaTrackItem) -> Binding<Bool> {
        Binding(
            get: {
                viewModel.items.first(where: { $0.id == item.id })?.isSelected ?? false
            },
            set: { newValue in
                if let index = viewModel.items.firstIndex(where: { $0.id == item.id }) {
                    withAnimation(.easeInOut(duration: 0.12)) {
                        viewModel.items[index].isSelected = newValue
                    }
                }
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if viewModel.items.isEmpty {
                Text(emptyPlaceholderText)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 6) {
                    // Мини-тулбар таблицы с явно кликабельными кнопками
                    HStack(spacing: 8) {
                        ToolbarPillButton(
                            title: areAllSelected ? "Снять выделение" : "Выбрать все",
                            systemImage: areAllSelected ? "checklist.unchecked" : "checklist.checked",
                            tint: .accentColor
                        ) {
                            let targetState = !areAllSelected
                            withAnimation(.easeInOut(duration: 0.12)) {
                                for idx in viewModel.items.indices {
                                    viewModel.items[idx].isSelected = targetState
                                }
                            }
                        }

                        Spacer()

                        Text("Найдено: \(viewModel.items.count) • Выбрано: \(viewModel.selectedItems.count)")
                            .font(.caption2)
                            .foregroundColor(.secondary)

                        ToolbarPillButton(
                            title: "Очистить список",
                            systemImage: "trash",
                            tint: .red
                        ) {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                viewModel.items.removeAll()
                            }
                        }
                    }

                    ScrollView {
                        LazyVStack(spacing: 3) {
                            ForEach(viewModel.items) { item in
                                HStack(spacing: 8) {
                                    // Ручка перетаскивания
                                    Image(systemName: "line.3.horizontal")
                                        .font(.caption2)
                                        .foregroundColor(.secondary.opacity(0.6))

                                    Toggle("", isOn: selectionBinding(for: item))
                                        .toggleStyle(.checkbox)
                                        .labelsHidden()

                                    // Интерактивный бейдж фиксированной ширины (текст справа не дёргается)
                                    SourceLinkBadgeView(source: item.source) {
                                        openInBrowser(item.url)
                                    }

                                    Text(item.title)
                                        .font(.caption)
                                        .foregroundColor(item.isSelected ? .primary : .secondary)
                                        .lineLimit(1)

                                    Spacer()

                                    Text(item.channel)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                        .frame(maxWidth: 150, alignment: .trailing)

                                    Text(item.duration)
                                        .font(.caption2.monospacedDigit())
                                        .foregroundColor(.secondary)
                                        .frame(width: 44, alignment: .trailing)
                                }
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Color(NSColor.controlBackgroundColor))
                                .cornerRadius(5)
                                .opacity(draggedItem?.id == item.id ? 0.5 : (item.isSelected ? 1.0 : 0.48))
                                .onDrag {
                                    draggedItem = item
                                    return NSItemProvider(object: item.id as NSString)
                                }
                                .onDrop(
                                    of: [UTType.text],
                                    delegate: TrackReorderDropDelegate(
                                        targetItem: item,
                                        items: $viewModel.items,
                                        draggedItem: $draggedItem
                                    )
                                )
                                .contextMenu {
                                    Button("Открыть в браузере") {
                                        openInBrowser(item.url)
                                    }
                                    Button("Переместить в начало") {
                                        moveToTop(item)
                                    }
                                    Divider()
                                    Button("Удалить из списка", role: .destructive) {
                                        removeItem(item)
                                    }
                                }
                            }
                        }
                    }
                    .frame(maxHeight: .infinity)
                }
            }
        }
    }

    private func openInBrowser(_ urlString: String) {
        if let url = URL(string: urlString) {
            NSWorkspace.shared.open(url)
        }
    }

    private func removeItem(_ item: OpenMediaTrackItem) {
        withAnimation(.easeInOut(duration: 0.15)) {
            viewModel.items.removeAll { $0.id == item.id }
        }
    }

    private func moveToTop(_ item: OpenMediaTrackItem) {
        guard let idx = viewModel.items.firstIndex(where: { $0.id == item.id }), idx > 0 else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            let moved = viewModel.items.remove(at: idx)
            viewModel.items.insert(moved, at: 0)
        }
    }
}

/// Интерактивный бейдж площадки (YT / SC) фиксированной ширины без смещения соседнего текста
private struct SourceLinkBadgeView: View {
    let source: String
    let action: () -> Void

    @State private var isHovered: Bool = false

    private var baseColor: Color {
        source == "YT" ? .red : .orange
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 2) {
                Text(source)
                    .font(.caption2.bold())
                if isHovered {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 8, weight: .bold))
                }
            }
            .frame(width: 36, height: 18)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(baseColor.opacity(isHovered ? 0.36 : 0.20))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(baseColor.opacity(isHovered ? 0.75 : 0.0), lineWidth: 1)
            )
            .scaleEffect(isHovered ? 1.05 : 1.0)
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
            if hovering {
                NSCursor.pointingHand.push()
            } else {
                NSCursor.pop()
            }
        }
    }
}

/// Компактная заметная кнопка-пилюля для тулбара списка
private struct ToolbarPillButton: View {
    let title: String
    let systemImage: String
    let tint: Color
    let action: () -> Void

    @State private var isHovered: Bool = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.caption2)
                Text(title)
                    .font(.caption2.weight(.medium))
            }
            .foregroundColor(isHovered ? tint : .primary.opacity(0.85))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(isHovered ? tint.opacity(0.16) : Color.secondary.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 5)
                    .stroke(isHovered ? tint.opacity(0.45) : Color.secondary.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.12), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
            if hovering {
                NSCursor.pointingHand.push()
            } else {
                NSCursor.pop()
            }
        }
    }
}

/// Делегат плавного перетаскивания строк в списке треков
private struct TrackReorderDropDelegate: DropDelegate {
    let targetItem: OpenMediaTrackItem
    @Binding var items: [OpenMediaTrackItem]
    @Binding var draggedItem: OpenMediaTrackItem?
    func dropEntered(info _: DropInfo) {
        guard let dragged = draggedItem,
              dragged.id != targetItem.id,
              let fromIndex = items.firstIndex(where: { $0.id == dragged.id }),
              let toIndex = items.firstIndex(where: { $0.id == targetItem.id })
        else {
            return
        }
        withAnimation(.easeInOut(duration: 0.15)) {
            items.move(
                fromOffsets: IndexSet(integer: fromIndex),
                toOffset: toIndex > fromIndex ? toIndex + 1 : toIndex
            )
        }
    }

    func performDrop(info _: DropInfo) -> Bool {
        draggedItem = nil
        return true
    }

    func dropUpdated(info _: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }
}
