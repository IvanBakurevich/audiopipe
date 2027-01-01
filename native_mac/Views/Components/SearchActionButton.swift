import SwiftUI

/// --- КОМПОНЕНТ: СТАНДАРТНАЯ КНОПКА ПОИСКА («НАЙТИ») ---
struct SearchActionButton: View {
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Найти", systemImage: "magnifyingglass")
        }
        .nativeButtonHover()
        .fixedSize()
        .disabled(isDisabled)
    }
}
