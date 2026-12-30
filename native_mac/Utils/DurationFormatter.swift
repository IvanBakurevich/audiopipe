
import Foundation

/// Утилита парсинга и форматирования длительности аудио/видео
enum DurationFormatter {
    /// Переводит строку формата "MM:SS" или "HH:MM:SS" в секунды
    static func parseSeconds(from raw: String) -> Int {
        let parts = raw.split(separator: ":").compactMap { Int($0) }
        switch parts.count {
        case 2:
            return parts[0] * 60 + parts[1]
        case 3:
            return parts[0] * 3600 + parts[1] * 60 + parts[2]
        default:
            return 0
        }
    }

    /// Форматирует общее число секунд в читаемый вид ("35:56" или "1 ч 14 мин")
    static func format(totalSeconds: Int) -> String? {
        guard totalSeconds > 0 else { return nil }

        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60

        if hours > 0 {
            return "\(hours) ч \(minutes) мин"
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    /// Суммирует массив строковых длительностей и сразу возвращает отформатированную строку
    static func sumFormatted(_ rawDurations: [String]) -> String? {
        let total = rawDurations.reduce(0) { $0 + parseSeconds(from: $1) }
        return format(totalSeconds: total)
    }
}
