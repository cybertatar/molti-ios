import SwiftUI
import UXTrainerCore

struct CalendarView: View {
    @Environment(AppState.self) private var appState
    @State private var displayedMonth: String = CalendarEngine.monthKey(of: DateKey.string())
    @State private var selectedDate: String? = nil

    private let monthNamesEn = [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December",
    ]
    private let monthNames = [
        "Январь", "Февраль", "Март", "Апрель", "Май", "Июнь",
        "Июль", "Август", "Сентябрь", "Октябрь", "Ноябрь", "Декабрь",
    ]
    private let monthGenitive = [
        "января", "февраля", "марта", "апреля", "мая", "июня",
        "июля", "августа", "сентября", "октября", "ноября", "декабря",
    ]

    var body: some View {
        ZStack {
            AmbientBackdrop()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    streakTiles
                    freezeCard
                    monthCard
                    yearHeatmapSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
            .dynamicIslandKeglOverscroll()
        }
        .navigationTitle(appState.tr("Стрик и календарь", "Streak & Calendar"))
        .navigationBarTitleDisplayMode(.large)
    }

    // MARK: - Top 3 Tiles

    private var streakTiles: some View {
        let current = appState.progress.streak.current
        let best = appState.progress.streak.best
        let activeDays = appState.totalActiveDays

        return HStack(spacing: 10) {
            metricTile(
                value: "\(current)",
                label: appState.isEn ? "day streak" : "\(pluralRu(current, "день", "дня", "дней")) подряд",
                accent: BrandPalette.amber
            )
            metricTile(
                value: "\(best)",
                label: appState.tr("рекорд стрика", "best streak"),
                accent: .primary
            )
            metricTile(
                value: "\(activeDays)",
                label: appState.isEn ? "active days" : "\(pluralRu(activeDays, "день", "дня", "дней")) занятий",
                accent: BrandPalette.mint
            )
        }
    }

    private func metricTile(value: String, label: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(AppFont.metric.monospacedDigit())
                .foregroundStyle(accent)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .surfaceCard(cornerRadius: 18)
    }

    // MARK: - Freeze Card

