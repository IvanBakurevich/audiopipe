import SwiftUI

/// --- КОМПОНЕНТ: КНОПКА (?) С ПРИМЕРАМИ ПОДДЕРЖИВАЕМЫХ ССЫЛОК И РЕЖИМОВ ---
struct OpenMediaUrlResolveModesHelpPopoverButton: View {
    var body: some View {
        HelpPopoverButton(helpText: "Показать форматы ссылок и доступные режимы загрузки") {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Поддерживаемые ссылки и режимы")
                        .font(.headline)
                    Text("Список доступных режимов справа подбирается автоматически по структуре ссылки.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Divider()

                // Секция YouTube
                VStack(alignment: .leading, spacing: 6) {
                    Text("YouTube")
                        .font(.caption.bold())
                        .foregroundStyle(.primary)

                    exampleRow(
                        title: "Трек → Только трек, Джем по треку (25 / 50)",
                        url: "https://www.youtube.com/watch?v=..."
                    )
                    exampleRow(
                        title: "Плейлист → Весь плейлист",
                        url: "https://youtube.com..."
                    )
                    exampleRow(
                        title: "Трек в плейлисте → Весь плейлист, Только трек, Джем по треку",
                        url: "https://youtube.com..."
                    )
                    exampleRow(
                        title: "Трек в Джеме → Джем из ссылки (25/50), новый Джем по треку (25/50), Только трек",
                        url: "https://youtube.com..."
                    )
                }

                Divider()

                // Секция SoundCloud
                VStack(alignment: .leading, spacing: 6) {
                    Text("SoundCloud")
                        .font(.caption.bold())
                        .foregroundStyle(.primary)

                    exampleRow(
                        title: "Одиночный трек → Только трек",
                        url: "https://soundcloud.com"
                    )
                    exampleRow(
                        title: "Альбом или сет → Весь плейлист",
                        url: "https://soundcloud.com"
                    )
                    exampleRow(
                        title: "Трек внутри альбома → Только трек, Весь плейлист",
                        url: "https://soundcloud.com"
                    )
                }
            }
            .padding(14)
            .frame(width: 490)
        }
    }

    private func exampleRow(title: String, url: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(verbatim: url)
                .font(.caption2.monospaced())
                .foregroundStyle(.primary)
                .textSelection(.enabled)
        }
    }
}
