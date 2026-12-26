import Foundation
import Testing
@testable import UXTrainerCore

@Suite("UXTrainerCore Tests")
struct UXTrainerCoreTests {
    @Test("Spaced repetition schedules 1 -> 3 -> 7 days then clears")
    func spacedRepetitionProgression() {
        let s1 = SpacedRepetitionEngine.applyAnswer(prev: nil, correct: false, today: "2026-12-01")
        #expect(s1.box == 0)
        #expect(s1.dueDate == "2026-12-02")

        let s2 = SpacedRepetitionEngine.applyAnswer(prev: s1, correct: true, today: "2026-12-02")
        #expect(s2.box == 1)
        #expect(s2.dueDate == "2026-12-05")

        let s3 = SpacedRepetitionEngine.applyAnswer(prev: s2, correct: true, today: "2026-12-05")
        #expect(s3.box == 2)
        #expect(s3.dueDate == "2026-12-12")

        let s4 = SpacedRepetitionEngine.applyAnswer(prev: s3, correct: true, today: "2026-12-12")
        #expect(s4.dueDate == nil)
    }

    @Test("Streak increments daily and uses freeze on 1 missed day")
    func streakAndFreeze() {
        var streak = StreakState(current: 0, best: 0, lastActiveDate: nil, freezesAvailable: 1)
        streak = StreakEngine.recordActivity(state: streak, today: "2026-12-01")
        #expect(streak.current == 1)

        streak = StreakEngine.recordActivity(state: streak, today: "2026-12-02")
        #expect(streak.current == 2)

        // Skip Dec 3, return on Dec 4 -> consumes freeze, keeps streak alive
        streak = StreakEngine.recordActivity(state: streak, today: "2026-12-04")
        #expect(streak.current == 3)
        #expect(streak.freezesAvailable == 0)
        #expect(streak.freezeUsedOnDate == "2026-12-03")
    }

    @Test("ProgressStore persists atomically across actor instances")
    func actorPersistence() async throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("uxtrainer-test-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store1 = ProgressStore(directory: tempDir)
        _ = try await store1.recordAnswer(questionId: "q-1", correct: true, today: "2026-12-10")
        _ = try await store1.markLessonRead("lesson-1")

        let store2 = ProgressStore(directory: tempDir)
        let loaded = await store2.current()
        #expect(loaded.answers["q-1"]?.correctTotal == 1)
        #expect(loaded.readLessons.contains("lesson-1"))
        #expect(loaded.streak.current == 1)
    }

    @Test("Bundled content.json and illustrations.json decode cleanly")
    func decodeRealContentBundle() throws {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        let contentURL = repoRoot.appendingPathComponent("UXTrainer/Resources/content.json")
        let illustrationsURL = repoRoot.appendingPathComponent("UXTrainer/Resources/illustrations.json")

        let contentData = try Data(contentsOf: contentURL)
        let bundle = try JSONDecoder().decode(ContentBundle.self, from: contentData)
        #expect(bundle.tracks.count == 37)
        #expect(bundle.lessons.count == 226)
        #expect(bundle.questions.count == 2322)
        #expect(bundle.roadmapStages.count == 5)
        #expect(bundle.diagnosticAxes.count == 6)

        let ux = bundle.scoped(to: .ux)
        #expect(ux.tracks.count == 25)
        #expect(ux.lessons.count == 174)
        #expect(ux.questions.count == 1586)
        #expect(ux.roadmapStages.count == 5)
        #expect(ux.diagnosticAxes.count == 6)

        let qa = bundle.scoped(to: .qa)
        #expect(qa.tracks.count == 12)
        #expect(qa.lessons.count == 52)
        #expect(qa.questions.count == 736)
        #expect(qa.roadmapStages.count == 5)
        #expect(qa.diagnosticAxes.count == 6)
        #expect(!SearchEngine.searchLessons(query: "ISTQB", bundle: qa).isEmpty)

        let illData = try Data(contentsOf: illustrationsURL)
        let illustrations = try JSONDecoder().decode([String: Illustration].self, from: illData)
        #expect(illustrations.count >= 700)

        let results = SearchEngine.searchLessons(query: "фиттс", bundle: ux)
        #expect(!results.isEmpty)
    }

    @Test("English content.en.json and illustrations.en.json decode cleanly")
    func decodeEnglishContentBundle() throws {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        let contentURL = repoRoot.appendingPathComponent("UXTrainer/Resources/content.en.json")
        let illustrationsURL = repoRoot.appendingPathComponent("UXTrainer/Resources/illustrations.en.json")

        let contentData = try Data(contentsOf: contentURL)
        let bundle = try JSONDecoder().decode(ContentBundle.self, from: contentData)
        #expect(bundle.tracks.count == 37)
        #expect(bundle.lessons.count == 226)
        #expect(bundle.questions.count == 2322)
        #expect(bundle.roadmapStages.count == 5)
        #expect(bundle.diagnosticAxes.count == 6)

        let ux = bundle.scoped(to: .ux)
        #expect(ux.tracks.count == 25)
        #expect(ux.lessons.count == 174)
        #expect(ux.questions.count == 1586)

        let qa = bundle.scoped(to: .qa)
        #expect(qa.tracks.count == 12)
        #expect(qa.lessons.count == 52)
        #expect(qa.questions.count == 736)

        let illData = try Data(contentsOf: illustrationsURL)
        let illustrations = try JSONDecoder().decode([String: Illustration].self, from: illData)
        #expect(illustrations.count >= 700)

        let results = SearchEngine.searchLessons(query: "Fitts", bundle: ux)
        #expect(!results.isEmpty)
    }
}
