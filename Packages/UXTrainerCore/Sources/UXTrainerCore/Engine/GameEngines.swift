import Foundation

public enum DateKey {
    public static func string(from date: Date = .now, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
    }

    public static func date(from key: String, calendar: Calendar = .current) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    public static func addDays(_ key: String, _ days: Int, calendar: Calendar = .current) -> String {
        guard let base = date(from: key, calendar: calendar),
              let shifted = calendar.date(byAdding: .day, value: days, to: base) else {
            return key
        }
        return string(from: shifted, calendar: calendar)
    }

    public static func daysBetween(_ start: String, _ end: String, calendar: Calendar = .current) -> Int {
        guard let d1 = date(from: start, calendar: calendar),
              let d2 = date(from: end, calendar: calendar) else {
            return 0
        }
        return calendar.dateComponents([.day], from: d1, to: d2).day ?? 0
    }
}

public enum SpacedRepetitionEngine {
    public static let reviewIntervals = [1, 3, 7]

    public static func applyAnswer(prev: AnswerState?, correct: Bool, today: String) -> AnswerState {
        let base = prev ?? AnswerState()
        var next = AnswerState(
            attempts: base.attempts + 1,
            correctTotal: base.correctTotal + (correct ? 1 : 0),
            lastCorrect: correct,
            box: base.box,
            dueDate: base.dueDate
        )
        if !correct {
            next.box = 0
            next.dueDate = DateKey.addDays(today, reviewIntervals[0])
        } else if base.dueDate != nil {
            next.box = base.box + 1
            next.dueDate = next.box < reviewIntervals.count ? DateKey.addDays(today, reviewIntervals[next.box]) : nil
        }
        return next
    }

    public static func isDue(_ state: AnswerState?, today: String) -> Bool {
        guard let dueDate = state?.dueDate else { return false }
        return dueDate <= today
    }

    public static func dueQuestions(
        from questions: [Question],
        answers: [String: AnswerState],
        today: String
    ) -> [Question] {
        questions.filter { isDue(answers[$0.id], today: today) }
    }
}

public enum StreakEngine {
    public static let maxFreezes = 3

    public static func recordActivity(state: StreakState, today: String) -> StreakState {
        var next = state

        if next.dailyDate != today {
            next.dailyDate = today
            next.dailyAnsweredCount = 1
        } else {
            next.dailyAnsweredCount += 1
        }

        guard let last = next.lastActiveDate else {
            next.current = 1
            next.best = max(next.best, 1)
            next.lastActiveDate = today
            return next
        }

        let gap = DateKey.daysBetween(last, today)
        if gap <= 0 {
            return next
        } else if gap == 1 {
            next.current += 1
            if next.current % 7 == 0 {
                next.freezesAvailable = min(maxFreezes, next.freezesAvailable + 1)
            }
        } else if gap == 2 && next.freezesAvailable > 0 {
            next.freezesAvailable -= 1
            next.freezeUsedOnDate = DateKey.addDays(last, 1)
            next.current += 1
        } else {
            next.current = 1
        }

        next.best = max(next.best, next.current)
        next.lastActiveDate = today
        return next
    }

    public static func normalized(state: StreakState, today: String) -> StreakState {
        var next = state
        if next.dailyDate != today {
            next.dailyAnsweredCount = 0
            next.dailyDate = today
        }
        guard let last = next.lastActiveDate else { return next }
        let gap = DateKey.daysBetween(last, today)
        if gap > 2 || (gap == 2 && next.freezesAvailable == 0) {
            next.current = 0
        }
        return next
    }
}

public enum QuestionEvaluator {
    public static func evaluateChoice(question: Question, selectedIndex: Int) -> Bool {
        question.correctIndex == selectedIndex
    }

    public static func evaluateMulti(question: Question, selectedIndices: Set<Int>) -> Bool {
        guard let correct = question.correctIndices else { return false }
        return Set(correct) == selectedIndices
    }

    public static func evaluateOrder(question: Question, orderedItems: [String]) -> Bool {
        guard let expected = question.items else { return false }
        return expected == orderedItems
    }

    public static func evaluateMatch(question: Question, assignments: [String: String]) -> Bool {
        guard let pairs = question.pairs else { return false }
        guard assignments.count == pairs.count else { return false }
        return pairs.allSatisfy { pair in
            pair.count == 2 && assignments[pair[0]] == pair[1]
        }
    }

    public static func evaluateSlider(question: Question, value: Double) -> Bool {
        guard let target = question.target, let tolerance = question.tolerance else { return false }
        return abs(value - target) <= tolerance + 1e-9
    }

