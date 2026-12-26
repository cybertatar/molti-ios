import Foundation

public enum AppLanguage: String, Codable, Sendable, CaseIterable, Identifiable {
    case system
    case ru
    case en

    public var id: String { rawValue }

    public var resolvedCode: String {
        switch self {
        case .ru:
            return "ru"
        case .en:
            return "en"
        case .system:
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
            return preferred.hasPrefix("ru") ? "ru" : "en"
        }
    }

    public func title(in lang: String) -> String {
        switch self {
        case .system: lang == "en" ? "System" : "Система"
        case .ru: "Русский"
        case .en: "English"
        }
    }
}

public enum AppAppearance: String, Codable, Sendable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    public var id: String { rawValue }

    public var title: String {
        title(in: "ru")
    }

    public func title(in lang: String) -> String {
        switch self {
        case .system: lang == "en" ? "System" : "Система"
        case .light: lang == "en" ? "Light" : "Светлая"
        case .dark: lang == "en" ? "Dark" : "Тёмная"
        }
    }
}

public struct DayActivity: Codable, Sendable, Equatable {
    public let date: String
    public var answers: Int
    public var correct: Int
    public var active: Bool
    public var frozen: Bool

    public init(
        date: String,
        answers: Int = 0,
        correct: Int = 0,
        active: Bool = false,
        frozen: Bool = false
    ) {
        self.date = date
        self.answers = answers
        self.correct = correct
        self.active = active
        self.frozen = frozen
    }
}

public struct AnswerState: Codable, Sendable, Equatable {
    public var attempts: Int
    public var correctTotal: Int
    public var lastCorrect: Bool
    public var box: Int
    public var dueDate: String?

    public init(
        attempts: Int = 0,
        correctTotal: Int = 0,
        lastCorrect: Bool = false,
        box: Int = 0,
        dueDate: String? = nil
    ) {
        self.attempts = attempts
        self.correctTotal = correctTotal
        self.lastCorrect = lastCorrect
        self.box = box
        self.dueDate = dueDate
    }
}

public struct StreakState: Codable, Sendable, Equatable {
    public var current: Int
    public var best: Int
    public var lastActiveDate: String?
    public var freezesAvailable: Int
    public var freezeUsedOnDate: String?
    public var dailyAnsweredCount: Int
    public var dailyGoal: Int
    public var dailyDate: String?

    public init(
        current: Int = 0,
        best: Int = 0,
        lastActiveDate: String? = nil,
        freezesAvailable: Int = 1,
        freezeUsedOnDate: String? = nil,
        dailyAnsweredCount: Int = 0,
        dailyGoal: Int = 5,
        dailyDate: String? = nil
    ) {
        self.current = current
        self.best = best
        self.lastActiveDate = lastActiveDate
        self.freezesAvailable = freezesAvailable
        self.freezeUsedOnDate = freezeUsedOnDate
        self.dailyAnsweredCount = dailyAnsweredCount
        self.dailyGoal = dailyGoal
        self.dailyDate = dailyDate
    }
}

public struct DiagnosticRecord: Codable, Sendable, Equatable {
    public let completedAt: Date
    public let pct: Int
    public let levelTitle: String
    public let axisScores: [String: Int]
    public let recommendedStageId: String?
    public let recommendedTrackId: String

    public init(
        completedAt: Date = .now,
        pct: Int,
        levelTitle: String,
        axisScores: [String: Int],
        recommendedStageId: String?,
        recommendedTrackId: String
    ) {
        self.completedAt = completedAt
        self.pct = pct
        self.levelTitle = levelTitle
        self.axisScores = axisScores
        self.recommendedStageId = recommendedStageId
        self.recommendedTrackId = recommendedTrackId
    }
}

public struct UserProgress: Codable, Sendable, Equatable {
    public var answers: [String: AnswerState]
    public var readLessons: Set<String>
    public var streak: StreakState
    public var dailyHistory: [String: DayActivity]
    public var lastDiagnostic: DiagnosticRecord?
    public var remindersEnabled: Bool
    public var reminderHour: Int
    public var reminderMinute: Int
    public var soundsEnabled: Bool
    public var keglAvatar: String
    public var displayName: String
    public var hasCompletedOnboarding: Bool
    public var appearance: AppAppearance
    public var language: AppLanguage
    public var profession: ProfessionId
    public var perfectQuizStreak: Int
    public var bestPerfectQuizStreak: Int
    public var completedQuizzesCount: Int
    public var perfectQuizzesCount: Int
    public var telegramFirstName: String?
    public var telegramUsername: String?
    public var lastSyncedAt: Date?

