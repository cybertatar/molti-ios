import SwiftUI
import UXTrainerCore
import WidgetKit

// MARK: - Shared Timeline Entry & Provider

struct UXTrainerWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct UXTrainerWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> UXTrainerWidgetEntry {
        UXTrainerWidgetEntry(date: .now, snapshot: Self.previewSnapshot())
    }

    func getSnapshot(in context: Context, completion: @escaping (UXTrainerWidgetEntry) -> Void) {
        let snapshot = context.isPreview ? Self.previewSnapshot() : WidgetSnapshot.loadShared()
        completion(UXTrainerWidgetEntry(date: .now, snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<UXTrainerWidgetEntry>) -> Void) {
        let now = Date.now
        let entry = UXTrainerWidgetEntry(date: now, snapshot: WidgetSnapshot.loadShared())
        let nextHour = Calendar.current.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
        let tomorrowStart = Calendar.current.startOfDay(for: Calendar.current.date(byAdding: .day, value: 1, to: now) ?? nextHour)
        let nextRefresh = min(nextHour, tomorrowStart)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private static func previewSnapshot() -> WidgetSnapshot {
        let today = DateKey.string()
        var history: [String: DayActivity] = [:]
        for offset in [0, -1, -2, -3, -5, -6, -8, -9, -12, -14] {
            let key = DateKey.addDays(today, offset)
            history[key] = DayActivity(date: key, answers: 6, correct: 5, active: true, frozen: false)
        }
        let frozenKey = DateKey.addDays(today, -4)
        history[frozenKey] = DayActivity(date: frozenKey, answers: 0, correct: 0, active: false, frozen: true)

        let lang = AppLanguage.system.resolvedCode
        return WidgetSnapshot(
            streakDays: 7,
            bestStreak: 14,
            freezesAvailable: 1,
            dailyAnswered: 3,
            dailyGoal: 5,
            dueReviews: 2,
            readLessonsCount: 24,
            totalLessonsCount: 174,
            nextLessonTitle: lang == "en" ? "Fitts's Law" : "Закон Фиттса",
            dailyHistory: history,
            languageCode: lang
        )
    }
}

// MARK: - Shared Widget Palette & Helpers

private enum WidgetPalette {
    static let accent = Color(red: 0.23, green: 0.51, blue: 0.96)
    static let success = Color(red: 0.16, green: 0.72, blue: 0.44)
    static let amber = Color(red: 0.96, green: 0.60, blue: 0.10)
    static let ice = Color(red: 0.26, green: 0.72, blue: 0.96)

    static func pluralRu(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
        let absN = abs(n)
        let mod100 = absN % 100
        if mod100 >= 11 && mod100 <= 14 { return many }
        switch absN % 10 {
        case 1: return one
        case 2, 3, 4: return few
        default: return many
        }
    }

    static func monthTitle(for date: Date, lang: String) -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: lang == "en" ? "en_US" : "ru_RU")
        fmt.dateFormat = "LLLL yyyy"
        let raw = fmt.string(from: date)
        return raw.prefix(1).uppercased() + raw.dropFirst()
    }

    static func streakSubtitle(_ days: Int, lang: String) -> String {
        if lang == "en" {
            return days == 1 ? "day streak" : "day streak"
        }
        return "\(pluralRu(days, "день", "дня", "дней")) подряд"
    }

    static func daysLabel(_ n: Int, lang: String) -> String {
        if lang == "en" {
            return "\(n) \(n == 1 ? "day" : "days")"
        }
        return "\(n) \(pluralRu(n, "день", "дня", "дней"))"
    }
}

// MARK: - 1. Small / Medium / Lock Screen Streak Widget

