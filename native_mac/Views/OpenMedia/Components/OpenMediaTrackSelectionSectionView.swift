import SwiftUI

/// --- КОМПОНЕНТ: ТАБЛИЦА ВЫБОРА ТРЕКОВ ---
struct OpenMediaTrackSelectionSectionView: View {
    @ObservedObject var viewModel: BaseOpenMediaDownloadViewModel
    let emptyPlaceholderText: String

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
                    viewModel.items[index].isSelected = newValue
                }
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Интерактивный чек-лист найденных треков
            if viewModel.items.isEmpty {
                Text(emptyPlaceholderText)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 4) {
                    // Мини-тулбар таблицы
                    HStack {
                        Button(areAllSelected ? "Снять выделение" : "Выбрать все") {
                            let targetState = !areAllSelected
                            for idx in viewModel.items.indices {
                                viewModel.items[idx].isSelected = targetState
                            }
                        }
                        .buttonStyle(.borderless)
                        .font(.caption2)

                        Spacer()

                        Text("Найдено: \(viewModel.items.count) • Выбрано: \(viewModel.selectedItems.count)")
                            .font(.caption2)
                            .foregroundColor(.secondary)

                        Button("Очистить список") {
                            viewModel.items.removeAll()
                        }
                        .buttonStyle(.borderless)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    }

                    ScrollView {
                        VStack(spacing: 3) {
                            ForEach(viewModel.items) { item in
                                HStack(spacing: 8) {
                                    Toggle("", isOn: selectionBinding(for: item))
                                        .toggleStyle(.checkbox)
                                        .labelsHidden()

                                    Text(item.source)
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(item.source == "YT" ? Color.red.opacity(0.2) : Color.orange.opacity(0.2))
                                        .cornerRadius(4)

                                    Text(item.title)
                                        .font(.caption)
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
                                .padding(.vertical, 2)
                                .background(Color(NSColor.controlBackgroundColor))
                                .cornerRadius(5)
                            }
                        }
                    }
                    .frame(maxHeight: .infinity)
                }
            }
        }
    }
}