    public init(
        answers: [String: AnswerState] = [:],
        readLessons: Set<String> = [],
        streak: StreakState = StreakState(),
        dailyHistory: [String: DayActivity] = [:],
        lastDiagnostic: DiagnosticRecord? = nil,
        remindersEnabled: Bool = false,
        reminderHour: Int = 20,
        reminderMinute: Int = 0,
        soundsEnabled: Bool = true,
        keglAvatar: String = "KeglMint",
        displayName: String = "",
        hasCompletedOnboarding: Bool = false,
        appearance: AppAppearance = .system,
        language: AppLanguage = .system,
        profession: ProfessionId = .ux,
        perfectQuizStreak: Int = 0,
        bestPerfectQuizStreak: Int = 0,
        completedQuizzesCount: Int = 0,
        perfectQuizzesCount: Int = 0,
        telegramFirstName: String? = nil,
        telegramUsername: String? = nil,
        lastSyncedAt: Date? = nil
    ) {
        self.answers = answers
        self.readLessons = readLessons
        self.streak = streak
        self.dailyHistory = dailyHistory
        self.lastDiagnostic = lastDiagnostic
        self.remindersEnabled = remindersEnabled
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.soundsEnabled = soundsEnabled
        self.keglAvatar = keglAvatar
        self.displayName = displayName
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.appearance = appearance
        self.language = language
        self.profession = profession
        self.perfectQuizStreak = perfectQuizStreak
        self.bestPerfectQuizStreak = bestPerfectQuizStreak
        self.completedQuizzesCount = completedQuizzesCount
        self.perfectQuizzesCount = perfectQuizzesCount
        self.telegramFirstName = telegramFirstName
        self.telegramUsername = telegramUsername
        self.lastSyncedAt = lastSyncedAt
    }

    private enum CodingKeys: String, CodingKey {
        case answers, readLessons, streak, dailyHistory, lastDiagnostic
        case remindersEnabled, reminderHour, reminderMinute, soundsEnabled, keglAvatar
        case displayName, hasCompletedOnboarding, appearance, language, profession
        case perfectQuizStreak, bestPerfectQuizStreak, completedQuizzesCount, perfectQuizzesCount
        case telegramFirstName, telegramUsername, lastSyncedAt
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        answers = try c.decodeIfPresent([String: AnswerState].self, forKey: .answers) ?? [:]
        readLessons = try c.decodeIfPresent(Set<String>.self, forKey: .readLessons) ?? []
        streak = try c.decodeIfPresent(StreakState.self, forKey: .streak) ?? StreakState()
        dailyHistory = try c.decodeIfPresent([String: DayActivity].self, forKey: .dailyHistory) ?? [:]
        lastDiagnostic = try c.decodeIfPresent(DiagnosticRecord.self, forKey: .lastDiagnostic)
        remindersEnabled = try c.decodeIfPresent(Bool.self, forKey: .remindersEnabled) ?? false
        reminderHour = try c.decodeIfPresent(Int.self, forKey: .reminderHour) ?? 20
        reminderMinute = try c.decodeIfPresent(Int.self, forKey: .reminderMinute) ?? 0
        soundsEnabled = try c.decodeIfPresent(Bool.self, forKey: .soundsEnabled) ?? true
        keglAvatar = try c.decodeIfPresent(String.self, forKey: .keglAvatar) ?? "KeglMint"
        displayName = try c.decodeIfPresent(String.self, forKey: .displayName) ?? ""
        hasCompletedOnboarding = try c.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? (!answers.isEmpty || !readLessons.isEmpty)
        appearance = try c.decodeIfPresent(AppAppearance.self, forKey: .appearance) ?? .system
        language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .system
        profession = try c.decodeIfPresent(ProfessionId.self, forKey: .profession) ?? .ux
        perfectQuizStreak = try c.decodeIfPresent(Int.self, forKey: .perfectQuizStreak) ?? 0
        bestPerfectQuizStreak = try c.decodeIfPresent(Int.self, forKey: .bestPerfectQuizStreak) ?? 0
        completedQuizzesCount = try c.decodeIfPresent(Int.self, forKey: .completedQuizzesCount) ?? 0
        perfectQuizzesCount = try c.decodeIfPresent(Int.self, forKey: .perfectQuizzesCount) ?? 0
        telegramFirstName = try c.decodeIfPresent(String.self, forKey: .telegramFirstName)
        telegramUsername = try c.decodeIfPresent(String.self, forKey: .telegramUsername)
        lastSyncedAt = try c.decodeIfPresent(Date.self, forKey: .lastSyncedAt)
    }
}