    private var freezeCard: some View {
        let freezes = appState.progress.streak.freezesAvailable
        return HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(BrandPalette.ice.opacity(0.14))
                    .frame(width: 44, height: 44)
                Image(systemName: "snowflake")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(BrandPalette.ice)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(appState.tr("Заморозки: \(freezes) из 3", "Freezes: \(freezes) of 3"))
                    .font(AppFont.cardTitle)
                Text(appState.tr(
                    "Спасают стрик при пропуске дня. +1 за каждые 7 дней подряд.",
                    "Protect your streak on a missed day. Earn +1 every 7 days in a row."
                ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .surfaceCard(cornerRadius: 20)
    }

    // MARK: - Month Calendar Card

    private var monthCard: some View {
        let today = appState.todayKey
        let thisMonth = CalendarEngine.monthKey(of: today)
        let weeks = CalendarEngine.monthGrid(displayedMonth)
        let monthDays = CalendarEngine.daysInMonth(displayedMonth)
            .compactMap { appState.progress.dailyHistory[$0] }
        let summary = CalendarEngine.summarize(monthDays)

        return VStack(alignment: .leading, spacing: 14) {
            // Month header with prev/next
            HStack {
                Button {
                    Haptics.select()
                    displayedMonth = CalendarEngine.addMonths(displayedMonth, -1)
                    selectedDate = nil
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .accessibilityLabel(appState.tr("Предыдущий месяц", "Previous month"))

                Spacer()

                Text(formattedMonthTitle(displayedMonth))
                    .font(AppFont.cardTitle)

                Spacer()

                Button {
                    guard displayedMonth < thisMonth else { return }
                    Haptics.select()
                    displayedMonth = CalendarEngine.addMonths(displayedMonth, 1)
                    selectedDate = nil
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(displayedMonth < thisMonth ? .secondary : .quaternary)
                .disabled(displayedMonth >= thisMonth)
                .accessibilityLabel(appState.tr("Следующий месяц", "Next month"))
            }

            // Weekday labels
            HStack(spacing: 4) {
                ForEach(CalendarEngine.weekdayLabels(lang: appState.lang), id: \.self) { label in
                    Text(label)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            // Weeks grid
            VStack(spacing: 6) {
                ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                    HStack(spacing: 4) {
                        ForEach(0..<7, id: \.self) { col in
                            if let dateKey = week[col] {
                                dayCell(dateKey: dateKey, today: today)
                            } else {
                                Color.clear.frame(maxWidth: .infinity, minHeight: 38)
                            }
                        }
                    }
                }
            }

            Divider()

            // Selected day details or monthly summary
            if let sel = selectedDate {
                let act = appState.progress.dailyHistory[sel]
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(formattedLongDate(sel))
                            .font(.subheadline.weight(.semibold))
                        if let act, act.answers > 0 {
                            let pct = Int(round(Double(act.correct) / Double(act.answers) * 100))
                            Text(appState.isEn
                                 ? "\(act.answers) \(act.answers == 1 ? "answer" : "answers"), \(pct)% accuracy"
                                 : "\(act.answers) \(pluralRu(act.answers, "ответ", "ответа", "ответов")), точность \(pct)%")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else if act?.frozen == true {
                            Text(appState.tr("День спасён заморозкой", "Day protected by freeze"))
                                .font(.caption)
                                .foregroundStyle(BrandPalette.ice)
                        } else {
                            Text(appState.tr("В этот день занятий не было", "No practice on this day"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Button(appState.tr("Скрыть", "Hide")) {
                        selectedDate = nil
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
            } else {
                HStack {
                    Text(appState.isEn
                         ? "This month: \(summary.activeDays) \(summary.activeDays == 1 ? "day" : "days")"
                         : "За месяц: \(summary.activeDays) \(pluralRu(summary.activeDays, "день", "дня", "дней"))")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                    if let acc = summary.accuracy {
                        Text(appState.isEn
                             ? "\(summary.answers) ans, \(Int(round(acc * 100)))%"
                             : "\(summary.answers) отв., \(Int(round(acc * 100)))%")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    } else {
                        Text(appState.tr("Нажми на день для деталей", "Tap a day for details"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(16)
        .surfaceCard(cornerRadius: 22)
    }

    private func dayCell(dateKey: String, today: String) -> some View {
        let act = appState.progress.dailyHistory[dateKey]
        let level = CalendarEngine.dayLevel(act)
        let isToday = dateKey == today
        let isFuture = dateKey > today
        let isSelected = selectedDate == dateKey
        let dayNum = Int(dateKey.suffix(2)) ?? 1

        return Button {
            guard !isFuture else { return }
            Haptics.select()
            selectedDate = isSelected ? nil : dateKey
        } label: {
            ZStack {
                Circle()
                    .fill(cellCircleBackground(level: level, frozen: act?.frozen == true))
                    .frame(width: 36, height: 36)
                    .overlay {
                        if isSelected {
                            Circle()
                                .strokeBorder(Color.primary, lineWidth: 1.8)
                        } else if isToday {
                            Circle()
                                .strokeBorder(BrandPalette.accent, lineWidth: 1.6)
                        }
                    }

                if act?.frozen == true && level == 0 {
                    Image(systemName: "snowflake")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(BrandPalette.ice)
                } else {
                    Text("\(dayNum)")
                        .font(.footnote.weight(isToday || level >= 2 ? .semibold : .regular).monospacedDigit())
                        .foregroundStyle(cellTextColor(level: level, isFuture: isFuture))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 42)
        }
        .buttonStyle(.plain)
        .disabled(isFuture)
    }

    // MARK: - Year Heatmap

    private var yearHeatmapSection: some View {
        let weeks = CalendarEngine.yearWeeks(today: appState.todayKey, weeks: 26)

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(appState.tr("Активность за полгода", "6-Month Activity"))
                    .font(AppFont.sectionTitle)
                Spacer()
                HStack(spacing: 4) {
                    Text(appState.tr("Меньше", "Less"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    ForEach([0, 1, 2, 3, 4], id: \.self) { lvl in
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(cellBackground(level: lvl, frozen: false, isFuture: false))
                            .frame(width: 10, height: 10)
                    }
                    Text(appState.tr("Больше", "More"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 2)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(Array(weeks.enumerated()), id: \.offset) { _, col in
                        VStack(spacing: 4) {
                            ForEach(0..<7, id: \.self) { row in
                                if let d = col[row] {
                                    let act = appState.progress.dailyHistory[d]
                                    let lvl = CalendarEngine.dayLevel(act)
                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                        .fill(cellBackground(level: lvl, frozen: act?.frozen == true, isFuture: false))
                                        .frame(width: 13, height: 13)
                                } else {
                                    Color.clear.frame(width: 13, height: 13)
                                }
                            }
                        }
                    }
                }
                .padding(14)
            }
            .surfaceCard(cornerRadius: 20)
        }
    }

    // MARK: - Helpers

    private func cellCircleBackground(level: Int, frozen: Bool) -> Color {
        if frozen && level == 0 { return BrandPalette.ice.opacity(0.18) }
        switch level {
        case 1: return BrandPalette.accent.opacity(0.24)
        case 2: return BrandPalette.accent.opacity(0.65)
        case 3: return BrandPalette.accent.opacity(0.84)
        case 4: return BrandPalette.accent
        default: return Color.clear
        }
    }

    private func cellBackground(level: Int, frozen: Bool, isFuture: Bool) -> Color {
        if isFuture { return Color.primary.opacity(0.025) }
        if frozen && level == 0 { return BrandPalette.ice.opacity(0.16) }
        switch level {
        case 1: return BrandPalette.accent.opacity(0.22)
        case 2: return BrandPalette.accent.opacity(0.55)
        case 3: return BrandPalette.accent.opacity(0.78)
        case 4: return BrandPalette.accent
        default: return Color.primary.opacity(0.05)
        }
    }

    private func cellTextColor(level: Int, isFuture: Bool) -> Color {
        if isFuture { return Color.secondary.opacity(0.45) }
        if level >= 3 { return .white }
        return .primary
    }

    private func formattedMonthTitle(_ ym: String) -> String {
        let parts = ym.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 2, parts[1] >= 1, parts[1] <= 12 else { return ym }
        let names = appState.isEn ? monthNamesEn : monthNames
        return "\(names[parts[1] - 1]) \(parts[0])"
    }

    private func formattedLongDate(_ dateKey: String) -> String {
        let parts = dateKey.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, parts[1] >= 1, parts[1] <= 12 else { return dateKey }
        if appState.isEn {
            return "\(monthNamesEn[parts[1] - 1]) \(parts[2])"
        }
        return "\(parts[2]) \(monthGenitive[parts[1] - 1])"
    }
}
