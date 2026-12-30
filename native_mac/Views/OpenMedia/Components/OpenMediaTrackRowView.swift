import AppKit
import SwiftUI

/// --- КОМПОНЕНТ: ОТДЕЛЬНАЯ СТРОКА ТРЕКА В ТАБЛИЦЕ ВЫБОРА ---
struct OpenMediaTrackRowView: View {
    let item: OpenMediaTrackItem
    let isDragged: Bool
    let onToggleSelection: () -> Void
    let onOpenInBrowser: () -> Void
    let onMoveToTop: () -> Void
    let onRemove: () -> Void

    @State private var isRowHovered: Bool = false

    var body: some View {
        HStack(spacing: 8) {
            // Ручка перетаскивания
            Image(systemName: "line.3.horizontal")
                .font(.caption2)
                .foregroundColor(.secondary.opacity(isRowHovered ? 0.9 : 0.5))

            // Чекбокс
            Toggle("", isOn: Binding(
                get: { item.isSelected },
                set: { _ in onToggleSelection() }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()

            // Интерактивный бейдж площадки (YT / SC) — открывает оригинал в браузере
            SourceLinkBadgeView(source: item.source, action: onOpenInBrowser)

            // Центральная часть строки
            Text(item.title)
                .font(.caption)
                .foregroundColor(item.isSelected ? .primary : .secondary)
                .lineLimit(1)

            Spacer(minLength: 8)

            Text(item.channel)
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .frame(maxWidth: 145, alignment: .trailing)

            Text(item.duration)
                .font(.caption2.monospacedDigit())
                .foregroundColor(.secondary)
                .frame(width: 44, alignment: .trailing)

            // Кнопка «Ещё» (•••) в стиле Apple Music — дублирует контекстное меню правого клика
            Menu {
                Button("Открыть в браузере", action: onOpenInBrowser)
                Button("Переместить в начало", action: onMoveToTop)
                Divider()
                Button("Удалить из списка", role: .destructive, action: onRemove)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.caption)
                    .foregroundColor(isRowHovered ? .primary : .secondary.opacity(0.45))
                    .frame(width: 20, height: 18)
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .frame(width: 20)
            .help("Действия с треком")
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 5)
                .fill(isRowHovered
                    ? Color.primary.opacity(0.07)
                    : Color(NSColor.controlBackgroundColor))
        )
        .contentShape(Rectangle())
        .onTapGesture {
            onToggleSelection()
        }
        .opacity(isDragged ? 0.5 : (item.isSelected ? 1.0 : 0.48))
        .animation(.easeOut(duration: 0.12), value: isRowHovered)
        .onHover { hovering in
            isRowHovered = hovering
        }
        .contextMenu {
            Button("Открыть в браузере", action: onOpenInBrowser)
            Button("Переместить в начало", action: onMoveToTop)
            Divider()
            Button("Удалить из списка", role: .destructive, action: onRemove)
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
