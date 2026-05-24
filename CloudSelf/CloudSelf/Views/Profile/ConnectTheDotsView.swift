import SwiftUI

struct ConnectTheDotsView: View {
    @Environment(\.presentationMode) private var presentationMode
    @State private var showGenerating = false
    @State private var tokens: [MemoryToken] = []
    @State private var insights: [String] = []
    @State private var isLoading = false
    @State private var showInsightsResult = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                headerSection
                timelineVisualization
                tokenLibrarySection
                bottomAction
            }
            .navigationTitle("")
            .navigationBarHidden(true)
            .onAppear {
                Task {
                    await loadData()
                }
            }
        }
    }

    private func loadData() async {
        isLoading = true
        do {
            let response = try await CloudSelfAPI.shared.getMemoryTokens()
            await MainActor.run {
                self.tokens = response.tokens
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
            }
        }
    }

    private func generateInsights() async {
        showGenerating = true
        do {
            let result = try await CloudSelfAPI.shared.connectTheDots()
            await MainActor.run {
                self.insights = result.insights
                self.showGenerating = false
                self.showInsightsResult = true
            }
        } catch {
            await MainActor.run {
                self.showGenerating = false
            }
        }
    }

    private var headerSection: some View {
        HStack {
            Button(action: { presentationMode.wrappedValue.dismiss() }) {
                Image(systemName: "chevron.left")
                    .font(.title3)
                    .foregroundColor(.primary)
            }

            Spacer()

            HStack(spacing: 6) {
                Image(systemName: "cloud.fill")
                    .font(.caption)
                    .foregroundColor(.cloudBlue)
                Text("云己")
                    .font(.subheadline)
                    .fontWeight(.bold)
                Text("|")
                    .foregroundColor(.secondary)
                Text("Connect")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Circle()
                .fill(Color(.systemGray5))
                .frame(width: 32, height: 32)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var timelineVisualization: some View {
        VStack(spacing: 16) {
            Text("TODAY")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.secondary)
                .tracking(2)

            ZStack {
                // Curved timeline visualization
                TimelineShape()
                    .stroke(Color.cloudBlue.opacity(0.3), lineWidth: 2)
                    .frame(height: 180)

                TimelineShape()
                    .trim(from: 0, to: 0.6)
                    .stroke(Color.cloudBlue, lineWidth: 3)
                    .frame(height: 180)

                // Birth point
                HStack {
                    Circle()
                        .fill(Color.cloudBlue)
                        .frame(width: 12, height: 12)
                        .overlay(
                            Circle()
                                .stroke(Color.white, lineWidth: 2)
                        )

                    Text("you're born")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Spacer()
                }
                .offset(y: 60)

                // Today point
                HStack {
                    Spacer()

                    Text("your life, today")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.cloudBlue)

                    Circle()
                        .fill(Color.white)
                        .frame(width: 16, height: 16)
                        .overlay(
                            Circle()
                                .stroke(Color.cloudBlue, lineWidth: 3)
                        )
                }
                .offset(y: -20)

                // Intermediate dots
                HStack {
                    Spacer()
                    Circle()
                        .fill(Color.cloudBlue)
                        .frame(width: 8, height: 8)
                        .offset(x: -40, y: 20)
                    Spacer()
                }
            }

            HStack {
                Text("← THE PAST")
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)

                Spacer()

                Text("THE FUTURE →")
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 20)
    }

    private var tokenLibrarySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("意识 TOKEN 库")
                    .font(.headline)
                    .fontWeight(.bold)

                Spacer()

                Text("已连接 12 个节点")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.cloudBlue)
            }
            .padding(.horizontal, 16)

            LazyVStack(spacing: 12) {
                ForEach(tokens) { token in
                    TokenLibraryRow(token: token)
                        .padding(.horizontal, 16)
                }
            }
        }
        .padding(.top, 16)
    }

    private var bottomAction: some View {
        VStack(spacing: 0) {
            Button(action: {
                Task { await generateInsights() }
            }) {
                Text("串联意识 · 生成未来")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(red: 0.15, green: 0.15, blue: 0.15))
                    )
                    .padding(.horizontal, 16)
                    .padding(.vertical, 16)
            }
            .disabled(isLoading || showGenerating)
        }
        .alert("串联意识中", isPresented: $showGenerating) {
            Button("好的", role: .cancel) {}
        } message: {
            Text("正在分析你的记忆碎片并生成人生脉络，请稍候...")
        }
        .sheet(isPresented: $showInsightsResult) {
            InsightsResultView(insights: insights)
        }
    }
}

struct InsightsResultView: View {
    let insights: [String]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("你的人生脉络")
                        .font(.system(size: 24, weight: .bold))

                    if insights.isEmpty {
                        Text("暂无洞察，多记录一些记忆后再来试试吧。")
                            .font(.body)
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(Array(insights.enumerated()), id: \.offset) { index, insight in
                            HStack(alignment: .top, spacing: 12) {
                                Text("\(index + 1)")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                    .frame(width: 24, height: 24)
                                    .background(Color.cloudBlue)
                                    .clipShape(Circle())

                                Text(insight)
                                    .font(.body)
                                    .lineSpacing(4)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("洞察结果")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}

struct TimelineShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let start = CGPoint(x: 20, y: rect.midY)
        let end = CGPoint(x: rect.width - 20, y: rect.midY - 60)

        path.move(to: start)
        path.addCurve(
            to: end,
            control1: CGPoint(x: rect.width * 0.3, y: rect.midY - 80),
            control2: CGPoint(x: rect.width * 0.7, y: rect.midY + 40)
        )

        return path
    }
}

struct TokenLibraryRow: View {
    let token: MemoryToken

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Type indicator
            ZStack {
                Circle()
                    .fill(token.typeColor.opacity(0.1))
                    .frame(width: 40, height: 40)

                Image(systemName: token.typeIcon)
                    .font(.system(size: 18))
                    .foregroundColor(token.typeColor)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(token.type.rawValue)
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(token.typeColor)

                    Text(formattedDate(token.date))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                Text(token.content)
                    .font(.body)
                    .lineSpacing(4)
            }

            Spacer()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
        )
    }

    private func formattedDate(_ dateString: String) -> String {
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var date = isoFormatter.date(from: dateString)
        if date == nil {
            isoFormatter.formatOptions = [.withInternetDateTime]
            date = isoFormatter.date(from: dateString)
        }
        guard let validDate = date else { return dateString }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy.MM.dd"
        return formatter.string(from: validDate)
    }
}

extension MemoryToken {
    var typeColor: Color {
        switch type {
        case .diary: return .cloudBlue
        case .voice: return .purple
        case .image: return .orange
        case .text: return .green
        }
    }

    var typeIcon: String {
        switch type {
        case .diary: return "doc.text"
        case .voice: return "waveform"
        case .image: return "photo"
        case .text: return "text.alignleft"
        }
    }
}
