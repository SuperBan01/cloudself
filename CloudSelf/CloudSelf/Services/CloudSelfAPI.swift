import Foundation
import Supabase

// MARK: - 云己 Supabase API 客户端
// 用法：将本文件拖入 CloudSelf/CloudSelf/Services/ 目录下使用
// 需要依赖：supabase-swift (via SPM: https://github.com/supabase/supabase-swift)

class CloudSelfAPI {
    static let shared = CloudSelfAPI()

    private let supabaseURL = URL(string: "https://uklmfxwzdipzkkkorzga.supabase.co")!
    private let supabaseKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVrbG1meHd6ZGlwemtra29yemdhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzkyNzk2NDIsImV4cCI6MjA5NDg1NTY0Mn0.hjGKEnnK6fFXJpFqBHjM_iSi1rCSRneiISSISUTTS2A"

    let supabase = SupabaseClient(
        supabaseURL: URL(string: "https://uklmfxwzdipzkkkorzga.supabase.co")!,
        supabaseKey: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVrbG1meHd6ZGlwemtra29yemdhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzkyNzk2NDIsImV4cCI6MjA5NDg1NTY0Mn0.hjGKEnnK6fFXJpFqBHjM_iSi1rCSRneiISSISUTTS2A"
    )

    // Edge Functions 基础 URL
    private var functionsBaseURL: String {
        "\(supabaseURL.absoluteString)/functions/v1"
    }

    private func authToken() async -> String? {
        try? await supabase.auth.session.accessToken
    }

    private func makeRequest(
        endpoint: String,
        method: String = "GET",
        body: [String: Any]? = nil
    ) async throws -> Data {
        guard let url = URL(string: "\(functionsBaseURL)/\(endpoint)") else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(supabaseKey, forHTTPHeaderField: "apikey")

        if let token = await authToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        if let body = body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.unknown
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            let errorMessage = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["error"] as? String
            throw APIError.serverError(statusCode: httpResponse.statusCode, message: errorMessage ?? "Unknown error")
        }

