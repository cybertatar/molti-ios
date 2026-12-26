import SwiftUI
import UXTrainerCore

struct SearchTabView: View {
    @Environment(AppState.self) private var appState
    @AppStorage("uxtrainer.recent_searches") private var recentRaw: String = ""

    private var suggestions: [String] {
        if appState.progress.profession == .qa {
            if appState.isEn {
                return [
                    "ISTQB",
                    "Bug report",
                    "HTTP",
                    "SQL",
                    "DevTools",
                    "Git",
                    "OWASP",
                    "Playwright",
                ]
            }
            return [
                "ISTQB",
                "Баг-репорт",
                "HTTP",
                "SQL",
                "DevTools",
                "Git",
                "OWASP",
                "Playwright",
            ]
        }
        if appState.isEn {
            return [
                "Fitts's Law",
                "Double Diamond",
                "WCAG",
                "Auto Layout",
                "Heuristics",
                "Dark patterns",
                "JTBD",
                "Liquid Glass",
            ]
        }
        return [
            "Закон Фиттса",
            "Double Diamond",
            "WCAG",
            "Auto Layout",
            "Эвристики",
            "Тёмные паттерны",
            "JTBD",
            "Liquid Glass",
        ]
    }

    private var featuredTrackIds: [(id: String, tint: Color)] {
        if appState.progress.profession == .qa {
            return [
                ("qa-fundamentals", BrandPalette.accent),
                ("qa-test-design", BrandPalette.indigo),
                ("qa-api-testing", BrandPalette.ice),
                ("qa-sql-db", BrandPalette.success),
                ("qa-security", BrandPalette.coral),
                ("qa-automation", BrandPalette.amber),
            ]
        }
        return [
            ("heuristics", BrandPalette.accent),
            ("ux-laws", BrandPalette.indigo),
            ("hig", BrandPalette.ice),
            ("wcag", BrandPalette.success),
            ("figma-auto-layout", BrandPalette.amber),
            ("dark-patterns", BrandPalette.coral),
        ]
    }

    private var recentQueries: [String] {
        recentRaw.split(separator: "|").map(String.init).filter { !$0.isEmpty }
    }

