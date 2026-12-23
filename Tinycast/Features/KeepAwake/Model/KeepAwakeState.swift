import Foundation

/// How long the Mac is being kept awake, and how the launcher and HUD say so.
enum KeepAwakeState: Equatable, Sendable {
    case indefinite
    case until(Date)

    /// Names the day once the end is not today, where a bare time would read as already past.
    func title(now: Date, calendar: Calendar = .current, locale: Locale = .current) -> String {
        switch self {
        case .indefinite:
            return String(localized: "Caffeinated")
        case .until(let end):
            var style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
                .hour().minute()
            if !calendar.isDate(end, inSameDayAs: now) { style = style.weekday(.abbreviated) }
            return String(localized: "Caffeinated until \(end.formatted(style))")
        }
    }
}

/// Caffeinate For's two fields, as typed.
enum KeepAwakeDuration {
    static let hoursField = "hours"
    static let minutesField = "minutes"
    /// A year; a longer entry is a slip, and an unbounded one would overflow `Duration`.
    private static let limit: TimeInterval = 366 * 24 * 3600

    /// Nil until the fields add up to some time, so an empty or misread one never starts a timer.
    static func seconds(from values: [String: String]) -> TimeInterval? {
        guard let hours = number(values[hoursField]), let minutes = number(values[minutesField])
        else { return nil }
        let total = hours * 3600 + minutes * 60
        return total >= 1 && total <= limit ? total : nil
    }

    private static func number(_ text: String?) -> Double? {
        let typed = (text ?? "").trimmingCharacters(in: .whitespaces)
        guard !typed.isEmpty else { return 0 }
        guard let value = Double(typed.replacing(",", with: ".")), value.isFinite, value >= 0
        else { return nil }
        return value
    }
}
