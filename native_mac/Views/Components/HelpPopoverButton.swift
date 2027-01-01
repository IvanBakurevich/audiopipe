import SwiftUI

/// --- КОМПОНЕНТ: КНОПКА (?) С ВСПЛЫВАЮЩЕЙ СПРАВКОЙ (POPOVER) ---
struct HelpPopoverButton<PopoverContent: View>: View {
    let helpText: String
    var arrowEdge: Edge = .bottom
    @ViewBuilder let content: () -> PopoverContent

    @State private var isPresented: Bool = false

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            Image(systemName: "questionmark.circle")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .buttonStyle(.borderless)
        .help(helpText)
        .popover(isPresented: $isPresented, arrowEdge: arrowEdge) {
            content()
        }
    }
}
