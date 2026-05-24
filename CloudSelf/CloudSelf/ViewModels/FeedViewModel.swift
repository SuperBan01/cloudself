import Foundation
import Combine

class FeedViewModel: ObservableObject {
    @Published var posts: [Post] = []
    @Published var aiNodes: [AIMemoryNode] = []
    @Published var isLoading = false
    @Published var newPostContent = ""
    @Published var showNewPostSheet = false
    @Published var lifeDays: Int = 12450

    func loadMockData() {
        // 已废弃，使用 loadFeed() 替代
    }

    func loadUserLifeInfo() async {
        do {
            let user = try await CloudSelfAPI.shared.getCurrentUser()
            await MainActor.run {
                self.lifeDays = user.lifeDays
            }
        } catch {
            print("Load user life info error: \(error)")
        }
    }

    func loadFeed() async {
        isLoading = true
        do {
            let response = try await CloudSelfAPI.shared.getFeed()
            await MainActor.run {
                self.posts = response.posts
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
            }
        }
    }

    func createPost(images: [String] = []) async {
        guard !newPostContent.isEmpty else { return }
        do {
            let post = try await CloudSelfAPI.shared.createPost(content: newPostContent, images: images)
            await MainActor.run {
                self.posts.insert(post, at: 0)
                self.newPostContent = ""
                self.showNewPostSheet = false
            }
        } catch {
            print("Create post error: \(error)")
        }
    }

    func toggleLike(postId: String) async {
        do {
            let liked = try await CloudSelfAPI.shared.toggleLike(postId: postId)
            await MainActor.run {
                if let index = self.posts.firstIndex(where: { $0.id == postId }) {
                    self.posts[index].isLiked = liked
                    self.posts[index].likesCount += liked ? 1 : -1
                }
            }
        } catch {
            print("Toggle like error: \(error)")
        }
    }

    func followUser(targetUserId: String) async {
        do {
            let following = try await CloudSelfAPI.shared.followUser(targetUserId: targetUserId)
            print("Follow user result: \(following)")
        } catch {
            print("Follow user error: \(error)")
        }
    }
}