    public static func evaluateHotspot(question: Question, tappedZone: String) -> Bool {
        question.zone == tappedZone
    }

    public static func evaluateSpot(question: Question, selectedZones: Set<String>) -> Bool {
        guard let expected = question.zones else { return false }
        return Set(expected) == selectedZones
    }
}

public struct DiagnosticAxisScore: Sendable, Identifiable, Equatable {
    public let id: String
    public let label: String
    public let shortLabel: String
    public let correct: Int
    public let total: Int
    public let pct: Int
}

public struct DiagnosticStageScore: Sendable, Identifiable, Equatable {
    public var id: String { stage.id }
    public let stage: RoadmapStage
    public let correct: Int
    public let total: Int
    public let pct: Int
}

public struct DiagnosticSummary: Sendable, Equatable {
    public let correct: Int
    public let total: Int
    public let pct: Int
    public let levelTitle: String
    public let levelSummary: String
    public let axes: [DiagnosticAxisScore]
    public let stages: [DiagnosticStageScore]
    public let strongest: DiagnosticAxisScore
    public let weakest: DiagnosticAxisScore
    public let recommendedStage: RoadmapStage?
    public let recommendedTrack: String
}

public enum QuizGrade: String, Sendable, Equatable {
    case excellent // 90...100%
    case good      // 70...89%
    case fair      // 50...69%
    case poor      // 0...49%

    public static func from(pct: Int) -> QuizGrade {
        if pct >= 90 { return .excellent }
        if pct >= 70 { return .good }
        if pct >= 50 { return .fair }
        return .poor
    }

    public var isHappyKegl: Bool {
        self == .excellent || self == .good
    }

    public func title(lang: String) -> String {
        let isEn = lang == "en"
        switch self {
        case .excellent: return isEn ? "Excellent" : "Отлично"
        case .good: return isEn ? "Good" : "Хорошо"
        case .fair: return isEn ? "Fair" : "Удовлетворительно"
        case .poor: return isEn ? "Needs work" : "Плохо"
        }
    }

    public var rangeLabel: String {
        switch self {
        case .excellent: "90–100%"
        case .good: "70–89%"
        case .fair: "50–69%"
        case .poor: "0–49%"
        }
    }
}

public enum DiagnosticEngine {
    /// Serious 50-question UX Theory Exam spanning all 25 tracks (2 questions per track).
    public static let examQuestionCount = 50

    public static func selectQuestions(from bundle: ContentBundle) -> [Question] {
        var picked: [Question] = []
        var usedIds = Set<String>()

        // Pick 2 questions from every single track (25 tracks * 2 = 50 questions)
        let byTrack = Dictionary(grouping: bundle.questions, by: \.track)
        for track in bundle.tracks {
            let candidates = (byTrack[track.id] ?? []).shuffled()
            // Prefer mixing a non-choice mechanic with a choice question when available
            let interactive = candidates.filter { $0.kind != .choice }
            let choice = candidates.filter { $0.kind == .choice }
            var trackPick: [Question] = []
            if let first = interactive.first {
                trackPick.append(first)
                usedIds.insert(first.id)
            }
            for q in (choice + interactive) where trackPick.count < 2 && !usedIds.contains(q.id) {
                trackPick.append(q)
                usedIds.insert(q.id)
            }
            picked.append(contentsOf: trackPick)
        }

        if picked.count < examQuestionCount {
            let extras = bundle.questions.filter { !usedIds.contains($0.id) }.shuffled()
            picked.append(contentsOf: extras.prefix(examQuestionCount - picked.count))
        }

        return Array(picked.prefix(examQuestionCount)).shuffled()
    }

