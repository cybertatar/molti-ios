import PhotosUI
import SwiftUI
import UXTrainerCore

struct ProfileView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var selectedAxisId: String? = nil
    @State private var showEditNameAlert: Bool = false
    @State private var editingName: String = ""
    @State private var shareImage: UIImage? = nil
    @State private var showShareSheet: Bool = false
    @State private var inspectedAward: Achievement? = nil
    @State private var showProfessionPicker: Bool = false

    private let avatars = [
        ("KeglMint", "Дизайнер", "Designer"),
        ("KeglBlue", "Меломан", "Beats"),
        ("KeglYellow", "Сыщик", "Detective"),
        ("KeglNight", "Космос", "Cosmic"),
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackdrop()

                ScrollView {
                    VStack(spacing: 16) {
                        headerSummaryCard
                        professionCard
                        statsSummaryStrip
                        awardsSection
                        radarCard
                        keglPickerCard
                        calendarShortcutRow
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle(appState.tr("Профиль", "Profile"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        Haptics.tap()
                        let awards = appState.achievements.filter(\.isUnlocked)
                        let card = ProfileShareCard(
                            userName: appState.resolvedDisplayName,
                            avatarKey: appState.progress.keglAvatar,
                            customAvatar: appState.customAvatarImage,
                            theoryLevel: appState.progress.lastDiagnostic?.levelTitle,
                            streakDays: appState.progress.streak.current,
                            bestStreak: appState.progress.streak.best,
                            readLessons: appState.progress.readLessons.count,
                            totalLessons: appState.content?.bundle.lessons.count ?? 174,
                            accuracyPct: appState.overallAccuracyPct,
                            unlockedAwards: awards,
                            lang: appState.lang
                        )
                        if let rendered = ShareCardRenderer.render(card) {
                            shareImage = rendered
                            showShareSheet = true
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                    }
                    .accessibilityLabel(appState.tr("Поделиться профилем", "Share profile"))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.semibold))
                    }
                    .accessibilityLabel(appState.tr("Закрыть", "Close"))
                }
            }
            .sheet(isPresented: $showShareSheet) {
                if let img = shareImage {
                    ShareSheetView(items: [
                        img,
                        appState.tr(
                            "Мой профиль в Molti: стрик \(appState.progress.streak.current) дн., точность \(appState.overallAccuracyPct)%",
                            "My Molti profile: \(appState.progress.streak.current)-day streak, \(appState.overallAccuracyPct)% accuracy"
                        ),
                    ])
                }
            }
            .sheet(item: $inspectedAward) { award in
                AwardDetailSheet(award: award, lang: appState.lang)
            }
            .alert(appState.tr("Имя в профиле", "Profile name"), isPresented: $showEditNameAlert) {
                TextField(appState.tr("Имя или никнейм", "Name or nickname"), text: $editingName)
                Button(appState.tr("Сохранить", "Save")) {
                    let val = editingName
                    Task { await appState.setDisplayName(val) }
                }
                Button(appState.tr("Отмена", "Cancel"), role: .cancel) {}
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self) {
                        await appState.setCustomAvatar(data: data)
                    }
                }
            }
        }
    }

    private var headerSummaryCard: some View {
        HStack(spacing: 14) {
            AvatarView(
                avatarKey: appState.progress.keglAvatar,
                customImage: appState.customAvatarImage,
                size: 64,
                isCircle: true
            )

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(appState.resolvedDisplayName)
                        .font(AppFont.sectionTitle)
                        .lineLimit(1)
                    Button {
                        Haptics.select()
                        editingName = appState.progress.displayName
                        showEditNameAlert = true
                    } label: {
                        Image(systemName: "pencil")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 28, height: 28)
                            .background(Color.primary.opacity(0.06), in: Circle())
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(appState.tr("Изменить имя", "Edit name"))
                }

                if let diag = appState.progress.lastDiagnostic {
                    Text(diag.levelTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(BrandPalette.indigo)
                }

                HStack(spacing: 12) {
                    Label(appState.isEn ? "\(appState.progress.streak.current)d" : "\(appState.progress.streak.current) дн.", systemImage: "flame.fill")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(BrandPalette.amber)

                    Text(appState.isEn ? "Best \(appState.progress.streak.best)d" : "Рекорд \(appState.progress.streak.best) дн.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(16)
        .surfaceCard(cornerRadius: 22)
    }

    private var professionCard: some View {
        let items = appState.content?.fullBundle.professions ?? ProfessionCatalogItem.fallback
        let activeItem = items.first { $0.id == appState.progress.profession.rawValue } ?? items[0]

        return VStack(spacing: 12) {
            Button {
                Haptics.tap()
                withAnimation(.snappy(duration: 0.25)) {
                    showProfessionPicker.toggle()
                }
            } label: {
                HStack(spacing: 12) {
                    Text(activeItem.emoji)
                        .font(.title3)
                        .frame(width: 40, height: 40)
                        .background(BrandPalette.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(appState.tr("Направление", "Learning track"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(activeItem.title(lang: appState.lang))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.primary)
                    }
                    Spacer()
                    Text(showProfessionPicker ? appState.tr("Скрыть", "Hide") : appState.tr("Сменить", "Switch"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(BrandPalette.accent)
                }
            }
            .buttonStyle(.plain)

            if showProfessionPicker {
                ProfessionGridView(
                    items: items,
                    selected: appState.progress.profession,
                    lang: appState.lang,
                    compact: true,
                    onSelect: { prof in
                        Task {
                            await appState.setProfession(prof)
                            withAnimation(.snappy(duration: 0.2)) {
                                showProfessionPicker = false
                            }
                        }
                    }
                )
            }
        }
        .padding(14)
        .surfaceCard(cornerRadius: 20)
    }

    private var statsSummaryStrip: some View {
        let totalLessons = appState.content?.bundle.lessons.count ?? 174
        let totalQuestions = appState.content?.bundle.questions.count ?? 1586

        return HStack(spacing: 10) {
            fractionMetric(
                numerator: "\(appState.progress.readLessons.count)",
                denominator: "/\(totalLessons)",
                title: appState.tr("Уроков", "Lessons")
            )
            fractionMetric(
                numerator: "\(appState.totalAnsweredCount)",
                denominator: "/\(totalQuestions)",
                title: appState.tr("Вопросов", "Questions")
            )
            fractionMetric(
                numerator: "\(appState.overallAccuracyPct)",
                denominator: "%",
                title: appState.tr("Точность", "Accuracy")
            )
        }
    }

    private func fractionMetric(numerator: String, denominator: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(numerator)
                    .font(AppFont.metric.monospacedDigit())
                    .foregroundStyle(.primary)
                Text(denominator)
                    .font(.caption.weight(.medium).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .surfaceCard(cornerRadius: 16)
    }

    // MARK: - Awards Trophy Shelf (Compact Horizontal Showcase + Full Trophy Case)

    private var awardsSection: some View {
        let awards = appState.achievements
        let unlockedCount = awards.filter(\.isUnlocked).count
        // Show unlocked awards first; when locked, interleave categories so the shelf shows diverse shapes
        let orderedAwards: [Achievement] = {
            let unlocked = awards.filter(\.isUnlocked)
            let locked = awards.filter { !$0.isUnlocked }
            if unlocked.isEmpty {
                let pickIds = ["streak_3", "perfect_1", "track_master_1", "theory_exam", "streak_7", "perfect_streak_3"]
                let byId = Dictionary(uniqueKeysWithValues: locked.map { ($0.id, $0) })
                let curated = pickIds.compactMap { byId[$0] }
                let rest = locked.filter { !pickIds.contains($0.id) }
                return curated + rest
            }
            return unlocked + locked.sorted { $0.progress > $1.progress }
        }()

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(appState.tr("Награды", "Awards"))
                    .font(AppFont.cardTitle)
                Text("\(unlockedCount)/\(awards.count)")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Color.primary.opacity(0.06), in: Capsule())

                Spacer()

                NavigationLink {
                    AwardsGalleryView()
                } label: {
                    HStack(spacing: 3) {
                        Text(appState.tr("Все", "See all"))
                            .font(.subheadline.weight(.semibold))
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(BrandPalette.accent)
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
                    .padding(.vertical, -10)
                }
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(orderedAwards.prefix(6)) { award in
                        Button {
                            Haptics.select()
                            inspectedAward = award
                        } label: {
                            VStack(spacing: 8) {
                                AwardMedalBadge(award: award, size: 68)
                                Text(award.title)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(award.isUnlocked ? .primary : .secondary)
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                                    .frame(width: 82, height: 30, alignment: .top)
                            }
                            .padding(.top, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(.vertical, 16)
        .surfaceCard(cornerRadius: 24)
    }

    private var radarCard: some View {
        let hasDiagnostic = appState.progress.lastDiagnostic != nil
        let entries = buildRadarEntries()
        let measured = entries.filter(\.hasData)
        let strongest = measured.max(by: { $0.value < $1.value })
        let weakest = measured.count >= 2
            ? measured.min(by: { $0.value < $1.value })
            : entries.first(where: { !$0.hasData })
        let activeEntry = entries.first(where: { $0.id == selectedAxisId }) ?? weakest ?? entries.first

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(appState.tr("Радар навыков", "Skill Radar"))
                        .font(AppFont.cardTitle)
                    Text(appState.tr("Нажми на направление, чтобы увидеть детали", "Tap a skill area to inspect details"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let diag = appState.progress.lastDiagnostic {
                    Text(diag.levelTitle)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(BrandPalette.accent)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(BrandPalette.accent.opacity(0.14), in: Capsule())
                }
            }

            if !entries.isEmpty {
                SkillRadarChart(entries: entries, selectedAxisId: $selectedAxisId)
                    .onAppear {
                        if selectedAxisId == nil {
                            selectedAxisId = weakest?.id ?? entries.first?.id
                        }
                    }

                // Interactive selected-axis inspector
                if let active = activeEntry {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .center, spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(active.fullLabel)
                                        .font(.subheadline.weight(.bold))
                                    Text(active.statusLabel(lang: appState.lang))
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(active.statusColor)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 2)
                                        .background(active.statusColor.opacity(0.14), in: Capsule())
                                }
                                Text(
                                    active.hasData
                                        ? appState.tr(
                                            "Точность \(active.pct)%, решено \(active.answeredCount) из \(active.totalCount)",
                                            "\(active.pct)% accuracy, \(active.answeredCount) of \(active.totalCount) answered"
                                        )
                                        : appState.tr(
                                            "Ещё не пройдено, всего \(active.totalCount) вопросов",
                                            "Not started, \(active.totalCount) questions total"
                                        )
                                )
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }

                            Spacer(minLength: 4)

                            if let targetTrack = recommendedTrack(forAxisId: active.id) {
                                Button {
                                    dismiss()
                                    appState.startTrackPractice(targetTrack)
                                } label: {
                                    Text(appState.tr("Тренировать", "Practice"))
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(BrandPalette.accent, in: Capsule())
                                        .foregroundStyle(.white)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        ProgressView(value: active.hasData ? active.value : 0)
                            .tint(active.statusColor)
                    }
                    .padding(12)
                    .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                // Compact strongest / growth summary line
                if let strongest, let weakest, strongest.id != weakest.id {
                    HStack(spacing: 12) {
                        Label(appState.tr("Сильно: \(strongest.label)", "Strong: \(strongest.label)"), systemImage: "arrow.up.right.circle.fill")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(BrandPalette.success)
                        Spacer()
                        Label(appState.tr("Рост: \(weakest.label)", "Focus: \(weakest.label)"), systemImage: "target")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(BrandPalette.amber)
                    }
                    .padding(.horizontal, 2)
                }
            }

            Button {
                dismiss()
                appState.showExamIntroSheet = true
            } label: {
                Label(
                    hasDiagnostic
                        ? appState.tr("Пересдать экзамен по теории (50 вопр.)", "Retake Theory Exam (50 Qs)")
                        : appState.tr("Сдать экзамен по теории (50 вопр.)", "Take Theory Exam (50 Qs)"),
                    systemImage: "hexagon"
                )
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
            }
            .adaptiveGlassButton(prominent: false)
        }
        .padding(16)
        .surfaceCard(cornerRadius: 24)
    }

    private func buildRadarEntries() -> [RadarAxisEntry] {
        guard let bundle = appState.content?.bundle else { return [] }
        let qByTrack = Dictionary(grouping: bundle.questions, by: \.track)
        let diagScores = appState.progress.lastDiagnostic?.axisScores

        return bundle.diagnosticAxes.map { axis in
            var totalQuestions = 0
            var answeredUnique = 0
            var attempts = 0
            var correct = 0
            for trackId in axis.tracks {
                let qs = qByTrack[trackId] ?? []
                totalQuestions += qs.count
                for q in qs {
                    if let a = appState.progress.answers[q.id], a.attempts > 0 {
                        answeredUnique += 1
                        attempts += a.attempts
                        correct += a.correctTotal
                    }
                }
            }
            if let diagPct = diagScores?[axis.id] {
                return RadarAxisEntry(
                    id: axis.id,
                    label: axis.shortLabel,
                    fullLabel: axis.label,
                    value: Double(diagPct) / 100.0,
                    hasData: true,
                    answeredCount: answeredUnique,
                    totalCount: totalQuestions
                )
            } else {
                let hasData = attempts > 0
                let ratio = hasData ? Double(correct) / Double(attempts) : 0
                return RadarAxisEntry(
                    id: axis.id,
                    label: axis.shortLabel,
                    fullLabel: axis.label,
                    value: ratio,
                    hasData: hasData,
                    answeredCount: answeredUnique,
                    totalCount: totalQuestions
                )
            }
        }
    }

    private func recommendedTrack(forAxisId axisId: String) -> Track? {
        guard let content = appState.content,
              let axis = content.bundle.diagnosticAxes.first(where: { $0.id == axisId }),
              let firstId = axis.tracks.first else { return nil }
        return content.trackById[firstId]
    }

    private var keglPickerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(appState.tr("Аватар", "Avatar"))
                    .font(AppFont.cardTitle)
                Spacer()
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label(appState.tr("Из фото", "Photos"), systemImage: "photo.on.rectangle")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(BrandPalette.accent)
                }
            }

            HStack(spacing: 10) {
                ForEach(avatars, id: \.0) { asset, titleRu, titleEn in
                    let isSelected = appState.progress.keglAvatar == asset
                    Button {
                        Task { await appState.setKeglAvatar(asset) }
                    } label: {
                        VStack(spacing: 6) {
                            Image(asset)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 54, height: 54)
                                .clipShape(Circle())
                                .overlay(
                                    Circle()
                                        .strokeBorder(isSelected ? BrandPalette.accent : Color.primary.opacity(0.10), lineWidth: isSelected ? 2.5 : 0.75)
                                )
                            Text(appState.tr(titleRu, titleEn))
                                .font(.caption2.weight(isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? BrandPalette.accent : .secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .surfaceCard(cornerRadius: 24)
    }

    private var calendarShortcutRow: some View {
        NavigationLink {
            CalendarView()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "calendar")
                    .font(.headline)
                    .foregroundStyle(BrandPalette.amber)
                    .frame(width: 38, height: 38)
                    .background(BrandPalette.amber.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(appState.tr("Календарь занятий", "Activity Calendar"))
                        .font(AppFont.cardTitle)
                        .foregroundStyle(.primary)
                    Text(appState.isEn
                         ? "\(appState.totalActiveDays) active \(appState.totalActiveDays == 1 ? "day" : "days"), \(appState.progress.streak.freezesAvailable) freezes"
                         : "\(appState.totalActiveDays) \(pluralRu(appState.totalActiveDays, "день", "дня", "дней")) активности, заморозок: \(appState.progress.streak.freezesAvailable)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(16)
            .surfaceCard(cornerRadius: 24)
        }
        .buttonStyle(.plain)
    }
}
