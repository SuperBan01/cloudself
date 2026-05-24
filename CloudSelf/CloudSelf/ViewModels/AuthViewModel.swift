import Foundation
import Combine
import Supabase

class AuthViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var isLoading = false
    @Published var errorMessage: String?

    @Published var loginEmail = ""
    @Published var loginPassword = ""

    @Published var registerNickname = ""
    @Published var registerEmail = ""
    @Published var registerPassword = ""
    @Published var registerConfirmPassword = ""

    func login() async {
        guard !loginEmail.isEmpty, !loginPassword.isEmpty else {
            errorMessage = "邮箱和密码不能为空"
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            try await CloudSelfAPI.shared.signIn(
                email: loginEmail,
                password: loginPassword
            )
            let user = try await CloudSelfAPI.shared.getCurrentUser()
            await MainActor.run {
                self.currentUser = user
                self.isAuthenticated = true
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }

    func register() async {
        guard !registerNickname.isEmpty, !registerEmail.isEmpty, !registerPassword.isEmpty else {
            errorMessage = "请填写完整信息"
            return
        }

        guard registerPassword == registerConfirmPassword else {
            errorMessage = "两次输入的密码不一致"
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            try await CloudSelfAPI.shared.signUp(
                email: registerEmail,
                password: registerPassword,
                nickname: registerNickname
            )
            let user = try await CloudSelfAPI.shared.getCurrentUser()
            await MainActor.run {
                self.currentUser = user
                self.isAuthenticated = true
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }

    func logout() async {
        do {
            try await CloudSelfAPI.shared.signOut()
        } catch {
            print("Logout error: \(error)")
        }
        await MainActor.run {
            self.isAuthenticated = false
            self.currentUser = nil
            self.loginEmail = ""
            self.loginPassword = ""
            self.registerNickname = ""
            self.registerEmail = ""
            self.registerPassword = ""
            self.registerConfirmPassword = ""
        }
    }

    // MARK: - 测试账号快速登录
    func quickTestLogin() async {
        let testEmail = "test@cloudself.app"
        let testPassword = "Test123456!"
        let testNickname = "测试用户"

        isLoading = true
        errorMessage = nil

        do {
            // 先尝试登录
            try await CloudSelfAPI.shared.signIn(email: testEmail, password: testPassword)
            let user = try await CloudSelfAPI.shared.getCurrentUser()
            await MainActor.run {
                self.currentUser = user
                self.isAuthenticated = true
                self.isLoading = false
            }
        } catch {
            // 登录失败，可能是用户不存在，尝试注册
            do {
                try await CloudSelfAPI.shared.signUp(
                    email: testEmail,
                    password: testPassword,
                    nickname: testNickname
                )
                let user = try await CloudSelfAPI.shared.getCurrentUser()
                await MainActor.run {
                    self.currentUser = user
                    self.isAuthenticated = true
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = "测试账号登录失败: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
}
