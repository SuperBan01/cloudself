import Foundation

struct User: Identifiable, Codable {
    let id: String
    var username: String
    var nickname: String
    var avatar: String?
    var bio: String
    var motto: String
    var followersCount: Int
    var followingCount: Int
    var likesCount: Int
    var postsCount: Int
    var memoryTokensCount: Int
    var birthDate: String?
    var createdAt: String

    var parsedBirthDate: Date? {
        guard let birthDate = birthDate else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter.date(from: birthDate)
    }

    var lifeDays: Int {
        guard let birth = parsedBirthDate else { return 0 }
        return Calendar.current.dateComponents([.day], from: birth, to: Date()).day ?? 0
    }

    enum CodingKeys: String, CodingKey {
        case id, username, nickname, bio, motto
        case avatar = "avatar_url"
        case followersCount = "followers_count"
        case followingCount = "following_count"
        case likesCount = "likes_count"
        case postsCount = "posts_count"
        case memoryTokensCount = "memory_tokens_count"
        case birthDate = "birth_date"
        case createdAt = "created_at"
    }
}
