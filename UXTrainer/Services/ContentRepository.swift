import Foundation
import UXTrainerCore

struct LoadedContent: Sendable {
    let fullBundle: ContentBundle
    let bundle: ContentBundle
    let illustrations: [String: Illustration]
    let trackById: [String: Track]
    let lessonById: [String: Lesson]
    let questionById: [String: Question]
}

enum ContentRepository {
    static func loadBundled(languageCode: String = "ru", profession: ProfessionId = .ux) throws -> LoadedContent {
        let contentName = languageCode == "en" ? "content.en" : "content"
        let illName = languageCode == "en" ? "illustrations.en" : "illustrations"

        let contentURL = Bundle.main.url(forResource: contentName, withExtension: "json")
            ?? Bundle.main.url(forResource: "content", withExtension: "json")
        let illustrationsURL = Bundle.main.url(forResource: illName, withExtension: "json")
            ?? Bundle.main.url(forResource: "illustrations", withExtension: "json")

        guard let contentURL, let illustrationsURL else {
            throw NSError(
                domain: "UXTrainer.Content",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: languageCode == "en"
                    ? "Could not find content.json or illustrations.json in the app bundle."
                    : "Не найдены content.json или illustrations.json в бандле приложения."]
            )
        }

        let contentData = try Data(contentsOf: contentURL)
        let fullBundle = try JSONDecoder().decode(ContentBundle.self, from: contentData)
        let bundle = fullBundle.scoped(to: profession)

        let illData = try Data(contentsOf: illustrationsURL)
        let illustrations = try JSONDecoder().decode([String: Illustration].self, from: illData)

        return LoadedContent(
            fullBundle: fullBundle,
            bundle: bundle,
            illustrations: illustrations,
            trackById: Dictionary(uniqueKeysWithValues: bundle.tracks.map { ($0.id, $0) }),
            lessonById: Dictionary(uniqueKeysWithValues: bundle.lessons.map { ($0.id, $0) }),
            questionById: Dictionary(uniqueKeysWithValues: bundle.questions.map { ($0.id, $0) })
        )
    }
}
