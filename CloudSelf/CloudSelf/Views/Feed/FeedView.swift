import SwiftUI

struct FeedView: View {
    @ObservedObject var viewModel: FeedViewModel

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    welcomeCard
                    aiNodesSection
                    publicStreamSection
                }
            }
            .navigationTitle("")
            .navigationBarHidden(true)
            .background(Color(.systemBackground))
            .ignoresSafeArea(.container, edges: .top)
            .onAppear {
                Task {
                    await viewModel.loadFeed()
                    await viewModel.loadUserLifeInfo()
                }
            }
        }
    }

    private var welcomeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Circle()
                    .fill(Color.cloudBlue.opacity(0.2))
                    .frame(width: 8, height: 8)
                Text("SYSTEM_SYNCED")
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundColor(.cloudBlue)
                Spacer()
            }

            Text("Hi, 探索者")
                .font(.system(size: 28, weight: .bold))

            Text("欢迎回来")
                .font(.title3)
                .foregroundColor(.secondary)

            VStack(alignment: .leading, spacing: 8) {
                Text("TIMELINE")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(.cloudBlue)

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("这是你生命的第")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Text("\(viewModel.lifeDays)")
                        .font(.system(size: 28, weight: .bold))
                    Text("天")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.top, 8)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 4)
        )
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private var aiNodesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("推荐关注")
                    .font(.title3)
                    .fontWeight(.bold)

                Text("AI NODES")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.cloudBlue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.cloudBlue.opacity(0.1))
                    .cornerRadius(4)

                Spacer()

                Button(action: {}) {
                    Image(systemName: "plus")
                        .foregroundColor(.secondary)
                        .frame(width: 32, height: 32)
                        .background(Color(.systemGray6))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(viewModel.aiNodes) { node in
                        AINodeCard(node: node)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(.top, 24)
    }

    private var publicStreamSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("公共意识流")
                .font(.title3)
                .fontWeight(.bold)
                .padding(.horizontal, 16)

            LazyVStack(spacing: 12) {
                ForEach(viewModel.posts) { post in
                    StreamRowView(post: post, onLike: {
                        Task {
                            await viewModel.toggleLike(postId: post.id)
                        }
                    }, onFollow: {
                        Task {
                            await viewModel.followUser(targetUserId: post.authorId)
                        }
                    })
                    .padding(.horizontal, 16)
                }
            }
        }
        .padding(.top, 24)
        .padding(.bottom, 100)
    }

}

struct AINodeCard: View {
    let node: AIMemoryNode

    var body: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                Circle()
                    .fill(Color(hex: node.color).opacity(0.15))
                    .frame(width: 60, height: 60)

                Text(node.initial)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Color(hex: node.color))

                Circle()
                    .fill(node.isConnected ? Color.green : Color.gray.opacity(0.3))
                    .frame(width: 14, height: 14)
                    .overlay(
                        Circle()
                            .stroke(Color(.systemBackground), lineWidth: 2)
                    )
                    .offset(x: 2, y: 2)
            }

            Text(node.name)
                .font(.subheadline)
                .fontWeight(.medium)
                .lineLimit(1)

            Text("v.\(node.version)")
                .font(.caption2)
                .foregroundColor(.secondary)

            Button(action: {}) {
                Text(node.isConnected ? "已连接" : "连接")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(node.isConnected ? .secondary : .cloudBlue)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 6)
                    .background(node.isConnected ? Color(.systemGray6) : Color.cloudBlue.opacity(0.1))
                    .cornerRadius(16)
            }
        }
        .padding(16)
        .frame(width: 130)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 3)
        )
    }
}

struct StreamRowView: View {
    let post: Post
    let onLike: () -> Void
    var onDelete: (() -> Void)? = nil
    var onFollow: (() -> Void)? = nil
    @State private var showDetail = false
    @State private var showActionSheet = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                NavigationLink(destination: UserProfileView(userId: post.authorId, userName: post.authorName, userAvatar: post.authorAvatar)) {
                    ZStack(alignment: .bottomTrailing) {
                        if let avatarURL = post.authorAvatar, let url = URL(string: avatarURL) {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().scaledToFill()
                                } else {
                                    placeholderAvatar
                                }
                            }
                            .frame(width: 40, height: 40)
                            .clipShape(Circle())
                        } else {
                            placeholderAvatar
                                .frame(width: 40, height: 40)
                        }

