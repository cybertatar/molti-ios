import CoreSpotlight
import Foundation
import UniformTypeIdentifiers
import UXTrainerCore

enum SpotlightIndexer {
    static let lessonPrefix = "uxtrainer.lesson."

    static func indexLessons(_ lessons: [Lesson], trackById: [String: Track]) {
        guard CSSearchableIndex.isIndexingAvailable() else { return }

        let items: [CSSearchableItem] = lessons.map { lesson in
            let attr = CSSearchableItemAttributeSet(contentType: .text)
            let trackTitle = trackById[lesson.track]?.title ?? lesson.track
            attr.title = lesson.title
            attr.contentDescription = "\(trackTitle): \(lesson.description)"
            attr.keywords = [trackTitle] + lesson.topics + ["Molti", "Мольти", "UX", "UI", "QA"]

            return CSSearchableItem(
                uniqueIdentifier: "\(lessonPrefix)\(lesson.id)",
                domainIdentifier: "design.tyncherov.uxtrainer.lessons",
                attributeSet: attr
            )
        }

        CSSearchableIndex.default().indexSearchableItems(items) { _ in }
    }

    static func lessonId(from userActivity: NSUserActivity) -> String? {
        guard userActivity.activityType == CSSearchableItemActionType,
              let uid = userActivity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
              uid.hasPrefix(lessonPrefix) else {
            return nil
        }
        return String(uid.dropFirst(lessonPrefix.count))
    }
}
