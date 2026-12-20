import SwiftUI
import UXTrainerCore

struct TracksView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedTab: String = "all"
    @Namespace private var pillNamespace

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackdrop()

                if let content = appState.content {
                    let tabItems: [(id: String, title: String)] =
                        [("all", appState.tr("Все", "All"))] + content.bundle.sections.map { ($0.id, $0.title) }

                    let statsMap = Dictionary(
                        uniqueKeysWithValues: StatsEngine.computeTrackStats(
                            bundle: content.bundle,
                            answers: appState.progress.answers
                        ).map { ($0.id, $0) }
                    )

                    VStack(spacing: 0) {
                        HStack {
                            Text(appState.tr("Темы", "Topics"))
                                .font(.largeTitle.weight(.bold))
                                .foregroundStyle(.primary)
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        .padding(.bottom, 8)

                        filterPills(items: tabItems)
                            .padding(.horizontal, 16)
                            .padding(.top, 2)
                            .padding(.bottom, 10)

                        TabView(selection: $selectedTab) {
                            ForEach(tabItems, id: \.id) { item in
                                tracksPage(
                                    sectionId: item.id,
                                    content: content,
                                    statsMap: statsMap
                                )
                                .tag(item.id)
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .onChange(of: selectedTab) { _, _ in
                            Haptics.select()
                        }
                    }
                } else {
                    ProgressView(appState.tr("Загружаем темы...", "Loading topics..."))
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func filterPills(items: [(id: String, title: String)]) -> some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(items, id: \.id) { item in
                        let isSelected = selectedTab == item.id
                        Button {
                            withAnimation(.snappy(duration: 0.25)) {
                                selectedTab = item.id
                            }
                        } label: {
                            Text(item.title)
                                .font(.subheadline.weight(isSelected ? .semibold : .medium))
                                .foregroundStyle(isSelected ? BrandPalette.accent : .primary)
                                .padding(.horizontal, 16)
                                .frame(minHeight: 40)
                                .background {
                                    if isSelected {
                                        Capsule()
                                            .fill(BrandPalette.accent.opacity(colorScheme == .dark ? 0.22 : 0.14))
                                            .overlay(
                                                Capsule()
                                                    .strokeBorder(BrandPalette.accent.opacity(0.35), lineWidth: 0.75)
                                            )
                                            .matchedGeometryEffect(id: "tracksActivePill", in: pillNamespace)
                                    } else {
                                        Capsule()
                                            .fill(Color(.secondarySystemGroupedBackground))
                                            .overlay(
                                                Capsule()
                                                    .strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.75)
                                            )
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .id(item.id)
                    }
                }
                .padding(.vertical, 2)
            }
            .onChange(of: selectedTab) { _, newId in
                withAnimation(.snappy(duration: 0.25)) {
                    proxy.scrollTo(newId, anchor: .center)
                }
            }
        }
    }

    private func tracksPage(
        sectionId: String,
        content: LoadedContent,
        statsMap: [String: TrackStats]
    ) -> some View {
        let visibleSections: [SectionDef] = sectionId == "all"
            ? content.bundle.sections
            : content.bundle.sections.filter { $0.id == sectionId }

        let visibleTrackIds = Set(visibleSections.flatMap(\.tracks))
        let tracksCount = visibleTrackIds.count
        let questionsCount = content.bundle.questions.filter { visibleTrackIds.contains($0.track) }.count

        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("\(tracksCount) \(appState.plural(tracksCount, ru: "тема", "темы", "тем", en: "topic", "topics")), \(formatSpacedInt(questionsCount)) \(appState.plural(questionsCount, ru: "вопрос", "вопроса", "вопросов", en: "question", "questions"))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)

                ForEach(visibleSections) { section in
                    VStack(alignment: .leading, spacing: 12) {
                        if sectionId == "all" {
                            Text(section.title.uppercased())
                                .font(AppFont.eyebrow)
                                .tracking(0.6)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4)
                                .padding(.top, 4)
                        }

                        LazyVStack(spacing: 14) {
                            ForEach(section.tracks, id: \.self) { trackId in
                                if let track = content.trackById[trackId] {
                                    trackCoverCard(
                                        track: track,
                                        stats: statsMap[track.id],
                                        cover: content.illustrations[track.art]
                                    )
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .dynamicIslandKeglOverscroll()
    }

    private func formatSpacedInt(_ n: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = " "
        return formatter.string(from: NSNumber(value: n)) ?? "\(n)"
    }

    private func trackCoverCard(track: Track, stats: TrackStats?, cover: Illustration?) -> some View {
        let answered = stats?.answeredUnique ?? 0
        let total = max(1, stats?.totalQuestions ?? 1)
        let progress = min(1.0, Double(answered) / Double(total))

        return NavigationLink {
            TrackDetailView(track: track)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                if let cover {
                    IllustrationView(illustration: cover)
                        .frame(maxWidth: .infinity)
                        .frame(height: 136)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            colorScheme == .dark ? Color(red: 0.08, green: 0.09, blue: 0.11) : Color(.tertiarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text(track.title)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)

                    Text(track.description)
                        .font(AppFont.body)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: progress)
                        .tint(BrandPalette.accent)

                    HStack {
                        Text(appState.tr("Освоено \(answered) из \(total)", "Completed \(answered) of \(total)"))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Spacer()
                        if let acc = stats?.accuracy {
                            Text(appState.tr("Точность \(Int(round(acc * 100)))%", "\(Int(round(acc * 100)))% accuracy"))
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle(BrandPalette.accent)
                        }
                    }
                }
            }
            .padding(12)
            .surfaceCard(cornerRadius: 24)
        }
        .buttonStyle(.plain)
    }
}

struct TrackDetailView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var colorScheme
    let track: Track

    var body: some View {
        let lessons = appState.content?.bundle.lessons.filter { $0.track == track.id } ?? []
        let questionsCount = appState.content?.bundle.questions.filter { $0.track == track.id }.count ?? 0
        let cover = appState.content?.illustrations[track.art]

        ZStack {
            AmbientBackdrop()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        if let cover {
                            IllustrationView(illustration: cover)
                                .frame(maxWidth: .infinity)
                                .frame(height: 150)
                                .padding(10)
                                .background(
                                    colorScheme == .dark ? Color(red: 0.08, green: 0.09, blue: 0.11) : Color(.tertiarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(track.title)
                                .font(.title2.weight(.bold))
                            Text("\(lessons.count) \(appState.plural(lessons.count, ru: "урок", "урока", "уроков", en: "lesson", "lessons")), \(questionsCount) \(appState.plural(questionsCount, ru: "вопрос", "вопроса", "вопросов", en: "question", "questions"))")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }

                        Text(track.description)
                            .font(AppFont.body)
                            .foregroundStyle(.secondary)

                        Button {
                            appState.startTrackPractice(track)
                        } label: {
                            Label(appState.tr("Тренировать тему (8 вопросов)", "Practice topic (8 questions)"), systemImage: "play.fill")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .adaptiveGlassButton(prominent: true)
                        .tint(BrandPalette.accent)
                    }
                    .padding(12)
                    .surfaceCard(cornerRadius: 24)

                    Text(appState.tr("Уроки темы", "Lessons"))
                        .font(AppFont.sectionTitle)
                        .padding(.horizontal, 4)
                        .padding(.top, 4)

                    LazyVStack(spacing: 10) {
                        ForEach(Array(lessons.enumerated()), id: \.element.id) { idx, lesson in
                            let isRead = appState.progress.readLessons.contains(lesson.id)
                            NavigationLink {
                                LessonView(lesson: lesson, track: track)
                            } label: {
                                HStack(spacing: 12) {
                                    Text("\(idx + 1)")
                                        .font(.caption.weight(.bold).monospacedDigit())
                                        .frame(width: 28, height: 28)
                                        .background(
                                            (isRead ? BrandPalette.accent : Color.primary).opacity(0.12),
                                            in: Circle()
                                        )
                                        .foregroundStyle(isRead ? BrandPalette.accent : .primary)

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(lesson.title)
                                            .font(AppFont.cardTitle)
                                            .foregroundStyle(.primary)
                                            .multilineTextAlignment(.leading)
                                        Text(lesson.description)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                    }

                                    Spacer()

                                    if isRead {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(BrandPalette.accent)
                                    } else {
                                        Text("\(lesson.readingMinutes) \(appState.tr("мин", "min"))")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(14)
                                .surfaceCard(cornerRadius: 18)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
        }
        .navigationTitle(track.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
