import SwiftUI
import UXTrainerCore

private enum LearnViewMode: String, CaseIterable, Identifiable {
    case roadmap
    case sections

    var id: String { rawValue }

    func title(lang: String) -> String {
        switch self {
        case .roadmap: lang == "en" ? "Roadmap" : "Маршрут"
        case .sections: lang == "en" ? "By section" : "По разделам"
        }
    }

    var icon: String {
        switch self {
        case .roadmap: "point.topleft.down.to.point.bottomright.curvepath"
        case .sections: "square.grid.2x2"
        }
    }
}

struct RoadmapView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var colorScheme
    @State private var mode: LearnViewMode = .roadmap
    @State private var selectedSectionId: String = "ux"
    @Namespace private var pillNamespace

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackdrop()

                if let content = appState.content {
                    VStack(spacing: 0) {
                        headerRow

                        if mode == .roadmap {
                            roadmapPage(content: content)
                        } else {
                            sectionsPager(content: content)
                        }
                    }
                } else {
                    ProgressView(appState.tr("Загружаем учебник...", "Loading lessons..."))
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var headerRow: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(appState.tr("Учебник", "Learn"))
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(.primary)

            Spacer()

            // Compact 2-icon segmented pill (Apple HIG: 1-tap binary view switcher)
            HStack(spacing: 2) {
                ForEach(LearnViewMode.allCases) { item in
                    let isSelected = mode == item
                    Button {
                        guard mode != item else { return }
                        Haptics.select()
                        withAnimation(.snappy(duration: 0.25)) {
                            mode = item
                        }
                    } label: {
                        Image(systemName: item.icon)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(isSelected ? .primary : .secondary)
                            .frame(width: 44, height: 36)
                            .background {
                                if isSelected {
                                    Capsule()
                                        .fill(Color.primary.opacity(colorScheme == .dark ? 0.16 : 0.10))
                                        .matchedGeometryEffect(id: "learnModeThumb", in: pillNamespace)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(item.title(lang: appState.lang))
                }
            }
            .padding(3)
            .glassPill(interactive: true)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    // MARK: - Sections Mode (Single row of swipeable category tabs)

    private func sectionsPager(content: LoadedContent) -> some View {
        VStack(spacing: 0) {
            sectionPills(sections: content.bundle.sections)
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 10)

            TabView(selection: $selectedSectionId) {
                ForEach(content.bundle.sections) { section in
                    sectionPage(section: section, content: content)
                        .tag(section.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .onChange(of: selectedSectionId) { _, _ in
                Haptics.select()
            }
        }
    }

    private func sectionPills(sections: [SectionDef]) -> some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(sections) { section in
                        let isSelected = selectedSectionId == section.id
                        Button {
                            withAnimation(.snappy(duration: 0.25)) {
                                selectedSectionId = section.id
                            }
                        } label: {
                            Text(section.title)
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
                                            .matchedGeometryEffect(id: "learnSectionPill", in: pillNamespace)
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
                        .id(section.id)
                    }
                }
                .padding(.vertical, 2)
            }
            .onChange(of: selectedSectionId) { _, newId in
                withAnimation(.snappy(duration: 0.25)) {
                    proxy.scrollTo(newId, anchor: .center)
                }
            }
        }
    }

    // MARK: - Roadmap Page (5 Stages)

    private func roadmapPage(content: LoadedContent) -> some View {
        let readCount = appState.progress.readLessons.count
        let totalLessons = content.bundle.lessons.count

        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(appState.tr(
                    "5 этапов, прочитано \(readCount) из \(totalLessons) уроков",
                    "5 stages, \(readCount) of \(totalLessons) lessons read"
                ))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)

                ForEach(content.bundle.roadmapStages) { stage in
                    stageCard(stage: stage, content: content)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .dynamicIslandKeglOverscroll()
    }

    private func stageCard(stage: RoadmapStage, content: LoadedContent) -> some View {
        let prog = RoadmapEngine.stageProgress(
            stage: stage,
            lessons: content.bundle.lessons,
            readLessons: appState.progress.readLessons
        )
        let ratio = prog.total > 0 ? Double(prog.read) / Double(prog.total) : 0

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(stage.code)
                    .font(.caption.weight(.black).monospacedDigit())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(BrandPalette.accent.opacity(0.16), in: Capsule())
                    .foregroundStyle(BrandPalette.accent)

                Text(stage.title)
                    .font(AppFont.cardTitle)

                Spacer()

                Text("\(prog.read)/\(prog.total)")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Text(stage.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)

            ProgressView(value: ratio)
                .tint(BrandPalette.accent)

            VStack(spacing: 8) {
                ForEach(stage.tracks, id: \.self) { trackId in
                    if let track = content.trackById[trackId] {
                        let lessons = content.bundle.lessons.filter { $0.track == track.id }
                        let readCount = lessons.filter { appState.progress.readLessons.contains($0.id) }.count

                        NavigationLink {
                            TrackDetailView(track: track)
                        } label: {
                            HStack(spacing: 10) {
                                Text(track.emoji)
                                    .font(.title3)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(track.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text(appState.tr("\(readCount) из \(lessons.count) уроков", "\(readCount) of \(lessons.count) lessons"))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if lessons.count > 0 && readCount == lessons.count {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(BrandPalette.accent)
                                } else {
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(14)
        .surfaceCard(cornerRadius: 24)
    }

    // MARK: - Section Page

    private func sectionPage(section: SectionDef, content: LoadedContent) -> some View {
        let totalLessons = content.bundle.lessons.filter { section.tracks.contains($0.track) }.count

        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("\(section.tracks.count) \(appState.plural(section.tracks.count, ru: "тема", "темы", "тем", en: "topic", "topics")), \(totalLessons) \(appState.plural(totalLessons, ru: "урок", "урока", "уроков", en: "lesson", "lessons"))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)

                LazyVStack(spacing: 10) {
                    ForEach(section.tracks, id: \.self) { trackId in
                        if let track = content.trackById[trackId] {
                            let list = content.bundle.lessons.filter { $0.track == track.id }
                            let done = list.filter { appState.progress.readLessons.contains($0.id) }.count
                            let ratio = list.isEmpty ? 0 : Double(done) / Double(list.count)

                            NavigationLink {
                                TrackDetailView(track: track)
                            } label: {
                                HStack(spacing: 12) {
                                    Text(track.emoji)
                                        .font(.title2)
                                        .frame(width: 40, height: 40)
                                        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                                    VStack(alignment: .leading, spacing: 5) {
                                        Text(track.title)
                                            .font(AppFont.cardTitle)
                                            .foregroundStyle(.primary)
                                        Text("\(list.count) \(appState.plural(list.count, ru: "урок", "урока", "уроков", en: "lesson", "lessons")), \(done == list.count && !list.isEmpty ? appState.tr("все прочитаны", "all read") : appState.tr("прочитано \(done)", "\(done) read"))")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        ProgressView(value: ratio)
                                            .tint(BrandPalette.accent)
                                    }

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
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .dynamicIslandKeglOverscroll()
    }
}
