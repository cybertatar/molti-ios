import Foundation
import SwiftUI
import UXTrainerCore
import WidgetKit

enum AppTab: Hashable {
    case progress
    case tracks
    case learn
    case search
}

enum QuizMode: Equatable {
    case dailyMix
    case review
    case track(Track)
    case lessonPractice(Lesson)
    case diagnostic

    func title(lang: String) -> String {
        let isEn = lang == "en"
        switch self {
        case .dailyMix: return isEn ? "Quick Warm-up" : "Быстрая разминка"
        case .review: return isEn ? "Mistake Review" : "Повторение ошибок"
        case .track(let t): return t.title
        case .lessonPractice(let l): return l.title
        case .diagnostic: return isEn ? "Skill Check" : "Проверка уровня"
        }
    }
}

struct QuizSession: Identifiable, Equatable {
    let id = UUID()
    let mode: QuizMode
    let questions: [Question]
}

@Observable
@MainActor
final class AppState {
    private(set) var content: LoadedContent?
    private(set) var loadError: String?
    private(set) var progress: UserProgress = UserProgress()
    var selectedTab: AppTab = .progress
    var activeQuiz: QuizSession?
    var deepLinkedLesson: Lesson?
    var showProfileSheet: Bool = false
    var showSettingsSheet: Bool = false
    var showCalendarSheet: Bool = false
    var showExamIntroSheet: Bool = false
    var isBootstrapped: Bool = false
    var searchQuery: String = ""
    private(set) var customAvatarImage: UIImage? = CustomAvatarStorage.loadImage()
    private(set) var isSyncing: Bool = false
    private(set) var syncError: String? = nil

    var isTelegramLinked: Bool {
        KeychainTokenStore.load() != nil
    }

    private let store = ProgressStore()

    func bootstrap() async {
        do {
            let current = await store.current()
            var normalized = current
            normalized.streak = StreakEngine.normalized(state: current.streak, today: DateKey.string())
            self.progress = normalized
            SoundService.shared.isEnabled = normalized.soundsEnabled

            let loaded = try ContentRepository.loadBundled(
                languageCode: normalized.language.resolvedCode,
                profession: normalized.profession
            )
            self.content = loaded
            self.isBootstrapped = true

            syncWidgetAndNotifications()
            SpotlightIndexer.indexLessons(loaded.bundle.lessons, trackById: loaded.trackById)

            if isTelegramLinked {
                Task { await syncWithTelegram(silent: true) }
            }
        } catch {
            self.loadError = error.localizedDescription
        }
    }

    var lang: String {
        progress.language.resolvedCode
    }

    var isEn: Bool {
        lang == "en"
    }

    func tr(_ ru: String, _ en: String) -> String {
        isEn ? en : ru
    }

    func plural(
        _ n: Int,
        ru one: String,
        _ few: String,
        _ many: String,
        en singular: String,
        _ pluralEn: String
    ) -> String {
        if isEn {
            return abs(n) == 1 ? singular : pluralEn
        }
        return pluralRu(n, one, few, many)
    }

    var todayKey: String {
        DateKey.string()
    }

    var dueQuestions: [Question] {
        guard let bundle = content?.bundle else { return [] }
        return SpacedRepetitionEngine.dueQuestions(
            from: bundle.questions,
            answers: progress.answers,
            today: todayKey
        )
    }

    var nextRoadmapStep: RoadmapNextStep? {
        guard let bundle = content?.bundle else { return nil }
        return RoadmapEngine.nextLesson(bundle: bundle, readLessons: progress.readLessons)
    }

    var totalAnsweredCount: Int {
        progress.answers.values.filter { $0.attempts > 0 }.count
    }

    var overallAccuracyPct: Int {
        let attempts = progress.answers.values.reduce(0) { $0 + $1.attempts }
        let correct = progress.answers.values.reduce(0) { $0 + $1.correctTotal }
        guard attempts > 0 else { return 0 }
        return Int(round(Double(correct) / Double(attempts) * 100))
    }

