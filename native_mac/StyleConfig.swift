import AppKit
import SwiftUI

/// --- КОНФИГУРАЦИЯ СТИЛЕЙ ПРИЛОЖЕНИЯ ---
enum StyleConfig {
    /// Фирменный градиент бренда (фиолетовый -> малиново-розовый)
    static let brandGradient = LinearGradient(
        colors: [
            Color(red: 0.45, green: 0.24, blue: 0.92),
            Color(red: 0.88, green: 0.16, blue: 0.56),
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    /// Главная акцентная кнопка («Скачать выбранные») — мягкое свечение и блик без смещения геометрии
    struct BrandProminentButtonStyle: ButtonStyle {
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered: Bool = false

        func makeBody(configuration: Configuration) -> some View {
            let activeHover = isEnabled && isHovered
            let activePress = isEnabled && configuration.isPressed

            configuration.label
                .font(.headline)
                .foregroundColor(isEnabled ? .white : .secondary)
                .padding(.vertical, 9)
                .padding(.horizontal, 16)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(isEnabled
                                ? AnyShapeStyle(brandGradient)
                                : AnyShapeStyle(Color.gray.opacity(0.25)))

                        if activeHover && !activePress {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.white.opacity(0.14))
                        }

                        if activePress {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.black.opacity(0.18))
                        }
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.white.opacity(activeHover ? 0.35 : 0.0), lineWidth: 1)
                )
                .shadow(
                    color: activeHover ? Color(red: 0.68, green: 0.20, blue: 0.74).opacity(0.45) : .clear,
                    radius: activeHover ? 8 : 0,
                    y: activeHover ? 2 : 0
                )
                .animation(.easeOut(duration: 0.14), value: activeHover)
                .animation(.easeOut(duration: 0.08), value: activePress)
                .onHover { hovering in
                    isHovered = hovering
                    if hovering && isEnabled {
                        NSCursor.pointingHand.push()
                    } else {
                        NSCursor.pop()
                    }
                }
        }
    }

    /// Мягкая подсветка при наведении для стандартных кнопок macOS без изменения размера и шрифта
    struct NativeButtonHoverModifier: ViewModifier {
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false

        func body(content: Content) -> some View {
            let active = isEnabled && isHovered
            content
                .brightness(active ? 0.16 : 0.0)
                .animation(.easeOut(duration: 0.12), value: active)
                .onHover { hovering in
                    isHovered = hovering
                }
        }
    }
}

extension View {
    func nativeButtonHover() -> some View {
        modifier(StyleConfig.NativeButtonHoverModifier())
    }
}
