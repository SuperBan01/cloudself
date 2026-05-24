import SwiftUI

struct AuthView: View {
    @ObservedObject var viewModel: AuthViewModel
    @State private var isLogin = true
    @State private var rememberMe = false
    @State private var showPassword = false
    @State private var showDevAlert = false
    @State private var isFloating = false
    @State private var isSmiling = false
    @State private var blink = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                headerSection
                mascotSection
                tabSection
                formSection
                actionSection
                footerSection
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(Color(.systemBackground))
        .ignoresSafeArea(.container, edges: .top)
    }

    private var headerSection: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "cloud.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.cloudBlue)
                Text("云己")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.primary)
            }

            Text("数字永生，让记忆跨越时空")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.top, 60)
    }

    private var mascotSection: some View {
        ZStack {
            Circle()
                .fill(Color.cloudBlue.opacity(0.1))
                .frame(width: 140, height: 140)

            Image(systemName: "cloud.fill")
                .font(.system(size: 80))
                .foregroundColor(.white)
                .shadow(color: .cloudBlue.opacity(0.3), radius: 20, x: 0, y: 10)

            // Face
            VStack(spacing: 8) {
                HStack(spacing: 16) {
                    Circle()
                        .fill(Color.black.opacity(0.7))
                        .frame(width: 8, height: 8)
                        .scaleEffect(y: blink ? 0.1 : 1)
                    Circle()
                        .fill(Color.black.opacity(0.7))
                        .frame(width: 8, height: 8)
                        .scaleEffect(y: blink ? 0.1 : 1)
                }
                .padding(.top, 8)

                // Smile
                Path { path in
                    path.move(to: CGPoint(x: 0, y: 2))
                    path.addQuadCurve(to: CGPoint(x: 16, y: 2), control: CGPoint(x: 8, y: 8))
                }
                .stroke(Color.pink.opacity(0.6), lineWidth: 2.5)
                .frame(width: 16, height: 10)
                .scaleEffect(isSmiling ? 1.15 : 0.9)
            }
            .offset(y: 4)
        }
        .frame(height: 180)
        .offset(y: isFloating ? -6 : 6)
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                isFloating.toggle()
            }
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true).delay(0.3)) {
                isSmiling.toggle()
            }
            startBlinking()
        }
    }

    private func startBlinking() {
        Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { _ in
            withAnimation(.easeInOut(duration: 0.1)) {
                blink = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.easeInOut(duration: 0.1)) {
                    blink = false
                }
            }
        }
    }

    private var tabSection: some View {
        HStack(spacing: 32) {
            Button(action: { isLogin = true }) {
                VStack(spacing: 4) {
                    Text("登录")
                        .font(.system(size: 18, weight: isLogin ? .bold : .medium))
                        .foregroundColor(isLogin ? .cloudBlue : .secondary)

                    if isLogin {
                        Capsule()
                            .fill(Color.cloudBlue)
                            .frame(width: 24, height: 3)
                    } else {
                        Color.clear.frame(height: 3)
                    }
                }
            }

            Button(action: { isLogin = false }) {
                VStack(spacing: 4) {
                    Text("注册")
                        .font(.system(size: 18, weight: !isLogin ? .bold : .medium))
                        .foregroundColor(!isLogin ? .cloudBlue : .secondary)

                    if !isLogin {
                        Capsule()
                            .fill(Color.cloudBlue)
                            .frame(width: 24, height: 3)
                    } else {
                        Color.clear.frame(height: 3)
                    }
                }
            }
        }
        .padding(.vertical, 24)
    }

    private var formSection: some View {
        VStack(spacing: 16) {
            if !isLogin {
                AuthTextField(
                    icon: "person",
                    placeholder: "昵称",
                    text: $viewModel.registerNickname
                )
            }

            AuthTextField(
                icon: "envelope",
                placeholder: "邮箱",
                text: isLogin ? $viewModel.loginEmail : $viewModel.registerEmail
            )
            .textContentType(.emailAddress)
            .keyboardType(.emailAddress)
            .autocapitalization(.none)

            HStack(spacing: 12) {
                Image(systemName: "lock")
                    .foregroundColor(.secondary)
                    .frame(width: 20)

                if showPassword {
                    TextField("请输入密码", text: isLogin ? $viewModel.loginPassword : $viewModel.registerPassword)
                        .textContentType(isLogin ? .password : .newPassword)
                } else {
                    SecureField("请输入密码", text: isLogin ? $viewModel.loginPassword : $viewModel.registerPassword)
                        .textContentType(isLogin ? .password : .newPassword)
                }

                Button(action: { showPassword.toggle() }) {
                    Image(systemName: showPassword ? "eye" : "eye.slash")
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)

            if !isLogin {
                HStack(spacing: 12) {
                    Image(systemName: "lock.rotation")
                        .foregroundColor(.secondary)
                        .frame(width: 20)

                    SecureField("确认密码", text: $viewModel.registerConfirmPassword)
                        .textContentType(.newPassword)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }
        }
        .padding(.horizontal, 24)
    }

    private var actionSection: some View {
        VStack(spacing: 12) {
            if isLogin {
                HStack {
                    Button(action: { rememberMe.toggle() }) {
                        HStack(spacing: 6) {
                            Image(systemName: rememberMe ? "checkmark.square.fill" : "square")
                                .foregroundColor(rememberMe ? .cloudBlue : .secondary)
                            Text("记住我")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }

                    Spacer()

                    Button("忘记密码?") {}
                        .font(.subheadline)
                        .foregroundColor(.cloudBlue)
                }
                .padding(.horizontal, 24)
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal, 24)
            }

            HStack {
                Button(action: {
                    Task {
                        await isLogin ? viewModel.login() : viewModel.register()
                    }
                }) {
                    Group {
                        if viewModel.isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text(isLogin ? "立即登录" : "立即注册")
                                .font(.system(size: 17, weight: .semibold))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                }
                .foregroundColor(.white)
                .background(Color.cloudBlue)
                .cornerRadius(12)
                .disabled(viewModel.isLoading)
            }
            .padding(.horizontal, 24)

            // 测试账号快速登录
            Button(action: {
                Task {
                    await viewModel.quickTestLogin()
                }
            }) {
                Text("测试账号快速登录")
                    .font(.subheadline)
                    .foregroundColor(.cloudBlue)
            }
            .disabled(viewModel.isLoading)
            .padding(.top, 8)
        }
        .padding(.top, 16)
        .frame(maxWidth: .infinity)
    }

    private var footerSection: some View {
        (Text("登录即代表您同意 ") +
        Text("用户协议").foregroundColor(.cloudBlue).bold() +
        Text(" 和 ") +
        Text("隐私政策").foregroundColor(.cloudBlue).bold())
            .font(.caption2)
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding(.top, 24)
            .padding(.bottom, 32)
            .padding(.horizontal, 24)
    }
}

struct AuthTextField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
                .frame(width: 20)

            TextField(placeholder, text: $text)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

extension Color {
    static let cloudBlue = Color(red: 0.29, green: 0.49, blue: 1.0)
}