    public static func score(
        bundle: ContentBundle,
        tracks: [String],
        answers: [Bool],
        lang: String = "ru"
    ) -> DiagnosticSummary {
        var axisByTrack: [String: String] = [:]
        for axis in bundle.diagnosticAxes {
            for t in axis.tracks { axisByTrack[t] = axis.id }
        }
        var stageByTrack: [String: String] = [:]
        for stage in bundle.roadmapStages {
            for t in stage.tracks { stageByTrack[t] = stage.id }
        }

        var axisCounts: [String: (correct: Int, total: Int)] = [:]
        var stageCounts: [String: (correct: Int, total: Int)] = [:]
        var trackErrors: [String: Int] = [:]

        for i in 0..<min(tracks.count, answers.count) {
            let track = tracks[i]
            let ok = answers[i]
            if let axisId = axisByTrack[track] {
                var c = axisCounts[axisId] ?? (0, 0)
                c.total += 1
                if ok { c.correct += 1 }
                axisCounts[axisId] = c
            }
            if let stageId = stageByTrack[track] {
                var s = stageCounts[stageId] ?? (0, 0)
                s.total += 1
                if ok { s.correct += 1 }
                stageCounts[stageId] = s
            }
            if !ok {
                trackErrors[track, default: 0] += 1
            }
        }

        let axes: [DiagnosticAxisScore] = bundle.diagnosticAxes.map { axis in
            let c = axisCounts[axis.id] ?? (0, 0)
            let pct = c.total > 0 ? Int(round(Double(c.correct) / Double(c.total) * 100)) : 0
            return DiagnosticAxisScore(
                id: axis.id,
                label: axis.label,
                shortLabel: axis.shortLabel,
                correct: c.correct,
                total: c.total,
                pct: pct
            )
        }

        let stages: [DiagnosticStageScore] = bundle.roadmapStages.map { stage in
            let s = stageCounts[stage.id] ?? (0, 0)
            let pct = s.total > 0 ? Int(round(Double(s.correct) / Double(s.total) * 100)) : 0
            return DiagnosticStageScore(stage: stage, correct: s.correct, total: s.total, pct: pct)
        }

        let total = min(tracks.count, answers.count)
        let correct = answers.prefix(total).filter { $0 }.count
        let pct = total > 0 ? Int(round(Double(correct) / Double(total) * 100)) : 0

        let (levelTitle, levelSummary): (String, String) = {
            if lang == "en" {
                if pct >= 85 {
                    return ("Theory: Senior level", "Strong theoretical mastery across all 6 areas. Remember: this measures UX theory, not real-world job seniority.")
                }
                if pct >= 70 {
                    return ("Theory: Middle level", "Solid theoretical foundation. Focused practice on weaker axes will quickly close remaining gaps.")
                }
                if pct >= 50 {
                    return ("Theory: Junior+ level", "Good theoretical base. A few targeted topics will noticeably sharpen your design instincts.")
                }
                return ("Theory: Foundation", "Great starting benchmark. Now you know exactly which textbook topics to tackle first.")
            } else {
                if pct >= 85 {
                    return ("Теория: уровень Senior", "Сильная теоретическая база по всем 6 направлениям. Это оценка знаний теории, а не реального рабочего грейда.")
                }
                if pct >= 70 {
                    return ("Теория: уровень Middle", "Уверенная теоретическая база. Точечная практика быстро закроет оставшиеся пробелы.")
                }
                if pct >= 50 {
                    return ("Теория: уровень Junior+", "Хороший фундамент теории. Пара тем заметно прокачают насмотренность и аргументацию.")
                }
                return ("Теория: базовый уровень", "Отличная точка отсчёта. Теперь понятно, с каких тем учебника лучше начать.")
            }
        }()

        let strongest = axes.max(by: { $0.pct < $1.pct }) ?? axes[0]
        let weakest = axes.min(by: { $0.pct < $1.pct }) ?? axes[0]
        let recommendedStage = stages.first(where: { $0.total > 0 && $0.pct < 67 })?.stage

        let weakAxisDef = bundle.diagnosticAxes.first(where: { $0.id == weakest.id })
        let recommendedTrack = weakAxisDef?.tracks.max(by: {
            (trackErrors[$0] ?? 0) < (trackErrors[$1] ?? 0)
        }) ?? weakAxisDef?.tracks.first ?? bundle.tracks.first?.id ?? "heuristics"

        return DiagnosticSummary(
            correct: correct,
            total: total,
            pct: pct,
            levelTitle: levelTitle,
            levelSummary: levelSummary,
            axes: axes,
            stages: stages,
            strongest: strongest,
            weakest: weakest,
            recommendedStage: recommendedStage,
            recommendedTrack: recommendedTrack
        )
    }
}

public struct RoadmapNextStep: Sendable, Equatable {
    public let stage: RoadmapStage
    public let track: Track
    public let lesson: Lesson
}

public enum RoadmapEngine {
    public static func nextLesson(bundle: ContentBundle, readLessons: Set<String>) -> RoadmapNextStep? {
        let trackMap = Dictionary(uniqueKeysWithValues: bundle.tracks.map { ($0.id, $0) })
        for stage in bundle.roadmapStages {
            for trackId in stage.tracks {
                guard let track = trackMap[trackId] else { continue }
                if let lesson = bundle.lessons.first(where: { $0.track == trackId && !readLessons.contains($0.id) }) {
                    return RoadmapNextStep(stage: stage, track: track, lesson: lesson)
                }
            }
        }
        return nil
    }