public struct WidgetSnapshot: Codable, Sendable, Equatable {
    public let streakDays: Int
    public let bestStreak: Int
    public let freezesAvailable: Int
    public let dailyAnswered: Int
    public let dailyGoal: Int
    public let dueReviews: Int
    public let readLessonsCount: Int
    public let totalLessonsCount: Int
    public let nextLessonTitle: String
    public let dailyHistory: [String: DayActivity]
    public let languageCode: String
    public let updatedAt: Date

    public static let appGroupIdentifier = "group.design.tyncherov.molti"
    public static let storageKey = "uxtrainer.widget.snapshot.v1"

    public init(
        streakDays: Int = 0,
        bestStreak: Int = 0,
        freezesAvailable: Int = 1,
        dailyAnswered: Int = 0,
        dailyGoal: Int = 5,
        dueReviews: Int = 0,
        readLessonsCount: Int = 0,
        totalLessonsCount: Int = 174,
        nextLessonTitle: String = "Начни первую тренировку",
        dailyHistory: [String: DayActivity] = [:],
        languageCode: String = AppLanguage.system.resolvedCode,
        updatedAt: Date = .now
    ) {
        self.streakDays = streakDays
        self.bestStreak = bestStreak
        self.freezesAvailable = freezesAvailable
        self.dailyAnswered = dailyAnswered
        self.dailyGoal = dailyGoal
        self.dueReviews = dueReviews
        self.readLessonsCount = readLessonsCount
        self.totalLessonsCount = totalLessonsCount
        self.nextLessonTitle = nextLessonTitle
        self.dailyHistory = dailyHistory
        self.languageCode = languageCode
        self.updatedAt = updatedAt
    }

    private enum CodingKeys: String, CodingKey {
        case streakDays, bestStreak, freezesAvailable, dailyAnswered, dailyGoal
        case dueReviews, readLessonsCount, totalLessonsCount, nextLessonTitle
        case dailyHistory, languageCode, updatedAt
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        streakDays = try c.decodeIfPresent(Int.self, forKey: .streakDays) ?? 0
        bestStreak = try c.decodeIfPresent(Int.self, forKey: .bestStreak) ?? streakDays
        freezesAvailable = try c.decodeIfPresent(Int.self, forKey: .freezesAvailable) ?? 1
        dailyAnswered = try c.decodeIfPresent(Int.self, forKey: .dailyAnswered) ?? 0
        dailyGoal = try c.decodeIfPresent(Int.self, forKey: .dailyGoal) ?? 5
        dueReviews = try c.decodeIfPresent(Int.self, forKey: .dueReviews) ?? 0
        readLessonsCount = try c.decodeIfPresent(Int.self, forKey: .readLessonsCount) ?? 0
        totalLessonsCount = try c.decodeIfPresent(Int.self, forKey: .totalLessonsCount) ?? 174
        nextLessonTitle = try c.decodeIfPresent(String.self, forKey: .nextLessonTitle) ?? "Начни первую тренировку"
        dailyHistory = try c.decodeIfPresent([String: DayActivity].self, forKey: .dailyHistory) ?? [:]
        languageCode = try c.decodeIfPresent(String.self, forKey: .languageCode) ?? AppLanguage.system.resolvedCode
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? .now
    }

    private static var sharedFileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)?
            .appendingPathComponent("widget_snapshot.json")
    }

    public static func loadShared() -> WidgetSnapshot {
        // 1. Prefer atomic shared App Group file (most reliable across App + WidgetKit processes)
        if let fileURL = sharedFileURL,
           let data = try? Data(contentsOf: fileURL),
           let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) {
            return snapshot
        }
        // 2. Fallback to App Group UserDefaults, then standard UserDefaults
        for defaults in [UserDefaults(suiteName: appGroupIdentifier), UserDefaults.standard].compactMap({ $0 }) {
            if let data = defaults.data(forKey: storageKey),
               let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) {
                return snapshot
            }
        }
        return WidgetSnapshot()
    }

    public func saveShared() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        if let fileURL = Self.sharedFileURL {
            try? data.write(to: fileURL, options: .atomic)
        }
        if let groupDefaults = UserDefaults(suiteName: Self.appGroupIdentifier) {
            groupDefaults.set(data, forKey: Self.storageKey)
            groupDefaults.synchronize()
        }
        UserDefaults.standard.set(data, forKey: Self.storageKey)
    }
}
