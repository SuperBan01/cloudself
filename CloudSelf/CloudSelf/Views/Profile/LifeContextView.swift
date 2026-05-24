import SwiftUI

struct LifeContextView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var inputText = ""
    @State private var showMemoryCollection = false
    @State private var stats = LifeContextStat(memoryFragments: 0, awarenessTokens: 0)
    @State private var memories: [MemoryToken] = []
    @State private var isLoading = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 0) {
                        statsSection
                        puzzleCardSection
                        timelineSection
                    }
                }

                inputBar
            }
            .navigationTitle("")
            .navigationBarHidden(true)
            .sheet(isPresented: $showMemoryCollection) {
                MemoryCollectionView()
            }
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
                self.memories = response.tokens
                self.stats = response.stats
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
            }
        }
    }

    private func sendMemory() async {
        guard !inputText.isEmpty else { return }
        do {
            let token = try await CloudSelfAPI.shared.createMemoryToken(
                type: .text,
                content: inputText,
                tags: []
            )
            await MainActor.run {
                self.memories.insert(token, at: 0)
                self.inputText = ""
            }
            // 刷新统计
            await loadData()
        } catch {
            print("Create memory token error: \(error)")
        }
    }

    private func deleteMemory(_ memory: MemoryToken) async {
        do {
            try await CloudSelfAPI.shared.deleteMemoryToken(id: memory.id)
            await MainActor.run {
                self.memories.removeAll { $0.id == memory.id }
            }
            // 刷新统计
            await loadData()
        } catch {
            print("Delete memory token error: \(error)")
        }
    }

    private var statsSection: some View {
        HStack(spacing: 12) {
            StatCard(
                title: "存证记忆",
                value: "\(stats.memoryFragments)",
                unit: "个片段",
                color: .cloudBlue
            )

            StatCard(
                title: "意识 Token",
                value: "\(stats.awarenessTokens)",
                unit: "",
                color: .cloudBlue,
                showSparkle: true
            )
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private var puzzleCardSection: some View {
        Button(action: { showMemoryCollection = true }) {
            VStack(alignment: .leading, spacing: 8) {
                Text("完善人生拼图")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.white)

                Text("进入内置题库，唤醒被遗忘的记忆")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.9))

                HStack {
                    Text("开启引导问答")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.cloudBlue)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white)
                        .cornerRadius(16)

                    Spacer()
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.cloudBlue)
            )
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private var timelineSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.caption)
                        .foregroundColor(.cloudBlue)
                    Text("记忆时间轴")
                        .font(.headline)
                        .fontWeight(.bold)
                }

                Spacer()

                Text("SORT BY DATE")
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundColor(.cloudBlue)
            }
            .padding(.horizontal, 16)
            .padding(.top, 24)

            LazyVStack(spacing: 12) {
                ForEach(memories) { memory in
                    MemoryTimelineRow(memory: memory)
                        .padding(.horizontal, 16)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                Task {
                                    await deleteMemory(memory)
                                }
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                }
            }
        }
        .padding(.bottom, 16)
    }

    private var inputBar: some View {
        HStack(spacing: 12) {
            Button(action: {}) {
                Image(systemName: "photo")
                    .font(.title3)
                    .foregroundColor(.secondary)
            }

            TextField("记录此刻的记忆...", text: $inputText)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color(.systemGray6))
                .cornerRadius(20)

            Button(action: {
                Task {
                    await sendMemory()
                }
            }) {
                Image(systemName: "paperplane.fill")
                    .font(.title3)
                    .foregroundColor(.cloudBlue)
            }
            .disabled(inputText.isEmpty)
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
}

struct StatCard: View {
    let title: String
    let value: String
    let unit: String
    let color: Color
    var showSparkle: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.primary)

                if !unit.isEmpty {
                    Text(unit)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                if showSparkle {
                    Image(systemName: "sparkle")
                        .font(.caption2)
                        .foregroundColor(color)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
        )
    }
}

struct MemoryTimelineRow: View {
    let memory: MemoryToken

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(formattedDate(memory.date))
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)

                Spacer()

                HStack(spacing: 4) {
                    Image(systemName: "sparkle")
                        .font(.caption2)
                        .foregroundColor(.cloudBlue)
                    Text("\(memory.tokenCount) Tokens")
                        .font(.caption2)
                        .foregroundColor(.cloudBlue)
                }
            }

            Text(memory.content)
                .font(.body)
                .lineSpacing(4)
                .lineLimit(3)

            if !memory.tags.isEmpty {
                HStack(spacing: 8) {
                    ForEach(memory.tags, id: \.self) { tag in
                        Text("#\(tag)")
                            .font(.caption2)
                            .foregroundColor(.cloudBlue)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.cloudBlue.opacity(0.08))
                            .cornerRadius(4)
                    }
                }
            }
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