    var body: some View {
        ZStack {
            AmbientBackdrop()

            if let content = appState.content {
                let trimmed = appState.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    discoveryView(content: content)
                } else {
                    resultsView(query: trimmed, content: content)
                }
            } else {
                ProgressView(appState.tr("Загружаем поиск...", "Loading search..."))
            }
        }
        .navigationTitle(appState.tr("Поиск", "Search"))
        .navigationBarTitleDisplayMode(.large)
        .onSubmit(of: .search) {
            saveRecent(appState.searchQuery)
        }
    }

    // MARK: - Rich Discovery View (when query is empty)

    private func discoveryView(content: LoadedContent) -> some View {
        let quickLessons = content.bundle.lessons
            .filter { !appState.progress.readLessons.contains($0.id) && $0.readingMinutes <= 2 }
            .prefix(4)

        return ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Recent searches (if any)
                if !recentQueries.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(appState.tr("Недавние", "Recent"))
                                .font(AppFont.sectionTitle)
                            Spacer()
                            Button(appState.tr("Очистить", "Clear")) {
                                Haptics.select()
                                recentRaw = ""
                            }
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.secondary)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                            .accessibilityLabel(appState.tr("Очистить недавние запросы", "Clear recent searches"))
                        }
                        .padding(.horizontal, 2)

                        SearchTagWrapLayout(spacing: 8) {
                            ForEach(recentQueries, id: \.self) { term in
                                Button {
                                    Haptics.select()
                                    appState.searchQuery = term
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: "clock.arrow.circlepath")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                        Text(term)
                                            .font(.subheadline)
                                            .foregroundStyle(.primary)
                                    }
                                    .padding(.horizontal, 13)
                                    .frame(minHeight: 40)
                                    .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                                    .overlay(Capsule().strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.75))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Airy popular query capsules
                VStack(alignment: .leading, spacing: 8) {
                    Text(appState.tr("Часто ищут", "Popular searches"))
                        .font(AppFont.sectionTitle)
                        .padding(.horizontal, 2)

                    SearchTagWrapLayout(spacing: 8) {
                        ForEach(suggestions, id: \.self) { term in
                            Button {
                                Haptics.select()
                                saveRecent(term)
                                appState.searchQuery = term
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "magnifyingglass")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(BrandPalette.accent)
                                    Text(term)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(.primary)
                                }
                                .padding(.horizontal, 13)
                                .frame(minHeight: 40)
                                .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.75))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Curated 2-column equal-height topics grid (clean neutral surfaces + tinted icon badges)
                VStack(alignment: .leading, spacing: 8) {
                    Text(appState.tr("Ключевые темы", "Key topics"))
                        .font(AppFont.sectionTitle)
                        .padding(.horizontal, 2)

                    LazyVGrid(
                        columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                        spacing: 10
                    ) {
                        ForEach(featuredTrackIds, id: \.id) { item in
                            if let track = content.trackById[item.id] {
                                let lessonsCount = content.bundle.lessons.filter { $0.track == track.id }.count
                                NavigationLink {
                                    TrackDetailView(track: track)
                                } label: {
                                    VStack(alignment: .leading, spacing: 0) {
                                        HStack {
                                            Text(track.emoji)
                                                .font(.title2)
                                                .frame(width: 38, height: 38)
                                                .background(item.tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(.secondary)
                                        }

                                        Spacer(minLength: 10)

                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(track.title)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(.primary)
                                                .lineLimit(2)
                                                .multilineTextAlignment(.leading)
                                            Text("\(lessonsCount) \(appState.plural(lessonsCount, ru: "урок", "урока", "уроков", en: "lesson", "lessons"))")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 104, maxHeight: .infinity, alignment: .topLeading)
                                    .padding(12)
                                    .surfaceCard(cornerRadius: 20)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Bite-sized quick lessons
                if !quickLessons.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(appState.tr("Быстро почитать", "Quick reads"))
                            .font(AppFont.sectionTitle)
                            .padding(.horizontal, 2)

                        VStack(spacing: 8) {
                            ForEach(Array(quickLessons), id: \.id) { lesson in
                                if let track = content.trackById[lesson.track] {
                                    NavigationLink {
                                        LessonView(lesson: lesson, track: track)
                                    } label: {
                                        HStack(spacing: 12) {
                                            Text(track.emoji)
                                                .font(.title3)
                                                .frame(width: 36, height: 36)
                                                .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(lesson.title)
                                                    .font(.subheadline.weight(.semibold))
                                                    .foregroundStyle(.primary)
                                                    .lineLimit(1)
                                                Text("\(track.title), \(lesson.readingMinutes) \(appState.tr("мин", "min"))")
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(.secondary)
                                        }
                                        .padding(12)
                                        .surfaceCard(cornerRadius: 20)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .dynamicIslandKeglOverscroll()
    }

    // MARK: - Search Results View

    private func resultsView(query: String, content: LoadedContent) -> some View {
        let lower = query.lowercased()
        let matchingTracks = content.bundle.tracks.filter {
            $0.title.lowercased().contains(lower) || $0.description.lowercased().contains(lower)
        }.prefix(3)
        let results = SearchEngine.searchLessons(query: query, bundle: content.bundle)

        return ScrollView {
            if results.isEmpty && matchingTracks.isEmpty {
                ContentUnavailableView(
                    appState.tr("Ничего не нашлось", "No results"),
                    systemImage: "magnifyingglass",
                    description: Text(appState.tr(
                        "Попробуй другое слово, например «Фиттс», «WCAG» или «Auto Layout».",
                        "Try another term like \"Fitts\", \"WCAG\", or \"Auto Layout\"."
                    ))
                )
                .padding(.top, 60)
            } else {
                VStack(alignment: .leading, spacing: 20) {
                    if !matchingTracks.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(appState.tr("ТЕМЫ", "TOPICS"))
                                .font(AppFont.eyebrow)
                                .tracking(0.6)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4)

                            ForEach(Array(matchingTracks), id: \.id) { track in
                                NavigationLink {
                                    TrackDetailView(track: track)
                                        .onAppear { saveRecent(query) }
                                } label: {
                                    HStack(spacing: 12) {
                                        Text(track.emoji)
                                            .font(.title2)
                                            .frame(width: 40, height: 40)
                                            .background(BrandPalette.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(track.title)
                                                .font(AppFont.cardTitle)
                                                .foregroundStyle(.primary)
                                            Text(track.description)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(12)
                                    .surfaceCard(cornerRadius: 20)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if !results.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(appState.tr("УРОКИ", "LESSONS")) (\(results.count))")
                                .font(AppFont.eyebrow)
                                .tracking(0.6)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4)

                            LazyVStack(spacing: 10) {
                                ForEach(results) { item in
                                    NavigationLink {
                                        LessonView(lesson: item.lesson, track: item.track)
                                            .onAppear { saveRecent(query) }
                                    } label: {
                                        HStack(alignment: .center, spacing: 12) {
                                            Text(item.track.emoji)
                                                .font(.title3)
                                                .frame(width: 36, height: 36)
                                                .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(item.lesson.title)
                                                    .font(AppFont.cardTitle)
                                                    .foregroundStyle(.primary)
                                                    .multilineTextAlignment(.leading)
                                                Text(item.lesson.description)
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                                    .lineLimit(2)
                                                    .multilineTextAlignment(.leading)
                                                Text("\(item.track.title), \(item.lesson.readingMinutes) \(appState.tr("мин", "min"))")
                                                    .font(.caption2.weight(.medium))
                                                    .foregroundStyle(BrandPalette.accent)
                                                    .padding(.top, 1)
                                            }
                                            Spacer(minLength: 4)
                                            if appState.progress.readLessons.contains(item.lesson.id) {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .foregroundStyle(BrandPalette.success)
                                            } else {
                                                Image(systemName: "chevron.right")
                                                    .font(.caption.weight(.semibold))
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                        .padding(12)
                                        .surfaceCard(cornerRadius: 20)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    private func saveRecent(_ query: String) {
        let clean = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 2 else { return }
        var list = recentQueries.filter { $0.caseInsensitiveCompare(clean) != .orderedSame }
        list.insert(clean, at: 0)
        recentRaw = list.prefix(6).joined(separator: "|")
    }
}

private struct SearchTagWrapLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? 320
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowH: CGFloat = 0
        for sub in subviews {
            let s = sub.sizeThatFits(.unspecified)
            if x + s.width > maxW && x > 0 {
                x = 0
                y += rowH + spacing
                rowH = 0
            }
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
        return CGSize(width: maxW, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowH: CGFloat = 0
        for sub in subviews {
            let s = sub.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX && x > bounds.minX {
                x = bounds.minX
                y += rowH + spacing
                rowH = 0
            }
            sub.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
    }
}
