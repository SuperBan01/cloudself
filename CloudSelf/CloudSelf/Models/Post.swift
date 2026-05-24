import Foundation

struct Post: Identifiable, Codable {
    let id: String
    let authorId: String
    var authorName: String
    var authorAvatar: String?
    var authorBirthDate: String?
    var content: String
    var images: [String]
    var likesCount: Int
    var commentsCount: Int
    var repostsCount: Int
    var isLiked: Bool
    let createdAt: String

    var parsedCreatedAt: Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = formatter.date(from: createdAt) { return d }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: createdAt)
    }

    enum CodingKeys: String, CodingKey {
        case id, content, images, isLiked
        case authorId = "author_id"
        case authorName = "author_name"
        case authorAvatar = "author_avatar"
        case authorBirthDate = "author_birth_date"
        case likesCount = "likes_count"
        case commentsCount = "comments_count"
        case repostsCount = "reposts_count"
        case createdAt = "created_at"
    }
}

struct Comment: Identifiable, Codable {
    let id: String
    let postId: String
    let authorId: String
    let authorName: String
    let authorAvatar: String?
    let content: String
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id, content
        case postId = "post_id"
        case authorId = "author_id"
        case authorName = "author_name"
        case authorAvatar = "author_avatar"
        case createdAt = "created_at"
    }
}
