import Foundation

public enum AchievementTone: String, Sendable, Equatable {
    case amber
    case accent
    case success
    case indigo
    case coral
}

public struct Achievement: Sendable, Identifiable, Equatable {
    public let id: String
    public let icon: String
    public let tone: AchievementTone
    public let title: String
    public let description: String
    public let current: Int
    public let target: Int
    public let isUnlocked: Bool

    public var progress: Double {
        guard target > 0 else { return isUnlocked ? 1 : 0 }
        return min(1.0, Double(current) / Double(target))
    }
}

public enum AchievementEngine {
    public static func evaluate(
        progress: UserProgress,
        bundle: ContentBundle?,
        lang: String = "ru"
    ) -> [Achievement] {
        let isEn = lang == "en"
        let bestStreak = max(progress.streak.current, progress.streak.best)
        let bestPerfect = max(progress.perfectQuizStreak, progress.bestPerfectQuizStreak)
        let totalCorrect = progress.answers.values.reduce(0) { $0 + $1.correctTotal }
        let readCount = progress.readLessons.count
        let completedTracks: Int = {
            guard let bundle else { return 0 }
            let byTrack = Dictionary(grouping: bundle.lessons, by: \.track)
            return bundle.tracks.filter { track in
                let ls = byTrack[track.id] ?? []
                return !ls.isEmpty && ls.allSatisfy { progress.readLessons.contains($0.id) }
            }.count
        }()
        let examDone = progress.lastDiagnostic != nil ? 1 : 0

        func make(
            _ id: String,
            icon: String,
            tone: AchievementTone,
            ruTitle: String,
            enTitle: String,
            ruDesc: String,
            enDesc: String,
            current: Int,
            target: Int
        ) -> Achievement {
            Achievement(
                id: id,
                icon: icon,
                tone: tone,
                title: isEn ? enTitle : ruTitle,
                description: isEn ? enDesc : ruDesc,
                current: min(current, target),
                target: target,
                isUnlocked: current >= target
            )
        }

        return [
            make("streak_3", icon: "flame.fill", tone: .amber,
                 ruTitle: "Первая искра", enTitle: "First Spark",
                 ruDesc: "3 дня занятий подряд", enDesc: "3-day practice streak",
                 current: bestStreak, target: 3),
            make("streak_7", icon: "flame.circle.fill", tone: .amber,
                 ruTitle: "Неделя в ритме", enTitle: "Week in Rhythm",
                 ruDesc: "7 дней подряд без пропусков", enDesc: "7 days in a row",
                 current: bestStreak, target: 7),
            make("streak_14", icon: "bolt.shield.fill", tone: .coral,
                 ruTitle: "Железная привычка", enTitle: "Iron Habit",
                 ruDesc: "14 дней практики подряд", enDesc: "14-day practice streak",
                 current: bestStreak, target: 14),
            make("streak_30", icon: "crown.fill", tone: .amber,
                 ruTitle: "Месяц в деле", enTitle: "30-Day Master",
                 ruDesc: "30 дней подряд в тренажёре", enDesc: "30 days in a row",
                 current: bestStreak, target: 30),

            make("perfect_1", icon: "checkmark.seal.fill", tone: .success,
                 ruTitle: "Чистый проход", enTitle: "Clean Sweep",
                 ruDesc: "Пройди тест на 100%", enDesc: "Finish a quiz with 100%",
                 current: progress.perfectQuizzesCount, target: 1),
            make("perfect_streak_3", icon: "scope", tone: .success,
                 ruTitle: "Серия снайпера", enTitle: "Sharpshooter",
                 ruDesc: "3 теста подряд без ошибок", enDesc: "3 flawless quizzes in a row",
                 current: bestPerfect, target: 3),
            make("perfect_streak_5", icon: "sparkles", tone: .indigo,
                 ruTitle: "Идеальная пятёрка", enTitle: "Flawless Five",
                 ruDesc: "5 тестов подряд без ошибок", enDesc: "5 flawless quizzes in a row",
                 current: bestPerfect, target: 5),

            make("track_master_1", icon: "star.fill", tone: .accent,
                 ruTitle: "Знаток темы", enTitle: "Topic Finisher",
                 ruDesc: "Прочитай все уроки 1 темы", enDesc: "Read all lessons in 1 topic",
                 current: completedTracks, target: 1),
            make("track_master_5", icon: "rosette", tone: .indigo,
                 ruTitle: "Широкий кругозор", enTitle: "5 Topics Mastered",
                 ruDesc: "Закрой полностью 5 тем", enDesc: "Complete 5 full topics",
                 current: completedTracks, target: 5),
            make("lessons_25", icon: "book.closed.fill", tone: .accent,
                 ruTitle: "Книжный червь", enTitle: "Avid Reader",
                 ruDesc: "Прочитай 25 уроков учебника", enDesc: "Read 25 textbook lessons",
                 current: readCount, target: 25),
            make("answers_100", icon: "brain.head.profile", tone: .success,
                 ruTitle: "Сотня решений", enTitle: "100 Correct",
                 ruDesc: "Дай 100 верных ответов", enDesc: "Reach 100 correct answers",
                 current: totalCorrect, target: 100),
            make("theory_exam", icon: "hexagon.fill", tone: .indigo,
                 ruTitle: "Экзамен сдан", enTitle: "Theory Tested",
                 ruDesc: "Пройди экзамен на 50 вопросов", enDesc: "Complete the 50-question Theory Exam",
                 current: examDone, target: 1),
        ]
    }
}
