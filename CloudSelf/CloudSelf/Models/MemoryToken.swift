import Foundation

enum TokenType: String, Codable, CaseIterable {
    case diary = "DIARY"
    case voice = "VOICE"
    case image = "IMAGE"
    case text = "TEXT"
}

struct MemoryToken: Identifiable, Codable {
    let id: String
    let userId: String
    var type: TokenType
    var content: String
    var date: String
    var tokenCount: Int
    var tags: [String]

    var parsedDate: Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = formatter.date(from: date) { return d }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: date)
    }

    enum CodingKeys: String, CodingKey {
        case id, type, content, date, tags
        case userId = "user_id"
        case tokenCount = "token_count"
    }
}

struct AIMemoryNode: Identifiable, Codable {
    let id: String
    var name: String
    var initial: String
    var version: String
    var isConnected: Bool
    var color: String
}

struct LifeContextStat: Codable {
    var memoryFragments: Int
    var awarenessTokens: Int
}