        return data
    }

    // MARK: - Auth（认证）
    func signIn(email: String, password: String) async throws {
        try await supabase.auth.signIn(email: email, password: password)
    }

    func signUp(email: String, password: String, nickname: String) async throws {
        try await supabase.auth.signUp(
            email: email,
            password: password,
            data: ["nickname": .string(nickname)]
        )
    }

    func signOut() async throws {
        try await supabase.auth.signOut()
    }

    // MARK: - User（用户资料）

    func getCurrentUser() async throws -> User {
        let userId = try await supabase.auth.session.user.id
        let user: User = try await supabase
            .from("users")
            .select()
            .eq("id", value: userId)
            .single()
            .execute()
            .value
        return user
    }

    func getUser(userId: String) async throws -> User {
        let user: User = try await supabase
            .from("users")
            .select()
            .eq("id", value: userId)
            .single()
            .execute()
            .value
        return user
    }

    func checkFollowing(targetUserId: String) async throws -> Bool {
        let userId = try await supabase.auth.session.user.id
        let result: [FollowRecord] = try await supabase
            .from("follows")
            .select()
            .eq("follower_id", value: userId)
            .eq("following_id", value: targetUserId)
            .execute()
            .value
        return !result.isEmpty
    }

    private struct FollowRecord: Decodable {
        let id: String
        let follower_id: String
        let following_id: String
        let created_at: String
    }

    func updateProfile(nickname: String?, bio: String?, motto: String?, birthDate: Date?, avatarURL: String?) async throws -> User {
        let userId = try await supabase.auth.session.user.id
        let updates = ProfileUpdate(
            nickname: nickname,
            bio: bio,
            motto: motto,
            birth_date: birthDate.map { ISO8601DateFormatter().string(from: $0) },
            avatar_url: avatarURL
        )

        let user: User = try await supabase
            .from("users")
            .update(updates)
            .eq("id", value: userId)
            .select()
            .single()
            .execute()
            .value
        return user
    }

    private struct ProfileUpdate: Encodable {
        var nickname: String?
        var bio: String?
        var motto: String?
        var birth_date: String?
        var avatar_url: String?

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encodeIfPresent(nickname, forKey: .nickname)
            try container.encodeIfPresent(bio, forKey: .bio)
            try container.encodeIfPresent(motto, forKey: .motto)
            try container.encodeIfPresent(birth_date, forKey: .birth_date)
            try container.encodeIfPresent(avatar_url, forKey: .avatar_url)
        }

        enum CodingKeys: String, CodingKey {
            case nickname, bio, motto, birth_date, avatar_url
        }
    }

    // MARK: - Feed（广场动态）

    func getFeed(cursor: String? = nil, limit: Int = 20) async throws -> FeedResponse {
        var endpoint = "get-feed?limit=\(limit)"
        if let cursor = cursor {
            endpoint += "&cursor=\(cursor.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? cursor)"
        }
        let data = try await makeRequest(endpoint: endpoint, method: "GET")
        return try JSONDecoder().decode(FeedResponse.self, from: data)
    }

    func createPost(content: String, images: [String] = []) async throws -> Post {
        let body: [String: Any] = ["content": content, "images": images]
        let data = try await makeRequest(endpoint: "create-post", method: "POST", body: body)
        return try JSONDecoder().decode(Post.self, from: data)
    }

    func toggleLike(postId: String) async throws -> Bool {
        let body: [String: Any] = ["postId": postId]
        let data = try await makeRequest(endpoint: "toggle-like", method: "POST", body: body)
        let response = try JSONDecoder().decode([String: Bool].self, from: data)
        return response["liked"] ?? false
    }

    // MARK: - Comments（评论）

    func getComments(postId: String, limit: Int = 50) async throws -> [Comment] {
        let endpoint = "get-comments?postId=\(postId)&limit=\(limit)"
        let data = try await makeRequest(endpoint: endpoint, method: "GET")
        let response = try JSONDecoder().decode([String: [Comment]].self, from: data)
        return response["comments"] ?? []
    }

    func createComment(postId: String, content: String) async throws -> Comment {
        let body: [String: Any] = ["postId": postId, "content": content]
        let data = try await makeRequest(endpoint: "create-comment", method: "POST", body: body)
        return try JSONDecoder().decode(Comment.self, from: data)
    }

    func deletePost(postId: String) async throws {
        _ = try await makeRequest(endpoint: "delete-post?id=\(postId)", method: "DELETE")
    }

    // MARK: - User Posts（个人动态）

    func getUserPosts(userId: String? = nil, cursor: String? = nil, limit: Int = 20) async throws -> FeedResponse {
        var endpoint = "get-user-posts?limit=\(limit)"
        if let userId = userId {
            endpoint += "&userId=\(userId)"
        }
        if let cursor = cursor {
            endpoint += "&cursor=\(cursor.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? cursor)"
        }
        let data = try await makeRequest(endpoint: endpoint, method: "GET")
        return try JSONDecoder().decode(FeedResponse.self, from: data)
    }

    // MARK: - Follow（关注）

    func followUser(targetUserId: String) async throws -> Bool {
        let body: [String: Any] = ["targetUserId": targetUserId]
        let data = try await makeRequest(endpoint: "follow-user", method: "POST", body: body)
        let response = try JSONDecoder().decode([String: Bool].self, from: data)
        return response["following"] ?? false
    }

    // MARK: - Memory Tokens（记忆碎片）

    func getMemoryTokens(cursor: String? = nil, limit: Int = 50) async throws -> MemoryTokensResponse {
        var endpoint = "memory-tokens?limit=\(limit)"
        if let cursor = cursor {
            endpoint += "&cursor=\(cursor)"
        }
        let data = try await makeRequest(endpoint: endpoint, method: "GET")
        return try JSONDecoder().decode(MemoryTokensResponse.self, from: data)
    }

    func createMemoryToken(type: TokenType, content: String, mediaURL: String? = nil, tags: [String] = [], memoryDate: Date? = nil, tokenCount: Int? = nil) async throws -> MemoryToken {
        var body: [String: Any] = [
            "type": type.rawValue,
            "content": content,
            "tags": tags
        ]
        if let mediaURL = mediaURL { body["media_url"] = mediaURL }
        if let memoryDate = memoryDate { body["memory_date"] = ISO8601DateFormatter().string(from: memoryDate) }
        if let tokenCount = tokenCount { body["token_count"] = tokenCount }

        let data = try await makeRequest(endpoint: "memory-tokens", method: "POST", body: body)
        return try JSONDecoder().decode(MemoryToken.self, from: data)
    }

    func deleteMemoryToken(id: String) async throws {
        _ = try await makeRequest(endpoint: "memory-tokens?id=\(id)", method: "DELETE")
    }

    // MARK: - Memory Questions（记忆收集题库）

    func generateMemoryQuestion(category: String? = nil, previousQuestions: [String] = []) async throws -> QuestionResponse {
        var body: [String: Any] = ["previousQuestions": previousQuestions]
        if let category = category { body["category"] = category }

        let data = try await makeRequest(endpoint: "generate-memory-question", method: "POST", body: body)
        return try JSONDecoder().decode(QuestionResponse.self, from: data)
    }

    // MARK: - Connect the Dots（人生脉络）

    func connectTheDots() async throws -> ConnectTheDotsResponse {
        let data = try await makeRequest(endpoint: "connect-the-dots", method: "POST")
        return try JSONDecoder().decode(ConnectTheDotsResponse.self, from: data)
    }

    // MARK: - Notifications（通知）

    func getNotifications(limit: Int = 20, onlyUnread: Bool = false) async throws -> NotificationsResponse {
        var endpoint = "get-notifications?limit=\(limit)"
        if onlyUnread { endpoint += "&unread=true" }
        let data = try await makeRequest(endpoint: endpoint, method: "GET")
        return try JSONDecoder().decode(NotificationsResponse.self, from: data)
    }

    func markNotificationRead(notificationId: String? = nil, markAll: Bool = false) async throws {
        var body: [String: Any] = [:]
        if let notificationId = notificationId { body["notificationId"] = notificationId }
        if markAll { body["markAll"] = true }
        _ = try await makeRequest(endpoint: "mark-notification-read", method: "POST", body: body)
    }

    // MARK: - Upload（头像/媒体上传）

    func getAvatarUploadURL(fileName: String, contentType: String) async throws -> UploadURLResponse {
        let body: [String: Any] = ["fileName": fileName, "contentType": contentType]
        let data = try await makeRequest(endpoint: "upload-avatar", method: "POST", body: body)
        return try JSONDecoder().decode(UploadURLResponse.self, from: data)
    }

    func getImageUploadURL(bucket: String, fileName: String, contentType: String) async throws -> UploadURLResponse {
        let body: [String: Any] = ["bucket": bucket, "fileName": fileName, "contentType": contentType]
        let data = try await makeRequest(endpoint: "upload-image", method: "POST", body: body)
        return try JSONDecoder().decode(UploadURLResponse.self, from: data)
    }
}