    public static func stageProgress(
        stage: RoadmapStage,
        lessons: [Lesson],
        readLessons: Set<String>
    ) -> (read: Int, total: Int) {
        let stageLessons = lessons.filter { stage.tracks.contains($0.track) }
        let readCount = stageLessons.filter { readLessons.contains($0.id) }.count
        return (readCount, stageLessons.count)
    }
}

public struct TrackStats: Sendable, Identifiable, Equatable {
    public let id: String
    public let attempts: Int
    public let correct: Int
    public let answeredUnique: Int
    public let totalQuestions: Int

    public var accuracy: Double? {
        attempts > 0 ? Double(correct) / Double(attempts) : nil
    }
}

public enum StatsEngine {
    public static func computeTrackStats(
        bundle: ContentBundle,
        answers: [String: AnswerState]
    ) -> [TrackStats] {
        let grouped = Dictionary(grouping: bundle.questions, by: \.track)
        return bundle.tracks.map { track in
            let qs = grouped[track.id] ?? []
            var attempts = 0
            var correct = 0
            var unique = 0
            for q in qs {
                if let a = answers[q.id], a.attempts > 0 {
                    attempts += a.attempts
                    correct += a.correctTotal
                    unique += 1
                }
            }
            return TrackStats(
                id: track.id,
                attempts: attempts,
                correct: correct,
                answeredUnique: unique,
                totalQuestions: qs.count
            )
        }
    }

    public static func axisAverages(
        bundle: ContentBundle,
        answers: [String: AnswerState]
    ) -> [(axis: DiagnosticAxisDef, pct: Double)] {
        let qByTrack = Dictionary(grouping: bundle.questions, by: \.track)
        return bundle.diagnosticAxes.map { axis in
            var attempts = 0
            var correct = 0
            for t in axis.tracks {
                for q in qByTrack[t] ?? [] {
                    if let a = answers[q.id], a.attempts > 0 {
                        attempts += a.attempts
                        correct += a.correctTotal
                    }
                }
            }
            let pct = attempts > 0 ? Double(correct) / Double(attempts) : 0
            return (axis, pct)
        }
    }
}

public struct SearchResult: Sendable, Identifiable, Equatable {
    public let id: String
    public let lesson: Lesson
    public let track: Track
    public let score: Int
}

public enum SearchEngine {
    private static let synonymGroups: [[String]] = [
        ["figma", "фигм"],
        ["auto layout", "autolayout", "автолейаут", "автолайаут"],
        ["component", "компонент"],
        ["variable", "переменн", "вариабл"],
        ["token", "токен"],
        ["prototyp", "прототип"],
        ["responsive", "адаптив", "респонсив"],
        ["handoff", "хэндофф", "хендофф"],
        ["wireframe", "вайрфрейм", "варфрейм"],
        ["flow", "флоу", "юзерфлоу"],
        ["motion", "моушн", "анимац"],
        ["wcag", "a11y", "доступност", "вцаг", "всаг"],
        ["hig", "apple", "ios", "айос", "эппл", "хиг"],
        ["material", "android", "материал", "андроид"],
        ["contrast", "контраст"],
        ["typography", "типографик", "шрифт"],
        ["heuristic", "nielsen", "эвристик", "нильсен"],
        ["fitts", "фиттс"],
        ["hick", "хик"],
        ["jakob", "якоб"],
        ["miller", "миллер"],
        ["gestalt", "гештальт"],
        ["retention", "ретеншн", "удержан"],
        ["conversion", "конверс"],
        ["funnel", "воронка", "воронк"],
        ["onboarding", "онбординг"],
        ["skeleton", "скелетон"],
        ["modal", "модал"],
        ["sheet", "шторк", "боттомшит"],
        ["research", "ресёрч", "ресерч", "исследован"],
        ["usability", "юзабилити"],
        ["persona", "персон"],
        ["jtbd", "джтбд"],
        ["cjm", "сиджейэм", "сжм"],
        ["whiteboard", "вайтборд"],
        ["portfolio", "портфолио", "кейс"],
        ["critique", "review", "критик", "ревью"],
        ["dark", "темн", "дарк"],
        ["ai", "ии", "нейросет"],
        ["prompt", "промпт"],
        ["brief", "бриф"],
        ["story", "stories", "стори"],
        ["diamond", "даймонд", "ромб"],
        ["design system", "дизайн-систем", "дизайн систем"],
        ["architecture", "инфоархитектур", "архитектур"],
        ["writing", "райтинг", "копирайт"],
    ]

