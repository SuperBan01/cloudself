import SwiftUI

struct MemoryCollectionView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var messages: [ChatMessage] = []
    @State private var inputText = ""
    @State private var currentStep = 0
    @State private var isLoading = false
    @State private var currentCategory = "记忆唤醒"
    @State private var askedQuestions: [String] = []
    private let maxQuestions = 10

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                progressHeader

                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(messages) { message in
                                MessageBubble(message: message)
                            }
                            if isLoading {
                                HStack {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                    Text("云云正在思考...")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                                .id("loading-indicator")
                            }
                        }
                        .padding(16)
                    }
                    .onChange(of: messages.count) { _ in
                        scrollToBottom(proxy: proxy)
                    }
                    .onChange(of: isLoading) { loading in
                        if loading {
                            withAnimation {
                                proxy.scrollTo("loading-indicator", anchor: .bottom)
                            }
                        }
                    }
                }

                inputSection
            }
            .navigationTitle("记忆收集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("返回") { dismiss() }
                }
            }
            .onAppear {
                if messages.isEmpty {
                    Task {
                        await fetchAndShowQuestion(isFirst: true)
                    }
                }
            }
        }
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        if let last = messages.last {
            withAnimation {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }

    private var progressHeader: some View {
        VStack(spacing: 8) {
            HStack {
                Text(currentCategory)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Spacer()

                Text("\(min(currentStep, maxQuestions))/\(maxQuestions)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.systemGray5))
                        .frame(height: 4)

                    Capsule()
                        .fill(Color.cloudBlue)
                        .frame(width: geo.size.width * CGFloat(min(currentStep, maxQuestions)) / CGFloat(maxQuestions), height: 4)
                }
            }
            .frame(height: 4)
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .overlay(
            Rectangle()
                .frame(height: 0.5)
                .foregroundColor(.gray.opacity(0.2)),
            alignment: .bottom
        )
    }

    private var inputSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Button(action: {}) {
                    Image(systemName: "photo")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }

                Button(action: {}) {
                    Image(systemName: "mic")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }

                TextField("在这里记录你的记忆...", text: $inputText, axis: .vertical)
                    .lineLimit(3...6)
                    .padding(10)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)

                Button(action: {
                    Task {
                        await sendMessage()
                    }
                }) {
                    Image(systemName: "paperplane.fill")
                        .font(.title3)
                        .foregroundColor(isLoading ? .secondary : .cloudBlue)
                }
                .disabled(inputText.isEmpty || isLoading)
            }

            HStack(spacing: 12) {
                Button(action: {}) {
                    Text("暂存")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color(.systemGray6))
                        .cornerRadius(16)
                }

                Button(action: {
                    Task {
                        await skipQuestion()
                    }
                }) {
                    Text("跳过此题")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color(.systemGray6))
                        .cornerRadius(16)
                }

                Spacer()

                Button(action: {
                    Task {
                        await nextQuestion()
                    }
                }) {
                    Text("下一题")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.cloudBlue)
                        .cornerRadius(16)
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .overlay(
            Rectangle()
                .frame(height: 0.5)
                .foregroundColor(.gray.opacity(0.2)),
            alignment: .top
        )
    }

    private func fetchAndShowQuestion(isFirst: Bool = false) async {
        isLoading = true
        do {
            let response = try await CloudSelfAPI.shared.generateMemoryQuestion(
                category: nil,
                previousQuestions: askedQuestions
            )
            await MainActor.run {
                self.currentCategory = response.category
                if isFirst {
                    self.addAIMessage(response.greeting)
                }
                self.askedQuestions.append(response.question)
                self.addAIMessage(response.question)
                if isFirst {
                    self.currentStep = 1
                } else if self.currentStep < self.maxQuestions {
                    self.currentStep += 1
                }
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
                self.addAIMessage("抱歉，连接意识库时出现了问题，请稍后再试。")
            }
        }
    }

    private func sendMessage() async {
        guard !inputText.isEmpty else { return }

        let answer = inputText
        let userMessage = ChatMessage(
            sender: .user,
            content: answer,
            timestamp: Date(),
            actions: nil
        )
        await MainActor.run {
            messages.append(userMessage)
            inputText = ""
        }

        // Save as memory token
        do {
            _ = try await CloudSelfAPI.shared.createMemoryToken(
                type: .text,
                content: answer,
                tags: ["记忆收集", currentCategory]
            )
        } catch {
            print("Save memory token error: \(error)")
        }

        // Fetch next question if within limit
        if currentStep < maxQuestions {
            await fetchAndShowQuestion()
        } else {
            await MainActor.run {
                addAIMessage("谢谢你分享这些珍贵的记忆。它们已经被安全地存入你的意识库中。要继续探索更多吗？")
            }
        }
    }

    private func nextQuestion() async {
        if currentStep < maxQuestions {
            await fetchAndShowQuestion()
        }
    }

    private func skipQuestion() async {
        if currentStep < maxQuestions {
            await fetchAndShowQuestion()
        }
    }

    private func addAIMessage(_ content: String) {
        let message = ChatMessage(
            sender: .ai,
            content: content,
            timestamp: Date(),
            actions: nil
        )
        messages.append(message)
    }
}

struct MessageBubble: View {
    let message: ChatMessage

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if message.sender == .ai {
                ZStack {
                    Circle()
                        .fill(Color.cloudBlue.opacity(0.1))
                        .frame(width: 36, height: 36)

                    Image(systemName: "cloud.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.cloudBlue)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(message.content)
                        .font(.body)
                        .lineSpacing(4)
                        .padding(12)
                        .background(Color(.systemGray6))
                        .cornerRadius(16)
                        .cornerRadius(4, corners: [.topLeft])

                    if let actions = message.actions {
                        HStack(spacing: 8) {
                            ForEach(actions) { action in
                                Button(action.title) {}
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(action.style == .primary ? .white : .cloudBlue)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(action.style == .primary ? Color.cloudBlue : Color.cloudBlue.opacity(0.1))
                                    .cornerRadius(16)
                            }
                        }
                    }
                }

                Spacer()
            } else {
                Spacer()

                Text(message.content)
                    .font(.body)
                    .lineSpacing(4)
                    .padding(12)
                    .foregroundColor(.white)
                    .background(Color.cloudBlue)
                    .cornerRadius(16)
                    .cornerRadius(4, corners: [.topRight])
            }
        }
    }
}

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}
