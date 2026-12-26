import Foundation
import Security
import UXTrainerCore

enum KeychainTokenStore {
    private static let service = "design.tyncherov.uxtrainer.sync"
    private static let account = "telegram_bearer_token"

    static func save(_ token: String) {
        let data = Data(token.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)

        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
    }

    static func load() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    static func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}

struct ExchangeCodeResponse: Codable, Sendable {
    let token: String
    let firstName: String?
    let username: String?
}

struct RemoteStreakDTO: Codable, Sendable {
    let current: Int
    let best: Int
    let lastActiveDate: String?
    let freezesAvailable: Int
}

struct RemoteSyncResponse: Codable, Sendable {
    let firstName: String?
    let username: String?
    let profession: String?
    let streak: RemoteStreakDTO
    let answers: [String: AnswerState]
    let readLessons: [String]
    let dailyHistory: [String: DayActivity]
}

private struct SyncRequestBody: Codable, Sendable {
    let answers: [String: AnswerState]
    let readLessons: [String]
    let dailyHistory: [String: DayActivity]
    let streakCurrent: Int
    let streakBest: Int
    let lastActiveDate: String?
    let profession: String
}

enum TelegramSyncError: LocalizedError {
    case invalidCode
    case unauthorized
    case network(String)

    var errorDescription: String? {
        switch self {
        case .invalidCode: "Код неверный или истёк. Запроси новый в боте (/ios)."
        case .unauthorized: "Сессия синхронизации истекла. Привяжи Telegram заново."
        case .network(let msg): msg
        }
    }
}

enum TelegramSyncService {
    static let baseURL = URL(string: "https://molti.tyncherov.workers.dev")!
    static let botLinkURL = URL(string: "https://t.me/moltiapp_bot?start=ios_link")!

    static func exchange(code: String) async throws -> ExchangeCodeResponse {
        var req = URLRequest(url: baseURL.appendingPathComponent("api/ios/exchange"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(["code": code])

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw TelegramSyncError.network("Нет ответа от сервера.")
        }
        if http.statusCode == 400 {
            throw TelegramSyncError.invalidCode
        }
        guard (200..<300).contains(http.statusCode) else {
            throw TelegramSyncError.network("Ошибка сервера (\(http.statusCode)).")
        }
        return try JSONDecoder().decode(ExchangeCodeResponse.self, from: data)
    }

    static func sync(progress: UserProgress, token: String) async throws -> RemoteSyncResponse {
        var req = URLRequest(url: baseURL.appendingPathComponent("api/ios/sync"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue(TimeZone.current.identifier, forHTTPHeaderField: "X-Timezone")

        let payload = SyncRequestBody(
            answers: progress.answers,
            readLessons: Array(progress.readLessons),
            dailyHistory: progress.dailyHistory,
            streakCurrent: progress.streak.current,
            streakBest: progress.streak.best,
            lastActiveDate: progress.streak.lastActiveDate,
            profession: progress.profession.rawValue
        )
        req.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw TelegramSyncError.network("Нет ответа от сервера.")
        }
        if http.statusCode == 401 {
            throw TelegramSyncError.unauthorized
        }
        guard (200..<300).contains(http.statusCode) else {
            throw TelegramSyncError.network("Ошибка синхронизации (\(http.statusCode)).")
        }
        return try JSONDecoder().decode(RemoteSyncResponse.self, from: data)
    }

    static func updateProfession(_ profession: String, token: String) async {
        var req = URLRequest(url: baseURL.appendingPathComponent("api/profession"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let body: [String: Any] = ["profession": profession, "completeOnboarding": true]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        _ = try? await URLSession.shared.data(for: req)
    }

    static func logout(token: String) async {
        var req = URLRequest(url: baseURL.appendingPathComponent("api/ios/logout"))
        req.httpMethod = "POST"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        _ = try? await URLSession.shared.data(for: req)
    }
}
