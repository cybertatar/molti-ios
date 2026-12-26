import Foundation

public actor ProgressStore {
    private var progress: UserProgress
    private let fileURL: URL

    public init(directory: URL? = nil, filename: String = "uxtrainer_progress.json") {
        let baseDir = directory
            ?? FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: WidgetSnapshot.appGroupIdentifier)
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory

        self.fileURL = baseDir.appendingPathComponent(filename)
        self.progress = Self.loadSynchronously(from: fileURL)
    }

    public func current() -> UserProgress {
        progress
    }

    public func recordAnswer(questionId: String, correct: Bool, today: String = DateKey.string()) throws -> UserProgress {
        progress.answers[questionId] = SpacedRepetitionEngine.applyAnswer(
            prev: progress.answers[questionId],
            correct: correct,
            today: today
        )
        let prevFreeze = progress.streak.freezeUsedOnDate
        progress.streak = StreakEngine.recordActivity(state: progress.streak, today: today)

        // If a freeze was just consumed for yesterday, mark it in dailyHistory
        if let frozenDate = progress.streak.freezeUsedOnDate, frozenDate != prevFreeze {
            var fDay = progress.dailyHistory[frozenDate] ?? DayActivity(date: frozenDate)
            fDay.frozen = true
            progress.dailyHistory[frozenDate] = fDay
        }

        // Update today's activity
        var day = progress.dailyHistory[today] ?? DayActivity(date: today)
        day.answers += 1
        if correct { day.correct += 1 }
        day.active = true
        progress.dailyHistory[today] = day

        try persist()
        return progress
    }

    public func toggleLessonRead(_ lessonId: String, today: String = DateKey.string()) throws -> UserProgress {
        if progress.readLessons.contains(lessonId) {
            progress.readLessons.remove(lessonId)
        } else {
            progress.readLessons.insert(lessonId)
            recordLessonActivity(today: today)
        }
        try persist()
        return progress
    }

    public func markLessonRead(_ lessonId: String, today: String = DateKey.string()) throws -> UserProgress {
        let inserted = progress.readLessons.insert(lessonId).inserted
        if inserted {
            recordLessonActivity(today: today)
        }
        try persist()
        return progress
    }

    private func recordLessonActivity(today: String) {
        let prevFreeze = progress.streak.freezeUsedOnDate
        progress.streak = StreakEngine.recordActivity(state: progress.streak, today: today)
        if let frozenDate = progress.streak.freezeUsedOnDate, frozenDate != prevFreeze {
            var fDay = progress.dailyHistory[frozenDate] ?? DayActivity(date: frozenDate)
            fDay.frozen = true
            progress.dailyHistory[frozenDate] = fDay
        }
        var day = progress.dailyHistory[today] ?? DayActivity(date: today)
        day.active = true
        progress.dailyHistory[today] = day
    }

    public func saveDiagnostic(_ record: DiagnosticRecord) throws -> UserProgress {
        progress.lastDiagnostic = record
        try persist()
        return progress
    }

    public func updateReminder(enabled: Bool, hour: Int, minute: Int) throws -> UserProgress {
        progress.remindersEnabled = enabled
        progress.reminderHour = hour
        progress.reminderMinute = minute
        try persist()
        return progress
    }

    public func updateDailyGoal(_ goal: Int) throws -> UserProgress {
        progress.streak.dailyGoal = max(1, min(30, goal))
        try persist()
        return progress
    }

    public func updateKeglAvatar(_ name: String) throws -> UserProgress {
        progress.keglAvatar = name
        try persist()
        return progress
    }

    public func updateAppearance(_ appearance: AppAppearance) throws -> UserProgress {
        progress.appearance = appearance
        try persist()
        return progress
    }

    public func updateSoundsEnabled(_ enabled: Bool) throws -> UserProgress {
        progress.soundsEnabled = enabled
        try persist()
        return progress
    }

    public func updateLanguage(_ language: AppLanguage) throws -> UserProgress {
        progress.language = language
        try persist()
        return progress
    }

    public func setProfession(_ profession: ProfessionId) throws -> UserProgress {
        progress.profession = profession
        try persist()
        return progress
    }

    public func updateDisplayName(_ name: String) throws -> UserProgress {
        progress.displayName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        try persist()
        return progress
    }

    public func completeOnboarding(
        displayName: String,
        avatar: String,
        dailyGoal: Int,
        profession: ProfessionId = .ux
    ) throws -> UserProgress {
        progress.displayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        progress.keglAvatar = avatar
        progress.streak.dailyGoal = max(1, min(30, dailyGoal))
        progress.profession = profession
        progress.hasCompletedOnboarding = true
        try persist()
        return progress
    }

    public func recordQuizCompletion(perfect: Bool) throws -> UserProgress {
        progress.completedQuizzesCount += 1
        if perfect {
            progress.perfectQuizzesCount += 1
            progress.perfectQuizStreak += 1
            progress.bestPerfectQuizStreak = max(progress.bestPerfectQuizStreak, progress.perfectQuizStreak)
        } else {
            progress.perfectQuizStreak = 0
        }
        try persist()
        return progress
    }

    public func applyRemoteSync(
        firstName: String?,
        username: String?,
        streakCurrent: Int,
        streakBest: Int,
        lastActiveDate: String?,
        freezesAvailable: Int,
        answers: [String: AnswerState],
        readLessons: [String],
        dailyHistory: [String: DayActivity],
        profession: ProfessionId? = nil,
        syncedAt: Date = .now
    ) throws -> UserProgress {
        progress.telegramFirstName = firstName
        progress.telegramUsername = username
        if let profession {
            progress.profession = profession
        }
        progress.lastSyncedAt = syncedAt

        for (qid, remote) in answers {
            if let local = progress.answers[qid] {
                let useRemote = remote.attempts >= local.attempts
                progress.answers[qid] = AnswerState(
                    attempts: max(local.attempts, remote.attempts),
                    correctTotal: max(local.correctTotal, remote.correctTotal),
                    lastCorrect: useRemote ? remote.lastCorrect : local.lastCorrect,
                    box: useRemote ? remote.box : local.box,
                    dueDate: useRemote ? remote.dueDate : local.dueDate
                )
            } else {
                progress.answers[qid] = remote
            }
        }

        progress.readLessons.formUnion(readLessons)

        for (date, remoteDay) in dailyHistory {
            if var localDay = progress.dailyHistory[date] {
                localDay.answers = max(localDay.answers, remoteDay.answers)
                localDay.correct = max(localDay.correct, remoteDay.correct)
                localDay.active = localDay.active || remoteDay.active
                localDay.frozen = localDay.frozen || remoteDay.frozen
                progress.dailyHistory[date] = localDay
            } else {
                progress.dailyHistory[date] = remoteDay
            }
        }

        progress.streak.current = max(progress.streak.current, streakCurrent)
        progress.streak.best = max(progress.streak.best, streakBest)
        progress.streak.freezesAvailable = max(progress.streak.freezesAvailable, freezesAvailable)
        if let lastActiveDate {
            if progress.streak.lastActiveDate == nil || lastActiveDate > (progress.streak.lastActiveDate ?? "") {
                progress.streak.lastActiveDate = lastActiveDate
            }
        }

        try persist()
        return progress
    }

    public func clearTelegramLink() throws -> UserProgress {
        progress.telegramFirstName = nil
        progress.telegramUsername = nil
        progress.lastSyncedAt = nil
        try persist()
        return progress
    }

    public func resetAll() throws -> UserProgress {
        progress = UserProgress()
        try persist()
        return progress
    }

    private func persist() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(progress)
        try data.write(to: fileURL, options: .atomic)
    }

    private static func loadSynchronously(from url: URL) -> UserProgress {
        guard let data = try? Data(contentsOf: url),
              var decoded = try? JSONDecoder().decode(UserProgress.self, from: data) else {
            return UserProgress()
        }
        // Backfill dailyHistory for existing users who answered before calendar tracking was added
        if let last = decoded.streak.lastActiveDate, decoded.dailyHistory[last] == nil {
            let count = max(1, decoded.streak.dailyAnsweredCount)
            decoded.dailyHistory[last] = DayActivity(
                date: last,
                answers: count,
                correct: count,
                active: true,
                frozen: false
            )
        }
        return decoded
    }
}