                        Circle()
                            .fill(Color.green)
                            .frame(width: 10, height: 10)
                            .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 2))
                            .offset(x: 2, y: 2)
                    }
                }

                NavigationLink(destination: UserProfileView(userId: post.authorId, userName: post.authorName, userAvatar: post.authorAvatar)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(post.authorName)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.primary)

                        HStack(spacing: 4) {
                            Text(lifeDaysDisplay(from: post.authorBirthDate))
                                .font(.caption2)
                                .foregroundColor(.cloudBlue)

                            Text("· \(timeAgo(from: post.createdAt))")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Spacer()

                Button(action: { showActionSheet = true }) {
                    Image(systemName: "ellipsis")
                        .foregroundColor(.secondary)
                }
            }
            .confirmationDialog("操作", isPresented: $showActionSheet, titleVisibility: .hidden) {
                if onFollow != nil {
                    Button("关注") {
                        onFollow?()
                    }
                }
                if onDelete != nil {
                    Button("删除", role: .destructive) {
                        onDelete?()
                    }
                }
                Button("取消", role: .cancel) {}
            }

            Text(post.content)
                .font(.body)
                .lineSpacing(4)
                .padding(.vertical, 4)

            if !post.images.isEmpty {
                VStack(spacing: 8) {
                    ForEach(post.images, id: \.self) { imageURL in
                        if let url = URL(string: imageURL) {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .empty:
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(.systemGray6))
                                        .frame(height: 200)
                                        .overlay(ProgressView())
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFill()
                                case .failure:
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(.systemGray6))
                                        .frame(height: 200)
                                        .overlay(
                                            Image(systemName: "photo")
                                                .foregroundColor(.secondary)
                                        )
                                @unknown default:
                                    EmptyView()
                                }
                            }
                            .frame(maxHeight: 300)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
            }

            HStack(spacing: 20) {
                Button(action: onLike) {
                    HStack(spacing: 4) {
                        Image(systemName: post.isLiked ? "heart.fill" : "heart")
                            .font(.caption)
                            .foregroundColor(post.isLiked ? .red : .secondary)
                        Text("\(post.likesCount)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Button(action: { showDetail = true }) {
                    HStack(spacing: 4) {
                        Image(systemName: "bubble.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(post.commentsCount)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                HStack(spacing: 4) {
                    Image(systemName: "sparkle")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(post.repostsCount)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
        )
        .sheet(isPresented: $showDetail) {
            PostDetailView(post: post)
        }
    }

    private var placeholderAvatar: some View {
        Circle()
            .fill(Color.cloudBlue.opacity(0.15))
            .overlay(
                Text(String(post.authorName.prefix(1)))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.cloudBlue)
            )
    }

    private func lifeDaysDisplay(from birthDateString: String?) -> String {
        guard let birthDateString = birthDateString else { return "生命的第 ? 天" }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let birthDate = formatter.date(from: birthDateString) else { return "生命的第 ? 天" }
        let days = Calendar.current.dateComponents([.day], from: birthDate, to: Date()).day ?? 0
        return "生命的第 \(days) 天"
    }

    private func timeAgo(from dateString: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var date = formatter.date(from: dateString)
        if date == nil {
            formatter.formatOptions = [.withInternetDateTime]
            date = formatter.date(from: dateString)
        }
        guard let validDate = date else { return "" }
        let interval = Date().timeIntervalSince(validDate)
        if interval < 60 { return "刚刚" }
        else if interval < 3600 { return "\(Int(interval / 60))m ago" }
        else if interval < 86400 { return "\(Int(interval / 3600))h ago" }
        else { return "\(Int(interval / 86400))d ago" }
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

struct PostDetailView: View {
    let post: Post
    @Environment(\.dismiss) private var dismiss
    @State private var comments: [Comment] = []
    @State private var inputText = ""
    @State private var isLoading = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 0) {
                        postSection
                        commentsSection
                    }
                }

                inputBar
            }
            .navigationTitle("动态详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                Task {
                    await loadComments()
                }
            }
        }
    }

    private var postSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ZStack(alignment: .bottomTrailing) {
                    Circle()
                        .fill(Color.cloudBlue.opacity(0.15))
                        .frame(width: 40, height: 40)

                    Text(String(post.authorName.prefix(1)))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.cloudBlue)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(post.authorName)
                        .font(.system(size: 15, weight: .semibold))

                    Text(timeAgo(from: post.createdAt))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }

            Text(post.content)
                .font(.body)
                .lineSpacing(4)
                .padding(.vertical, 4)

            if !post.images.isEmpty {
                VStack(spacing: 8) {
                    ForEach(post.images, id: \.self) { imageURL in
                        if let url = URL(string: imageURL) {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .empty:
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(.systemGray6))
                                        .frame(height: 200)
                                        .overlay(ProgressView())
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFill()
                                case .failure:
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(.systemGray6))
                                        .frame(height: 200)
                                        .overlay(
                                            Image(systemName: "photo")
                                                .foregroundColor(.secondary)
                                        )
                                @unknown default:
                                    EmptyView()
                                }
                            }
                            .frame(maxHeight: 300)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
            }

            HStack(spacing: 20) {
                HStack(spacing: 4) {
                    Image(systemName: post.isLiked ? "heart.fill" : "heart")
                        .font(.caption)
                        .foregroundColor(post.isLiked ? .red : .secondary)
                    Text("\(post.likesCount)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                HStack(spacing: 4) {
                    Image(systemName: "bubble.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(post.commentsCount)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                HStack(spacing: 4) {
                    Image(systemName: "sparkle")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(post.repostsCount)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
        )
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private var commentsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("评论 \(post.commentsCount)")
                    .font(.headline)
                    .fontWeight(.bold)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 24)

            if comments.isEmpty {
                Text("暂无评论，来说点什么吧")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 32)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(comments) { comment in
                        CommentRow(comment: comment)
                            .padding(.horizontal, 16)
                    }
                }
            }
        }
        .padding(.bottom, 16)
    }

    private var inputBar: some View {
        HStack(spacing: 12) {
            TextField("写评论...", text: $inputText)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color(.systemGray6))
                .cornerRadius(20)

            Button(action: {
                Task {
                    await sendComment()
                }
            }) {
                Image(systemName: "paperplane.fill")
                    .font(.title3)
                    .foregroundColor(.cloudBlue)
            }
            .disabled(inputText.isEmpty || isLoading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .overlay(
            Rectangle()
                .frame(height: 0.5)
                .foregroundColor(.gray.opacity(0.2)),
            alignment: .top
        )
    }

    private func loadComments() async {
        isLoading = true
        do {
            let data = try await CloudSelfAPI.shared.getComments(postId: post.id)
            await MainActor.run {
                self.comments = data
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
            }
        }
    }

    private func sendComment() async {
        guard !inputText.isEmpty else { return }
        do {
            let comment = try await CloudSelfAPI.shared.createComment(
                postId: post.id,
                content: inputText
            )
            await MainActor.run {
                self.comments.append(comment)
                self.inputText = ""
            }
        } catch {
            print("Create comment error: \(error)")
        }
    }

    private func timeAgo(from dateString: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var date = formatter.date(from: dateString)
        if date == nil {
            formatter.formatOptions = [.withInternetDateTime]
            date = formatter.date(from: dateString)
        }
        guard let validDate = date else { return "" }
        let interval = Date().timeIntervalSince(validDate)
        if interval < 60 { return "刚刚" }
        else if interval < 3600 { return "\(Int(interval / 60))m ago" }
        else if interval < 86400 { return "\(Int(interval / 3600))h ago" }
        else { return "\(Int(interval / 86400))d ago" }
    }
}

struct CommentRow: View {
    let comment: Comment

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Circle()
                    .fill(Color.cloudBlue.opacity(0.15))
                    .frame(width: 32, height: 32)
                    .overlay(
                        Text(String(comment.authorName.prefix(1)))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.cloudBlue)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(comment.authorName)
                        .font(.system(size: 14, weight: .semibold))

                    Text(timeAgo(from: comment.createdAt))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }

            Text(comment.content)
                .font(.body)
                .lineSpacing(4)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.03), radius: 6, x: 0, y: 2)
        )
    }

    private func timeAgo(from dateString: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var date = formatter.date(from: dateString)
        if date == nil {
            formatter.formatOptions = [.withInternetDateTime]
            date = formatter.date(from: dateString)
        }
        guard let validDate = date else { return "" }
        let interval = Date().timeIntervalSince(validDate)
        if interval < 60 { return "刚刚" }
        else if interval < 3600 { return "\(Int(interval / 60))m ago" }
        else if interval < 86400 { return "\(Int(interval / 3600))h ago" }
        else { return "\(Int(interval / 86400))d ago" }
    }
}