struct KeglStreakWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: UXTrainerWidgetEntry

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                smallView
            case .systemMedium:
                mediumView
            case .accessoryCircular:
                circularLockScreenView
            case .accessoryRectangular:
                rectangularLockScreenView
            default:
                smallView
            }
        }
        .widgetURL(URL(string: "uxtrainer://daily"))
        .containerBackground(for: .widget) {
            if renderingMode == .accented {
                Color.clear
            } else {
                ZStack {
                    Color(.systemBackground)
                    RadialGradient(
                        colors: [WidgetPalette.accent.opacity(0.14), .clear],
                        center: .topLeading,
                        startRadius: 4,
                        endRadius: 150
                    )
                }
            }
        }
    }

    private var smallView: some View {
        let s = entry.snapshot
        let lang = s.languageCode
        let isEn = lang == "en"
        let ratio = min(1.0, Double(s.dailyAnswered) / Double(max(1, s.dailyGoal)))
        let goalDone = s.dailyAnswered >= s.dailyGoal

        return VStack(alignment: .leading, spacing: 0) {
            // Top: Kegle + Freeze pill
            HStack(alignment: .top) {
                Image("KeglMint")
                    .interpolation(.none)
                    .resizable()
                    .widgetAccentedRenderingMode(.desaturated)
                    .scaledToFit()
                    .frame(width: 36, height: 36)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                Spacer()

                if s.freezesAvailable > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: "snowflake")
                            .font(.system(size: 10, weight: .bold))
                        Text("\(s.freezesAvailable)")
                            .font(.caption2.weight(.bold).monospacedDigit())
                    }
                    .foregroundStyle(WidgetPalette.ice)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(WidgetPalette.ice.opacity(0.14), in: Capsule())
                }
            }

            Spacer(minLength: 4)

            // Center hero: Big streak number
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("\(s.streakDays)")
                    .font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.primary)
                Image(systemName: "flame.fill")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(s.streakDays > 0 ? WidgetPalette.amber : .secondary)
                    .widgetAccentable()
            }

            Text(WidgetPalette.streakSubtitle(s.streakDays, lang: lang))
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)

            Spacer(minLength: 8)

            // Bottom: Daily goal progress
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 4) {
                    if goalDone {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(WidgetPalette.success)
                        Text(isEn ? "Goal met" : "Цель закрыта")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(WidgetPalette.success)
                    } else {
                        Text(isEn ? "Today \(s.dailyAnswered)/\(s.dailyGoal)" : "Сегодня \(s.dailyAnswered)/\(s.dailyGoal)")
                            .font(.caption2.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.primary.opacity(0.10))
                        Capsule()
                            .fill(goalDone ? WidgetPalette.success : WidgetPalette.accent)
                            .frame(width: max(ratio > 0 ? 6 : 0, geo.size.width * ratio))
                            .widgetAccentable()
                    }
                }
                .frame(height: 5)
            }
        }
    }

    private var mediumView: some View {
        let s = entry.snapshot
        let lang = s.languageCode
        let isEn = lang == "en"
        let today = DateKey.string(from: entry.date)
        let week = CalendarEngine.currentWeek(today: today, history: s.dailyHistory, lang: lang)
        let goalDone = s.dailyAnswered >= s.dailyGoal

        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Image("KeglMint")
                    .interpolation(.none)
                    .resizable()
                    .widgetAccentedRenderingMode(.desaturated)
                    .scaledToFit()
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Spacer(minLength: 0)

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(s.streakDays)")
                        .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                    Image(systemName: "flame.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(s.streakDays > 0 ? WidgetPalette.amber : .secondary)
                        .widgetAccentable()
                }

                Text(WidgetPalette.streakSubtitle(s.streakDays, lang: lang))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 92, alignment: .leading)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(goalDone
                         ? (isEn ? "Goal met" : "Цель закрыта")
                         : (isEn ? "Today \(s.dailyAnswered)/\(s.dailyGoal)" : "Сегодня \(s.dailyAnswered)/\(s.dailyGoal)"))
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(goalDone ? WidgetPalette.success : WidgetPalette.accent)
                        .widgetAccentable()
                    Spacer()
                    if s.freezesAvailable > 0 {
                        Label("\(s.freezesAvailable)", systemImage: "snowflake")
                            .font(.caption2.weight(.semibold).monospacedDigit())
                            .foregroundStyle(WidgetPalette.ice)
                    }
                }

                // 7-day circular week strip
                HStack(spacing: 0) {
                    ForEach(week) { slot in
                        VStack(spacing: 4) {
                            ZStack {
                                if slot.active {
                                    Circle()
                                        .fill(WidgetPalette.accent)
                                        .widgetAccentable()
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundStyle(.white)
                                } else if slot.frozen {
                                    Circle()
                                        .fill(WidgetPalette.ice.opacity(0.20))
                                    Image(systemName: "snowflake")
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundStyle(WidgetPalette.ice)
                                } else if slot.isToday {
                                    Circle()
                                        .strokeBorder(WidgetPalette.accent, lineWidth: 1.5)
                                } else {
                                    Circle()
                                        .fill(Color.primary.opacity(slot.isFuture ? 0.04 : 0.08))
                                }
                            }
                            .frame(width: 22, height: 22)

                            Text(slot.shortLabel)
                                .font(.system(size: 9, weight: slot.isToday ? .bold : .medium))
                                .foregroundStyle(slot.isToday ? .primary : .secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                Spacer(minLength: 0)

                Text(s.nextLessonTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
        }
    }

    private var circularLockScreenView: some View {
        let s = entry.snapshot
        let ratio = min(1.0, Double(s.dailyAnswered) / Double(max(1, s.dailyGoal)))
        return Gauge(value: ratio) {
            Image(systemName: "flame.fill")
        } currentValueLabel: {
            Text("\(s.streakDays)")
                .font(.caption.weight(.bold).monospacedDigit())
        }
        .gaugeStyle(.accessoryCircular)
    }

    private var rectangularLockScreenView: some View {
        let s = entry.snapshot
        let isEn = s.languageCode == "en"
        return VStack(alignment: .leading, spacing: 2) {
            Label(isEn ? "Streak: \(s.streakDays)d" : "Стрик: \(s.streakDays) дн.", systemImage: "flame.fill")
                .font(.caption.weight(.bold))
                .widgetAccentable()
            Text(isEn ? "Today: \(s.dailyAnswered)/\(s.dailyGoal) Qs" : "Сегодня: \(s.dailyAnswered)/\(s.dailyGoal) вопр.")
                .font(.caption2)
            Text(s.nextLessonTitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}

// MARK: - 2. Large Monthly Activity Calendar Widget

struct ActivityCalendarWidgetView: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: UXTrainerWidgetEntry

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        let s = entry.snapshot
        let lang = s.languageCode
        let isEn = lang == "en"
        let todayKey = DateKey.string(from: entry.date)
        let ym = CalendarEngine.monthKey(of: todayKey)
        let weeks = CalendarEngine.monthGrid(ym)
        let monthDays = CalendarEngine.daysInMonth(ym).compactMap { s.dailyHistory[$0] }
        let monthActiveCount = monthDays.filter(\.active).count
        let goalDone = s.dailyAnswered >= s.dailyGoal

        VStack(alignment: .leading, spacing: 10) {
            // Header: Month title + streak & freeze pills
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(WidgetPalette.monthTitle(for: entry.date, lang: lang))
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.primary)
                    Text(isEn ? "UX Trainer" : "UX-тренажёр")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                HStack(spacing: 6) {
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill")
                            .font(.caption2.weight(.bold))
                        Text("\(s.streakDays)")
                            .font(.caption.weight(.bold).monospacedDigit())
                    }
                    .foregroundStyle(s.streakDays > 0 ? WidgetPalette.amber : .secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(WidgetPalette.amber.opacity(0.14), in: Capsule())
                    .widgetAccentable()

                    if s.freezesAvailable > 0 {
                        HStack(spacing: 3) {
                            Image(systemName: "snowflake")
                                .font(.caption2.weight(.bold))
                            Text("\(s.freezesAvailable)")
                                .font(.caption.weight(.bold).monospacedDigit())
                        }
                        .foregroundStyle(WidgetPalette.ice)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(WidgetPalette.ice.opacity(0.14), in: Capsule())
                    }
                }
            }

            // Weekday header
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(CalendarEngine.weekdayLabels(lang: lang), id: \.self) { label in
                    Text(label)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            // Monthly circular grid
            VStack(spacing: weeks.count >= 6 ? 4 : 7) {
                ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                    LazyVGrid(columns: columns, spacing: 4) {
                        ForEach(0..<7, id: \.self) { col in
                            if let dayKey = week[col] {
                                dayCell(
                                    dayKey: dayKey,
                                    todayKey: todayKey,
                                    activity: s.dailyHistory[dayKey],
                                    compact: weeks.count >= 6
                                )
                            } else {
                                Color.clear
                                    .frame(height: weeks.count >= 6 ? 28 : 32)
                            }
                        }
                    }
                }
            }

            Spacer(minLength: 0)

            Divider()
                .opacity(0.5)

            // Footer summary bar
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(isEn ? "This month" : "В этом месяце")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text(WidgetPalette.daysLabel(monthActiveCount, lang: lang))
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(.primary)
                }

                Spacer()

                VStack(alignment: .leading, spacing: 1) {
                    Text(isEn ? "Today" : "Сегодня")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text(goalDone ? (isEn ? "Done ✓" : "Закрыто ✓") : "\(s.dailyAnswered)/\(s.dailyGoal)")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(goalDone ? WidgetPalette.success : WidgetPalette.accent)
                        .widgetAccentable()
                }

                Spacer()

                VStack(alignment: .leading, spacing: 1) {
                    Text(isEn ? "Best" : "Рекорд")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                    let best = max(s.bestStreak, s.streakDays)
                    Text(WidgetPalette.daysLabel(best, lang: lang))
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(.primary)
                }

                Image("KeglMint")
                    .interpolation(.none)
                    .resizable()
                    .widgetAccentedRenderingMode(.desaturated)
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
        }
        .widgetURL(URL(string: "uxtrainer://calendar"))
        .containerBackground(for: .widget) {
            if renderingMode == .accented {
                Color.clear
            } else {
                ZStack {
                    Color(.systemBackground)
                    RadialGradient(
                        colors: [WidgetPalette.accent.opacity(0.10), .clear],
                        center: .topTrailing,
                        startRadius: 8,
                        endRadius: 240
                    )
                }
            }
        }
    }

    private func dayCell(
        dayKey: String,
        todayKey: String,
        activity: DayActivity?,
        compact: Bool
    ) -> some View {
        let dayNum = Int(dayKey.suffix(2)) ?? 0
        let isToday = dayKey == todayKey
        let isFuture = dayKey > todayKey
        let isActive = activity?.active == true
        let isFrozen = activity?.frozen == true
        let diameter: CGFloat = compact ? 28 : 31

        return ZStack {
            if isActive {
                Circle()
                    .fill(WidgetPalette.accent)
                    .widgetAccentable()
                if isToday {
                    Circle()
                        .strokeBorder(Color.white.opacity(0.65), lineWidth: 1.5)
                        .padding(1.5)
                }
            } else if isFrozen {
                Circle()
                    .fill(WidgetPalette.ice.opacity(0.18))
                Circle()
                    .strokeBorder(WidgetPalette.ice.opacity(0.75), lineWidth: 1.2)
            } else if isToday {
                Circle()
                    .fill(WidgetPalette.accent.opacity(0.12))
                Circle()
                    .strokeBorder(WidgetPalette.accent, lineWidth: 1.6)
                    .widgetAccentable()
            } else if !isFuture {
                Circle()
                    .fill(Color.primary.opacity(0.05))
            }

            Text("\(dayNum)")
                .font(.system(size: compact ? 11 : 12, weight: (isActive || isToday || isFrozen) ? .bold : .medium).monospacedDigit())
                .foregroundStyle(
                    isActive ? Color.white
                    : isFrozen ? WidgetPalette.ice
                    : isToday ? WidgetPalette.accent
                    : isFuture ? Color.secondary.opacity(0.45)
                    : Color.secondary
                )
        }
        .frame(width: diameter, height: diameter)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Widget Bundle & Configurations

@main
struct UXTrainerWidgetBundle: WidgetBundle {
    var body: some Widget {
        KeglStreakWidget()
        ActivityCalendarWidget()
    }
}

struct KeglStreakWidget: Widget {
    let kind: String = "design.tyncherov.uxtrainer.widget.kegl"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: UXTrainerWidgetProvider()) { entry in
            KeglStreakWidgetView(entry: entry)
        }
        .configurationDisplayName(AppLanguage.system.resolvedCode == "en" ? "Streak & Kegle" : "Стрик и Кегль")
        .description(AppLanguage.system.resolvedCode == "en"
            ? "Your streak, freezes, and daily goal progress."
            : "Твой стрик, заморозки и прогресс цели на день.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryCircular,
            .accessoryRectangular,
        ])
    }
}

struct ActivityCalendarWidget: Widget {
    let kind: String = "design.tyncherov.uxtrainer.widget.calendar"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: UXTrainerWidgetProvider()) { entry in
            ActivityCalendarWidgetView(entry: entry)
        }
        .configurationDisplayName(AppLanguage.system.resolvedCode == "en" ? "Activity Calendar" : "Календарь активности")
        .description(AppLanguage.system.resolvedCode == "en"
            ? "Monthly practice calendar, streak, and best record right on your Home Screen."
            : "Календарь занятий за месяц, стрик и рекорд прямо на экране «Домой».")
        .supportedFamilies([.systemLarge])
    }
}
