import SwiftUI

/// --- ОБЩИЕ КОНСТАНТЫ СТИЛЯ ---
enum StyleConfig {
    static let brandPurple = Color(red: 0.23, green: 0.05, blue: 0.64)
    static let brandMagenta = Color(red: 0.90, green: 0.05, blue: 0.48)

    static let brandGradient = LinearGradient(
        colors: [brandPurple, brandMagenta],
        startPoint: .leading,
        endPoint: .trailing
    )

    struct BrandProminentButtonStyle: ButtonStyle {
        @Environment(\.isEnabled) private var isEnabled

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .font(.headline)
                .foregroundColor(.white.opacity(isEnabled ? 1.0 : 0.5))
                .padding(.vertical, 8)
                .padding(.horizontal, 16)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(
                            isEnabled
                                ? AnyShapeStyle(StyleConfig.brandGradient)
                                : AnyShapeStyle(Color.gray.opacity(0.25))
                        )
                )
                .opacity(configuration.isPressed ? 0.85 : 1.0)
                .scaleEffect(configuration.isPressed ? 0.99 : 1.0)
                .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
        }
    }
}
