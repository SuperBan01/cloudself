import SwiftUI

struct ProfileView: View {
    @ObservedObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = ProfileViewModel()
    @State private var showSettings = false
    @State private var showEditProfile = false
    @State private var showLifeContext = false
    @State private var showConnectTheDots = false
    @State private var showLogoutConfirm = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    headerSection
                    statsSection
                    mottoSection
                    tokenSection
                }
            }
            .navigationTitle("")
            .navigationBarHidden(true)
            .background(Color(.systemBackground))
            .ignoresSafeArea(.container, edges: .top)
            .onAppear {
                Task {
                    await viewModel.loadUserPosts()
                    // 刷新用户信息，确保 memoryTokensCount 等统计数字是最新的
                    do {
                        let user = try await CloudSelfAPI.shared.getCurrentUser()
                        await MainActor.run {
                            authViewModel.currentUser = user
                        }
                    } catch {
                        print("Refresh user error: \(error)")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showEditProfile) {
                EditProfileView(user: authViewModel.currentUser) { updated in
                    authViewModel.currentUser = updated
                }
            }
            .alert("确认退出", isPresented: $showLogoutConfirm) {
                Button("取消", role: .cancel) {}
                Button("退出", role: .destructive) {
                    Task {
                        await authViewModel.logout()
                    }
                }
            } message: {
                Text("退出后将需要重新登录")
            }
            .background(
                Group {
                    NavigationLink(
                        destination: LifeContextView(),
                        isActive: $showLifeContext
                    ) { EmptyView() }
                    NavigationLink(
                        destination: ConnectTheDotsView(),
                        isActive: $showConnectTheDots
                    ) { EmptyView() }
                }
            )
        }
    }

    private var headerSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text("个人页")
                    .font(.system(size: 20, weight: .bold))
                Spacer()
                Menu {
                    Button(action: { showEditProfile = true }) {
                        Label("编辑资料", systemImage: "pencil")
                    }
                    Button(action: { showSettings = true }) {
                        Label("设置", systemImage: "gearshape")
                    }
                    Button(role: .destructive, action: { showLogoutConfirm = true }) {
                        Label("退出登录", systemImage: "arrow.right.square")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.title3)
                        .foregroundColor(.primary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 52)

            ZStack(alignment: .bottomTrailing) {
                Group {
                    if let avatarURL = authViewModel.currentUser?.avatar, let url = URL(string: avatarURL) {
                        AsyncImage(url: url) { phase in
                            if let image = phase.image {
                                image
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                placeholderAvatar
                            }
                        }
                    } else {
                        placeholderAvatar
                    }
                }
                .frame(width: 90, height: 90)
                .clipShape(Circle())
                .shadow(color: .cloudBlue.opacity(0.3), radius: 15, x: 0, y: 8)

                Circle()
                    .fill(Color.green)
                    .frame(width: 18, height: 18)
                    .overlay(
                        Circle()
                            .stroke(Color(.systemBackground), lineWidth: 3)
                    )
                    .offset(x: 4, y: 4)
            }

            Text(authViewModel.currentUser?.nickname ?? "云己")
                .font(.system(size: 22, weight: .bold))
                .padding(.top, 8)
        }
    }

    private var statsSection: some View {
        HStack(spacing: 0) {
            StatItem(value: formatCount(authViewModel.currentUser?.followingCount ?? 1204), label: "关注")
            StatItem(value: formatCount(authViewModel.currentUser?.followersCount ?? 52800), label: "粉丝")
            StatItem(value: formatCount(authViewModel.currentUser?.likesCount ?? 892), label: "获赞")
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 32)
    }

    private var mottoSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Image(systemName: "quote.opening")
                    .font(.caption)
                    .foregroundColor(.cloudBlue)
                Text(!(authViewModel.currentUser?.bio.isEmpty ?? true) ? "简介" : "格言")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.cloudBlue)
            }

            let displayText = !(authViewModel.currentUser?.bio.isEmpty ?? true)
                ? (authViewModel.currentUser?.bio ?? "")
                : (authViewModel.currentUser?.motto ?? "生命的本质是记忆与连接，每一个 Token 都是不朽的碎片。")

            Text("\"\(displayText)\"")
                .font(.body)
                .lineSpacing(4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
        )
        .padding(.horizontal, 16)
    }

    private var tokenSection: some View {
        VStack(spacing: 12) {
            Button(action: { showLifeContext = true }) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("已记录的 意识 Token")
                            .font(.subheadline)
                            .foregroundColor(.primary)

                        Text("\(authViewModel.currentUser?.memoryTokensCount ?? 4280) 个碎片")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Text("LIVE")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.cloudBlue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.cloudBlue.opacity(0.1))
                        .cornerRadius(4)

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.systemBackground))
                        .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
                )
            }

            Button(action: { showConnectTheDots = true }) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Connect the Dots")
                            .font(.subheadline)
                            .foregroundColor(.primary)

                        Text("串联记忆，生成人生脉络")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Text("12 节点")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.cloudBlue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.cloudBlue.opacity(0.1))
                        .cornerRadius(4)

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.systemBackground))
                        .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
                )
            }

            // 个人动态列表
            if !viewModel.userPosts.isEmpty {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("我的动态")
                            .font(.headline)
                            .fontWeight(.bold)
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.userPosts) { post in
                            StreamRowView(post: post, onLike: {
                                Task {
                                    // 点赞功能暂留空
                                }
                            }, onDelete: {
                                Task {
                                    await viewModel.deletePost(postId: post.id)
                                }
                            })
                            .padding(.horizontal, 16)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 32)
    }

    private var placeholderAvatar: some View {
        Circle()
            .fill(
                LinearGradient(
                    colors: [.cloudBlue, .cloudBlue.opacity(0.7)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                Text((authViewModel.currentUser?.nickname ?? "云").prefix(1))
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(.white)
            )
    }

    private func formatCount(_ count: Int) -> String {
        if count >= 10000 {
            return String(format: "%.1fk", Double(count) / 1000)
        }
        return "\(count)"
    }
}

struct StatItem: View {
    let value: String
    let label: String

    init(value: Int, label: String) {
        self.value = "\(value)"
        self.label = label
    }

    init(value: String, label: String) {
        self.value = value
        self.label = label
    }

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold))

            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