    var preferredColorScheme: ColorScheme? {
        switch progress.appearance {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var currentWeekSlots: [WeekDaySlot] {
        CalendarEngine.currentWeek(today: todayKey, history: progress.dailyHistory, lang: lang)
    }

    var achievements: [Achievement] {
        AchievementEngine.evaluate(progress: progress, bundle: content?.bundle, lang: lang)
    }

    var resolvedDisplayName: String {
        let trimmed = progress.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if let tg = progress.telegramFirstName, !tg.isEmpty { return tg }
        return tr("Гость", "Guest")
    }

    var totalActiveDays: Int {
        progress.dailyHistory.values.filter(\.active).count
    }

    // MARK: - Actions

    func startDailyMix(count: Int = 5) {
        guard let bundle = content?.bundle else { return }
        let due = dueQuestions.shuffled()
        let unanswered = bundle.questions.filter { progress.answers[$0.id] == nil }.shuffled()
        let fallback = bundle.questions.shuffled()

        var picked: [Question] = []
        var seen = Set<String>()
        for pool in [due, unanswered, fallback] {
            for q in pool where picked.count < count && !seen.contains(q.id) {
                picked.append(q)
                seen.insert(q.id)
            }
        }
        guard !picked.isEmpty else { return }
        Haptics.tap()
        activeQuiz = QuizSession(mode: .dailyMix, questions: picked)
    }

    func startReviewSession(limit: Int = 10) {
        let qs = Array(dueQuestions.shuffled().prefix(limit))
        guard !qs.isEmpty else { return }
        Haptics.tap()
        activeQuiz = QuizSession(mode: .review, questions: qs)
    }

    func startTrackPractice(_ track: Track, count: Int = 8) {
        guard let bundle = content?.bundle else { return }
        let trackQuestions = bundle.questions.filter { $0.track == track.id }
        let unanswered = trackQuestions.filter { progress.answers[$0.id] == nil }.shuffled()
        let rest = trackQuestions.filter { progress.answers[$0.id] != nil }.shuffled()
        let picked = Array((unanswered + rest).prefix(count))
        guard !picked.isEmpty else { return }
        Haptics.tap()
        activeQuiz = QuizSession(mode: .track(track), questions: picked)
    }

    func startLessonPractice(_ lesson: Lesson) {
        guard let content else { return }
        let picked = lesson.practice.compactMap { content.questionById[$0] }
        guard !picked.isEmpty else { return }
        Haptics.tap()
        activeQuiz = QuizSession(mode: .lessonPractice(lesson), questions: picked)
    }

    func startDiagnostic() {
        guard let bundle = content?.bundle else { return }
        let picked = DiagnosticEngine.selectQuestions(from: bundle)
        guard !picked.isEmpty else { return }
        Haptics.tap()
        activeQuiz = QuizSession(mode: .diagnostic, questions: picked)
    }

    func recordAnswer(questionId: String, correct: Bool) async {
        let wasGoalMet = progress.streak.dailyAnsweredCount >= progress.streak.dailyGoal
        if let updated = try? await store.recordAnswer(questionId: questionId, correct: correct, today: todayKey) {
            progress = updated
            let isGoalMetNow = updated.streak.dailyAnsweredCount >= updated.streak.dailyGoal
            if !wasGoalMet && isGoalMetNow {
                Task {
                    try? await Task.sleep(for: .milliseconds(320))
                    Haptics.milestone()
                    SoundService.shared.play(.streakGoal)
                }
            }
            syncWidgetAndNotifications()
            if isTelegramLinked {
                Task { await syncWithTelegram(silent: true) }
            }
        }
    }

    func toggleLessonRead(_ lessonId: String) async {
        let wasRead = progress.readLessons.contains(lessonId)
        if let updated = try? await store.toggleLessonRead(lessonId, today: todayKey) {
            progress = updated
            if !wasRead && updated.readLessons.contains(lessonId) {
                Haptics.success()
                SoundService.shared.play(.lessonRead)
            } else {
                Haptics.select()
            }
            syncWidgetAndNotifications()
            if isTelegramLinked {
                Task { await syncWithTelegram(silent: true) }
            }
        }
    }

    func markLessonRead(_ lessonId: String) async {
        let wasRead = progress.readLessons.contains(lessonId)
        if let updated = try? await store.markLessonRead(lessonId, today: todayKey) {
            progress = updated
            if !wasRead {
                SoundService.shared.play(.lessonRead)
            }
            syncWidgetAndNotifications()
            if isTelegramLinked {
                Task { await syncWithTelegram(silent: true) }
            }
        }
    }

    func recordQuizCompletion(perfect: Bool) async {
        if let updated = try? await store.recordQuizCompletion(perfect: perfect) {
            progress = updated
            syncWidgetAndNotifications()
        }
    }

    func setDisplayName(_ name: String) async {
        if let updated = try? await store.updateDisplayName(name) {
            progress = updated
        }
    }

    func completeOnboarding(
        displayName: String,
        avatar: String,
        dailyGoal: Int,
        profession: ProfessionId = .ux
    ) async {
        Haptics.milestone()
        SoundService.shared.play(.lessonComplete)
        if let updated = try? await store.completeOnboarding(
            displayName: displayName,
            avatar: avatar,
            dailyGoal: dailyGoal,
            profession: profession
        ) {
            progress = updated
            if let loaded = try? ContentRepository.loadBundled(
                languageCode: updated.language.resolvedCode,
                profession: updated.profession
            ) {
                content = loaded
                SpotlightIndexer.indexLessons(loaded.bundle.lessons, trackById: loaded.trackById)
            }
            syncWidgetAndNotifications()
        }
    }

    func setProfession(_ profession: ProfessionId) async {
        guard profession != progress.profession else { return }
        Haptics.select()
        if let updated = try? await store.setProfession(profession) {
            progress = updated
            if let loaded = try? ContentRepository.loadBundled(
                languageCode: updated.language.resolvedCode,
                profession: updated.profession
            ) {
                content = loaded
                SpotlightIndexer.indexLessons(loaded.bundle.lessons, trackById: loaded.trackById)
            }
            syncWidgetAndNotifications()
            if let token = KeychainTokenStore.load() {
                Task { await TelegramSyncService.updateProfession(profession.rawValue, token: token) }
            }
        }
    }

    func saveDiagnostic(_ summary: DiagnosticSummary) async {
        let record = DiagnosticRecord(
            completedAt: .now,
            pct: summary.pct,
            levelTitle: summary.levelTitle,
            axisScores: Dictionary(uniqueKeysWithValues: summary.axes.map { ($0.id, $0.pct) }),
            recommendedStageId: summary.recommendedStage?.id,
            recommendedTrackId: summary.recommendedTrack
        )
        if let updated = try? await store.saveDiagnostic(record) {
            progress = updated
        }
    }

    func setReminder(enabled: Bool, hour: Int, minute: Int) async {
        var finalEnabled = enabled
        if enabled {
            let granted = await NotificationService.requestAuthorization()
            if !granted { finalEnabled = false }
        }
        if let updated = try? await store.updateReminder(enabled: finalEnabled, hour: hour, minute: minute) {
            progress = updated
            syncWidgetAndNotifications()
        }
    }

    func setDailyGoal(_ goal: Int) async {
        if let updated = try? await store.updateDailyGoal(goal) {
            progress = updated
            syncWidgetAndNotifications()
        }
    }

    func setKeglAvatar(_ avatar: String) async {
        Haptics.select()
        if let updated = try? await store.updateKeglAvatar(avatar) {
            progress = updated
        }
    }

    func setCustomAvatar(data: Data) async {
        guard CustomAvatarStorage.save(data) else { return }
        customAvatarImage = CustomAvatarStorage.loadImage()
        await setKeglAvatar("custom")
    }

    func setAppearance(_ appearance: AppAppearance) async {
        Haptics.select()
        if let updated = try? await store.updateAppearance(appearance) {
            progress = updated
        }
    }

    func setSoundsEnabled(_ enabled: Bool) async {
        Haptics.select()
        SoundService.shared.isEnabled = enabled
        if enabled {
            SoundService.shared.play(.correct)
        }
        if let updated = try? await store.updateSoundsEnabled(enabled) {
            progress = updated
        }
    }

    func setLanguage(_ language: AppLanguage) async {
        Haptics.select()
        if let updated = try? await store.updateLanguage(language) {
            progress = updated
            if let loaded = try? ContentRepository.loadBundled(
                languageCode: updated.language.resolvedCode,
                profession: updated.profession
            ) {
                content = loaded
                SpotlightIndexer.indexLessons(loaded.bundle.lessons, trackById: loaded.trackById)
            }
            syncWidgetAndNotifications()
        }
    }

    func cycleAppearance() async {
        let next: AppAppearance = switch progress.appearance {
        case .system: .dark
        case .dark: .light
        case .light: .system
        }
        await setAppearance(next)
    }

    func resetProgress() async {
        if let updated = try? await store.resetAll() {
            progress = updated
            SoundService.shared.isEnabled = updated.soundsEnabled
            syncWidgetAndNotifications()
        }
    }

    func handleSpotlightActivity(_ activity: NSUserActivity) {
        guard let lessonId = SpotlightIndexer.lessonId(from: activity),
              let lesson = content?.lessonById[lessonId] else { return }
        deepLinkedLesson = lesson
    }

    func handleURL(_ url: URL) {
        guard url.scheme == "molti" || url.scheme == "uxtrainer" else { return }
        if url.host == "review" {
            startReviewSession()
        } else if url.host == "daily" {
            startDailyMix()
        } else if url.host == "calendar" {
            selectedTab = .progress
            showCalendarSheet = true
        } else if url.host == "link",
                  let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
                  let code = comps.queryItems?.first(where: { $0.name == "code" })?.value {
            showSettingsSheet = true
            Task { await linkWithTelegram(code: code) }
        } else if url.host == "lesson", let id = url.pathComponents.dropFirst().first,
                  let lesson = content?.lessonById[id] {
            deepLinkedLesson = lesson
        }
    }

    func linkWithTelegram(code: String) async {
        let digits = code.filter(\.isNumber)
        guard digits.count == 6 else {
            syncError = "Введи 6-значный код из бота."
            return
        }
        isSyncing = true
        syncError = nil
        defer { isSyncing = false }

        do {
            let res = try await TelegramSyncService.exchange(code: digits)
            KeychainTokenStore.save(res.token)
            Haptics.success()
            await syncWithTelegram(silent: false)
        } catch {
            Haptics.error()
            syncError = error.localizedDescription
        }
    }

    func syncWithTelegram(silent: Bool = false) async {
        guard let token = KeychainTokenStore.load() else { return }
        if !silent {
            isSyncing = true
            syncError = nil
        }
        defer {
            if !silent { isSyncing = false }
        }

        do {
            let prevProfession = progress.profession
            let remote = try await TelegramSyncService.sync(progress: progress, token: token)
            let remoteProfession = remote.profession.flatMap { ProfessionId(rawValue: $0) }
            if let merged = try? await store.applyRemoteSync(
                firstName: remote.firstName,
                username: remote.username,
                streakCurrent: remote.streak.current,
                streakBest: remote.streak.best,
                lastActiveDate: remote.streak.lastActiveDate,
                freezesAvailable: remote.streak.freezesAvailable,
                answers: remote.answers,
                readLessons: remote.readLessons,
                dailyHistory: remote.dailyHistory,
                profession: remoteProfession
            ) {
                progress = merged
                if merged.profession != prevProfession,
                   let loaded = try? ContentRepository.loadBundled(
                       languageCode: merged.language.resolvedCode,
                       profession: merged.profession
                   ) {
                    content = loaded
                    SpotlightIndexer.indexLessons(loaded.bundle.lessons, trackById: loaded.trackById)
                }
                syncWidgetAndNotifications()
            }
            if !silent { Haptics.success() }
        } catch TelegramSyncError.unauthorized {
            KeychainTokenStore.clear()
            if let cleared = try? await store.clearTelegramLink() {
                progress = cleared
            }
            if !silent {
                Haptics.error()
                syncError = TelegramSyncError.unauthorized.errorDescription
            }
        } catch {
            if !silent {
                Haptics.error()
                syncError = error.localizedDescription
            }
        }
    }

    func unlinkTelegram() async {
        if let token = KeychainTokenStore.load() {
            await TelegramSyncService.logout(token: token)
        }
        KeychainTokenStore.clear()
        if let cleared = try? await store.clearTelegramLink() {
            progress = cleared
        }
        syncError = nil
        Haptics.select()
    }

    private func syncWidgetAndNotifications() {
        let nextTitle = nextRoadmapStep?.lesson.title ?? tr("Все уроки пройдены!", "All lessons completed!")
        let totalLessons = content?.bundle.lessons.count ?? 174
        // Keep last 45 days of activity for the large calendar widget
        let cutoff = DateKey.addDays(todayKey, -45)
        let recentHistory = progress.dailyHistory.filter { $0.key >= cutoff }
        let snapshot = WidgetSnapshot(
            streakDays: progress.streak.current,
            bestStreak: progress.streak.best,
            freezesAvailable: progress.streak.freezesAvailable,
            dailyAnswered: progress.streak.dailyAnsweredCount,
            dailyGoal: progress.streak.dailyGoal,
            dueReviews: dueQuestions.count,
            readLessonsCount: progress.readLessons.count,
            totalLessonsCount: totalLessons,
            nextLessonTitle: nextTitle,
            dailyHistory: recentHistory,
            languageCode: lang,
            updatedAt: .now
        )
        snapshot.saveShared()
        WidgetCenter.shared.reloadTimelines(ofKind: "design.tyncherov.uxtrainer.widget.kegl")
        WidgetCenter.shared.reloadTimelines(ofKind: "design.tyncherov.uxtrainer.widget.calendar")
        WidgetCenter.shared.reloadAllTimelines()

        Task {
            await NotificationService.scheduleDailyReminder(
                enabled: progress.remindersEnabled,
                hour: progress.reminderHour,
                minute: progress.reminderMinute,
                streakDays: progress.streak.current,
                dueReviews: dueQuestions.count,
                languageCode: lang
            )
        }
    }
}