    private static let enLayout = Array("qwertyuiop[]asdfghjkl;'zxcvbnm,.")
    private static let ruLayout = Array("йцукенгшщзхъфывапролджэячсмитьбю")

    private static func normalize(_ s: String) -> String {
        s.lowercased().replacingOccurrences(of: "ё", with: "е")
    }

    private static func flipLayout(_ token: String) -> String? {
        let enSet = Set(enLayout)
        let ruSet = Set(ruLayout)
        let chars = Array(token)
        let isLat = !chars.isEmpty && chars.allSatisfy { enSet.contains($0) }
        let isCyr = !chars.isEmpty && chars.allSatisfy { ruSet.contains($0) }
        guard isLat || isCyr else { return nil }
        let from = isLat ? enLayout : ruLayout
        let to = isLat ? ruLayout : enLayout
        let mapped = String(chars.map { ch -> Character in
            if let idx = from.firstIndex(of: ch) { return to[idx] }
            return ch
        })
        return mapped == token ? nil : mapped
    }

    public static func expandToken(_ token: String) -> [String] {
        var variants: [String] = [token]
        var seen: Set<String> = [token]
        if let flipped = flipLayout(token), seen.insert(flipped).inserted {
            variants.append(flipped)
        }
        let seeds = variants
        for seed in seeds where seed.count >= 2 {
            for group in synonymGroups {
                let matched = group.contains { g in
                    g.count <= 2 ? seed == g : (seed.hasPrefix(g) || g.hasPrefix(seed))
                }
                if matched {
                    for g in group where seen.insert(g).inserted {
                        variants.append(g)
                    }
                }
            }
        }
        return variants
    }

    private static func hasAny(_ haystack: String, _ needles: [String]) -> Bool {
        needles.contains { haystack.contains($0) }
    }

    public static func searchLessons(
        query: String,
        bundle: ContentBundle,
        limit: Int = 40
    ) -> [SearchResult] {
        let normQuery = normalize(query.trimmingCharacters(in: .whitespacesAndNewlines))
        guard !normQuery.isEmpty else { return [] }
        let tokens = normQuery.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard !tokens.isEmpty else { return [] }

        let tokenGroups = tokens.map(expandToken)
        let trackMap = Dictionary(uniqueKeysWithValues: bundle.tracks.map { ($0.id, $0) })

        var results: [SearchResult] = []
        for lesson in bundle.lessons {
            guard let track = trackMap[lesson.track] else { continue }
            let title = normalize(lesson.title)
            let desc = normalize(lesson.description)
            let topics = normalize(lesson.topics.joined(separator: " "))
            let trackTitle = normalize(track.title)

            var headingChunks: [String] = []
            var bodyChunks: [String] = []
            for block in lesson.blocks {
                switch block {
                case .heading(let t):
                    headingChunks.append(t)
                case .term(let term, let t):
                    headingChunks.append(term)
                    bodyChunks.append(t)
                case .think(let q, let a):
                    bodyChunks.append(q)
                    bodyChunks.append(a)
                case .paragraph(let t), .life(let t):
                    bodyChunks.append(t)
                case .list(let items):
                    bodyChunks.append(contentsOf: items)
                case .image(_, let caption):
                    bodyChunks.append(caption)
                case .compare(_, _, let caption):
                    bodyChunks.append(caption)
                }
            }
            bodyChunks.append(contentsOf: lesson.takeaways)

            let headingsNorm = normalize(headingChunks.joined(separator: " "))
            let bodyNorm = normalize(bodyChunks.joined(separator: " "))
            let allNorm = "\(title) \(desc) \(topics) \(trackTitle) \(headingsNorm) \(bodyNorm)"

            guard tokenGroups.allSatisfy({ hasAny(allNorm, $0) }) else { continue }

            var score = 0
            if title.contains(normQuery) { score += 16 }
            if title.hasPrefix(normQuery) { score += 8 }
            for group in tokenGroups {
                if hasAny(title, group) { score += 10 }
                if hasAny(topics, group) { score += 6 }
                if hasAny(desc, group) { score += 5 }
                if hasAny(headingsNorm, group) { score += 4 }
                if hasAny(trackTitle, group) { score += 3 }
                if hasAny(bodyNorm, group) { score += 1 }
            }

            if score > 0 {
                results.append(SearchResult(id: lesson.id, lesson: lesson, track: track, score: score))
            }
        }

        return results.sorted { $0.score > $1.score }.prefix(limit).map { $0 }
    }
}