// MARK: - Response Models

struct FeedResponse: Codable {
    let posts: [Post]
    let nextCursor: String?
}

struct MemoryTokensResponse: Codable {
    let tokens: [MemoryToken]
    let stats: LifeContextStat
}

struct QuestionResponse: Codable {
    let question: String
    let category: String
    let greeting: String
}

struct ConnectTheDotsResponse: Codable {
    let total_nodes: Int
    let connections: [Connection]
    let timeline: [TimelineNode]
    let insights: [String]
    let generated_at: String
}

struct Connection: Codable {
    let from: String
    let to: String
    let strength: Double
    let reason: String
}

struct TimelineNode: Codable {
    let id: String
    let position: Int
    let date: String
    let type: String
    let summary: String
    let token_count: Int
    let tags: [String]
}

struct NotificationsResponse: Codable {
    let notifications: [NotificationItem]
    let unreadCount: Int
}

struct NotificationItem: Codable {
    let id: String
    let type: String
    let content: String?
    let is_read: Bool
    let created_at: String
    let actor: NotificationActor?
    let target_id: String?
}

struct NotificationActor: Codable {
    let id: String
    let nickname: String?
    let avatar_url: String?
}

struct UploadURLResponse: Codable {
    let signedUrl: String
    let path: String
    let publicUrl: String
}

// MARK: - Errors

enum APIError: Error, LocalizedError {
    case invalidURL
    case unknown
    case unauthorized
    case serverError(statusCode: Int, message: String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .unknown: return "Unknown error"
        case .unauthorized: return "Unauthorized"
        case .serverError(let code, let message): return "Server error \(code): \(message)"
        }
    }
}
