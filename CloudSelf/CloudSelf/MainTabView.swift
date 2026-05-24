import SwiftUI

struct MainTabView: View {
    @ObservedObject var authViewModel: AuthViewModel
    @StateObject private var feedViewModel = FeedViewModel()
    @State private var selectedTab = 0
    @State private var showNewPost = false

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                FeedView(viewModel: feedViewModel)
                    .tabItem {
                        Image(systemName: "house")
                        Text("广场")
                    }
                    .tag(0)

                ProfileView(authViewModel: authViewModel)
                    .tabItem {
                        Image(systemName: "person")
                        Text("个人")
                    }
                    .tag(1)
            }
            .accentColor(.cloudBlue)

            // Floating button overlay
            HStack {
                Spacer()

                Button(action: { showNewPost = true }) {
                    Image(systemName: "plus")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.cloudBlue)
                        .clipShape(Circle())
                        .shadow(color: .cloudBlue.opacity(0.4), radius: 12, x: 0, y: 6)
                }
                .offset(y: -8)

                Spacer()
            }
            .padding(.bottom, 8)
        }
        .background(Color(.systemBackground))
        .sheet(isPresented: $showNewPost) {
            NewPostView(viewModel: feedViewModel)
        }
    }
}
