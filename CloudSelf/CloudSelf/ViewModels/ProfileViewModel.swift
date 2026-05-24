import Foundation

class ProfileViewModel: ObservableObject {
    @Published var userPosts: [Post] = []
    @Published var showMemoryCollection = false
    @Published var showConnectTheDots = false
    @Published var isLoading = false

    func loadUserPosts() async {
        isLoading = true
        do {
            let response = try await CloudSelfAPI.shared.getUserPosts()
            await MainActor.run {
                self.userPosts = response.posts
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
            }
        }
    }

    func deletePost(postId: String) async {
        do {
            try await CloudSelfAPI.shared.deletePost(postId: postId)
            await MainActor.run {
                self.userPosts.removeAll { $0.id == postId }
            }
        } catch {
            print("Delete post error: \(error)")
        }
    }
}
