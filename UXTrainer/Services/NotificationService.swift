import Foundation
import UserNotifications

@MainActor
enum NotificationService {
    private static let dailyIdentifier = "design.tyncherov.uxtrainer.daily-streak"

    static func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    static func scheduleDailyReminder(
        enabled: Bool,
        hour: Int,
        minute: Int,
        streakDays: Int,
        dueReviews: Int,
        languageCode: String = "ru"
    ) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [dailyIdentifier])

        guard enabled else { return }

        let isEn = languageCode == "en"
        let content = UNMutableNotificationContent()
        if dueReviews > 0 {
            content.title = isEn ? "Kegle is waiting for review" : "Кегль ждёт на повторение"
            content.body = isEn
                ? "You have \(dueReviews) questions due for review. Five minutes to keep your streak safe!"
                : "Накопилось \(dueReviews) вопросов в очереди повторения. Пять минут, и стрик в безопасности!"
        } else if streakDays > 0 {
            content.title = isEn ? "Keep your \(streakDays)-day streak alive" : "Не дай стрику сгореть (\(streakDays) дн.)"
            content.body = isEn
                ? "Drop in for 5 quick UX questions to extend your streak."
                : "Загляни на 5 коротких вопросов по UX, чтобы продлить серию."
        } else {
            content.title = isEn ? "Time for a quick UX warm-up" : "Время короткой UX-разминки"
            content.body = isEn
                ? "5 quick questions take a couple of minutes and sharpen your design eye."
                : "5 вопросов займут пару минут, а навык закрепится надолго."
        }
        content.sound = .default

        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: dailyIdentifier, content: content, trigger: trigger)
        try? await center.add(request)
    }
}
