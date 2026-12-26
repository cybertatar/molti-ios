import SwiftUI
import UXTrainerCore

struct HomeView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackdrop()

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        topProfileHeader
                        streakAndWeekCard
                        primaryPracticeCard

                        if !appState.dueQuestions.isEmpty {
                            reviewCard
                        }

                        if let next = appState.nextRoadmapStep {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(appState.tr("Продолжить маршрут", "Continue roadmap"))
                                    .font(AppFont.sectionTitle)
                                    .padding(.horizontal, 2)
                                nextStepCard(next)
                            }
                            .padding(.top, 8)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text(appState.tr("Проверка знаний", "Knowledge check"))
                                .font(AppFont.sectionTitle)
                                .padding(.horizontal, 2)
                            examEventCard
                        }
                        .padding(.top, 8)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
                .dynamicIslandKeglOverscroll()
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: - Fintech-style Personal Profile Header

    private var topProfileHeader: some View {
        let totalLessons = appState.content?.bundle.lessons.count ?? 174
        let readCount = appState.progress.readLessons.count
        let levelTitle = appState.progress.lastDiagnostic?.levelTitle
        let subtitle: String = {
            if let levelTitle {
                return levelTitle
            }
            if appState.totalAnsweredCount > 0 {
                return appState.tr(
                    "Точность \(appState.overallAccuracyPct)%, \(readCount)/\(totalLessons) ур.",
                    "\(appState.overallAccuracyPct)% accuracy, \(readCount)/\(totalLessons) lessons"
                )
            }
            return appState.tr("\(readCount) из \(totalLessons) уроков", "\(readCount) of \(totalLessons) lessons")
        }()

        return HStack(spacing: 12) {
            // Left: Interactive Profile Identity (Avatar + Name + Chevron)
            Button {
                Haptics.tap()
                appState.showProfileSheet = true
            } label: {
                HStack(spacing: 11) {
                    AvatarView(
                        avatarKey: appState.progress.keglAvatar,
                        customImage: appState.customAvatarImage,
                        size: 42,
                        isCircle: true
                    )

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Text(appState.resolvedDisplayName)
                                .font(.headline.weight(.bold))
                                .foregroundStyle(.primary)
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                        }
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(appState.tr("Открыть профиль и статистику", "Open profile and stats"))

            Spacer(minLength: 8)

            // Right: Single crisp Liquid Glass Settings orb (no redundant streak duplicate)
            Button {
                Haptics.tap()
                appState.showSettingsSheet = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 44, height: 44)
                    .glassPill(interactive: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(appState.tr("Настройки приложения", "App settings"))
        }
        .padding(.vertical, 2)
    }

    private var keglStatusLine: String {
        let streak = appState.progress.streak.current
        let done = appState.progress.streak.dailyAnsweredCount
        let goal = max(1, appState.progress.streak.dailyGoal)
        if done >= goal {
            return appState.tr("Цель на сегодня закрыта", "Today's goal is complete")
        }
        if streak > 0 && done == 0 {
            return appState.tr("Ответь на пару вопросов, чтобы продлить серию", "Answer a few questions to keep your streak")
        }
        return appState.tr("Сегодня: \(done) из \(goal) вопросов", "Today: \(done) of \(goal) questions")
    }

    // MARK: - Streak + 7-Day Week Card (taps into CalendarView)

    private var streakAndWeekCard: some View {
        let streak = appState.progress.streak.current
        let freezes = appState.progress.streak.freezesAvailable

        return NavigationLink {
            CalendarView()
        } label: {
            VStack(spacing: 16) {
                HStack(alignment: .center, spacing: 12) {
                    ZStack {
                        Circle()
                            .fill((streak > 0 ? BrandPalette.amber : Color.primary).opacity(0.14))
                            .frame(width: 38, height: 38)
                        Image(systemName: "flame.fill")
                            .font(.headline)
                            .foregroundStyle(streak > 0 ? BrandPalette.amber : .secondary)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(appState.isEn
                             ? "\(streak)-day streak"
                             : "\(streak) \(pluralRu(streak, "день", "дня", "дней")) подряд")
                            .font(.headline.weight(.bold).monospacedDigit())
                            .foregroundStyle(.primary)

                        Text(keglStatusLine)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 6)

                    HStack(spacing: 8) {
                        if freezes > 0 {
                            Label("\(freezes)", systemImage: "snowflake")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(BrandPalette.ice)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(BrandPalette.ice.opacity(0.14), in: Capsule())
                        }
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 6) {
                    ForEach(appState.currentWeekSlots) { slot in
                        VStack(spacing: 6) {
                            ZStack {
                                if slot.active {
                                    Circle()
                                        .fill(BrandPalette.accent)
                                        .frame(width: 32, height: 32)
                                        .shadow(color: BrandPalette.accent.opacity(0.32), radius: 5, y: 2)
                                    Image(systemName: "checkmark")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.white)
                                } else if slot.frozen {
                                    Circle()
                                        .fill(BrandPalette.ice.opacity(0.16))
                                        .frame(width: 32, height: 32)
                                    Image(systemName: "snowflake")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(BrandPalette.ice)
                                } else if slot.isToday {
                                    Circle()
                                        .strokeBorder(BrandPalette.accent, style: StrokeStyle(lineWidth: 1.8, dash: [4, 3]))
                                        .frame(width: 32, height: 32)
                                } else if slot.isFuture {
                                    Circle()
                                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                                        .frame(width: 32, height: 32)
                                } else {
                                    Circle()
                                        .strokeBorder(Color.primary.opacity(0.16), lineWidth: 1.2)
                                        .frame(width: 32, height: 32)
                                }
                            }

                            Text(slot.shortLabel)
                                .font(.caption2.weight(slot.isToday ? .bold : .medium))
                                .foregroundStyle(
                                    slot.isToday ? .primary : (slot.isFuture ? Color.secondary.opacity(0.45) : .secondary)
                                )
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(16)
            .surfaceCard(cornerRadius: 22)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(appState.isEn
                            ? "\(streak)-day streak, open calendar"
                            : "Стрик \(streak) \(pluralRu(streak, "день", "дня", "дней")) подряд, открыть календарь")
    }

    // MARK: - Primary Practice CTA

    private var primaryPracticeCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(appState.tr("ЕЖЕДНЕВНАЯ ПРАКТИКА", "DAILY PRACTICE"))
                    .font(AppFont.eyebrow)
                    .tracking(0.6)
                    .foregroundStyle(BrandPalette.accent)

                Text(appState.tr("Быстрая разминка", "Quick Warm-up"))
                    .font(AppFont.sectionTitle)

                Text(appState.tr(
                    "5 коротких вопросов с умным подбором, работает полностью оффлайн.",
                    "5 smartly selected questions, works completely offline."
                ))
                    .font(AppFont.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                appState.startDailyMix(count: 5)
            } label: {
                Label(appState.tr("Начать разминку", "Start warm-up"), systemImage: "play.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .adaptiveGlassButton(prominent: true)
            .tint(BrandPalette.accent)
        }
        .padding(16)
        .surfaceCard(cornerRadius: 22)
    }

    // MARK: - Review Card (only visible when there are due errors)

    private var reviewCard: some View {
        let count = appState.dueQuestions.count
        return Button {
            appState.startReviewSession()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.headline)
                    .foregroundStyle(BrandPalette.coral)
                    .frame(width: 38, height: 38)
                    .background(BrandPalette.coral.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(appState.tr("Повторение ошибок", "Mistake Review"))
                        .font(AppFont.cardTitle)
                        .foregroundStyle(.primary)
                    Text(appState.isEn
                         ? "\(count) \(count == 1 ? "question" : "questions") ready to revisit"
                         : "\(count) \(pluralRu(count, "вопрос", "вопроса", "вопросов")), к которым пора вернуться")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(16)
            .surfaceCard(cornerRadius: 22)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Next Roadmap Lesson (Light, airy single-row card)

    private func nextStepCard(_ step: RoadmapNextStep) -> some View {
        NavigationLink {
            LessonView(lesson: step.lesson, track: step.track)
        } label: {
            HStack(spacing: 12) {
                Text(step.track.emoji)
                    .font(.title3)
                    .frame(width: 40, height: 40)
                    .background(BrandPalette.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(step.lesson.title)
                        .font(AppFont.cardTitle)
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text("\(step.track.title), \(step.lesson.readingMinutes) \(appState.tr("мин", "min"))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(16)
            .surfaceCard(cornerRadius: 22)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Exam Milestone Event Card (Distinct Section)

    private var examEventCard: some View {
        let profLabel = appState.progress.profession == .qa ? "QA" : "UX"
        let trackCount = appState.content?.bundle.tracks.count ?? 25
        let axisCount = appState.content?.bundle.diagnosticAxes.count ?? 6

        return Button {
            Haptics.tap()
            appState.showExamIntroSheet = true
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(BrandPalette.indigo.opacity(0.18))
                            .frame(width: 42, height: 42)
                        Image(systemName: "hexagon.fill")
                            .font(.headline)
                            .foregroundStyle(BrandPalette.indigo)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(appState.tr("Экзамен по теории \(profLabel)", "\(profLabel) Theory Exam"))
                            .font(AppFont.cardTitle)
                            .foregroundStyle(.primary)
                        Text(appState.tr("Все \(trackCount) тем и радар по \(axisCount) осям", "All \(trackCount) topics and \(axisCount)-axis radar"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 6)

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 8) {
                    Label(appState.tr("50 вопросов", "50 questions"), systemImage: "list.bullet.clipboard")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(BrandPalette.indigo)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(BrandPalette.indigo.opacity(0.14), in: Capsule())

                    Label(appState.tr("~15 мин", "~15 min"), systemImage: "clock")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Color.primary.opacity(0.06), in: Capsule())

                    Spacer()

                    if let diag = appState.progress.lastDiagnostic {
                        Text("\(diag.pct)%")
                            .font(.caption.weight(.bold).monospacedDigit())
                            .foregroundStyle(BrandPalette.indigo)
                    }
                }
            }
            .padding(16)
            .background {
                ZStack {
                    Color(.secondarySystemGroupedBackground)
                    RadialGradient(
                        colors: [BrandPalette.indigo.opacity(0.14), .clear],
                        center: .topTrailing,
                        startRadius: 6,
                        endRadius: 180
                    )
                }
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(BrandPalette.indigo.opacity(0.24), lineWidth: 0.85)
            )
        }
        .buttonStyle(.plain)
    }
}
