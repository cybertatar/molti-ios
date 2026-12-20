import Foundation

public struct WeekDaySlot: Sendable, Identifiable, Equatable {
    public var id: String { date }
    public let date: String
    public let shortLabel: String
    public let active: Bool
    public let frozen: Bool
    public let isToday: Bool
    public let isFuture: Bool
}

public struct MonthSummary: Sendable, Equatable {
    public let activeDays: Int
    public let answers: Int
    public let accuracy: Double?
}

public enum CalendarEngine {
    public static let weekdayLabels = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
    public static let weekdayLabelsEn = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

    public static func weekdayLabels(lang: String) -> [String] {
        lang == "en" ? weekdayLabelsEn : weekdayLabels
    }

    /// Monday = 0 ... Sunday = 6
    public static func weekdayIndex(_ key: String, calendar: Calendar = .current) -> Int {
        guard let date = DateKey.date(from: key, calendar: calendar) else { return 0 }
        let wd = calendar.component(.weekday, from: date) // Sunday = 1 ... Saturday = 7
        return (wd + 5) % 7
    }

    public static func monthKey(of dateKey: String) -> String {
        String(dateKey.prefix(7))
    }

    public static func addMonths(_ ym: String, _ delta: Int) -> String {
        let parts = ym.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 2 else { return ym }
        let total = parts[0] * 12 + (parts[1] - 1) + delta
        let year = total / 12
        let month = (total % 12) + 1
        return String(format: "%04d-%02d", year, month)
    }

    public static func daysInMonth(_ ym: String) -> [String] {
        var out: [String] = []
        var cursor = "\(ym)-01"
        while monthKey(of: cursor) == ym {
            out.append(cursor)
            cursor = DateKey.addDays(cursor, 1)
        }
        return out
    }

    /// Weeks starting Monday; adjacent-month padding cells are nil.
    public static func monthGrid(_ ym: String) -> [[String?]] {
        let days = daysInMonth(ym)
        guard let first = days.first else { return [] }
        var cells: [String?] = Array(repeating: nil, count: weekdayIndex(first)) + days.map { Optional($0) }
        while cells.count % 7 != 0 {
            cells.append(nil)
        }
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<($0 + 7)]) }
    }

    /// 0 = empty, 1 = partial, 2..4 = active day with intensity by answer count.
    public static func dayLevel(_ day: DayActivity?) -> Int {
        guard let day else { return 0 }
        if !day.active {
            return day.answers > 0 ? 1 : 0
        }
        if day.answers >= 20 { return 4 }
        if day.answers >= 10 { return 3 }
        return 2
    }

    public static func summarize(_ days: [DayActivity]) -> MonthSummary {
        let answers = days.reduce(0) { $0 + $1.answers }
        let correct = days.reduce(0) { $0 + $1.correct }
        let activeDays = days.filter(\.active).count
        return MonthSummary(
            activeDays: activeDays,
            answers: answers,
            accuracy: answers > 0 ? Double(correct) / Double(answers) : nil
        )
    }

    /// Current Monday..Sunday week strip for the Home screen.
    public static func currentWeek(
        today: String,
        history: [String: DayActivity],
        lang: String = "ru"
    ) -> [WeekDaySlot] {
        let labels = weekdayLabels(lang: lang)
        let offset = weekdayIndex(today)
        let monday = DateKey.addDays(today, -offset)
        return (0..<7).map { i in
            let d = DateKey.addDays(monday, i)
            let act = history[d]
            return WeekDaySlot(
                date: d,
                shortLabel: labels[i],
                active: act?.active == true,
                frozen: act?.frozen == true,
                isToday: d == today,
                isFuture: d > today
            )
        }
    }

    /// Columns of 7 days (Mon..Sun) for the year heatmap; future days are nil.
    public static func yearWeeks(today: String, weeks: Int = 26) -> [[String?]] {
        let lastMonday = DateKey.addDays(today, -weekdayIndex(today))
        return (0..<weeks).map { w in
            let monday = DateKey.addDays(lastMonday, -7 * (weeks - 1 - w))
            return (0..<7).map { i in
                let d = DateKey.addDays(monday, i)
                return d > today ? nil : d
            }
        }
    }
}
