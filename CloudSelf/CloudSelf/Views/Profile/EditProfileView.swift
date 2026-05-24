import SwiftUI
import PhotosUI

struct EditProfileView: View {
    let user: User?
    var onSave: ((User) -> Void)?
    @Environment(\.dismiss) private var dismiss
    @State private var nickname: String = ""
    @State private var bio: String = ""
    @State private var motto: String = ""
    @State private var birthDate: Date = Date()
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImageData: Data?
    @State private var isLoading = false
    @State private var avatarURL: String?

    var body: some View {
        NavigationView {
            Form {
                Section("头像") {
                    HStack {
                        Spacer()
                        PhotosPicker(selection: $selectedItem, matching: .images) {
                            ZStack(alignment: .bottomTrailing) {
                                Group {
                                    if let selectedImageData, let uiImage = UIImage(data: selectedImageData) {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFill()
                                    } else if let avatarURL = user?.avatar, let url = URL(string: avatarURL) {
                                        AsyncImage(url: url) { phase in
                                            if let image = phase.image {
                                                image.resizable().scaledToFill()
                                            } else {
                                                placeholderAvatar
                                            }
                                        }
                                    } else {
                                        placeholderAvatar
                                    }
                                }
                                .frame(width: 80, height: 80)
                                .clipShape(Circle())

                                Image(systemName: "camera.fill")
                                    .font(.caption)
                                    .foregroundColor(.white)
                                    .padding(6)
                                    .background(Color.cloudBlue)
                                    .clipShape(Circle())
                                    .offset(x: 4, y: 4)
                            }
                        }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                    .onChange(of: selectedItem) { newItem in
                        Task {
                            if let data = try? await newItem?.loadTransferable(type: Data.self) {
                                await MainActor.run {
                                    self.selectedImageData = data
                                }
                            }
                        }
                    }
                }

                Section("基本信息") {
                    TextField("昵称", text: $nickname)
                    TextField("简介", text: $bio, axis: .vertical)
                        .lineLimit(3...5)
                }

                Section("格言") {
                    TextField("输入你的格言", text: $motto, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("出生日期") {
                    DatePicker("", selection: $birthDate, displayedComponents: .date)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                }
            }
            .navigationTitle("编辑资料")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        saveProfile()
                    }
                    .fontWeight(.semibold)
                    .disabled(isLoading)
                }
            }
            .onAppear {
                nickname = user?.nickname ?? ""
                bio = user?.bio ?? ""
                motto = user?.motto ?? ""
                avatarURL = user?.avatar
                if let birthString = user?.birthDate {
                    let formatter = DateFormatter()
                    formatter.dateFormat = "yyyy-MM-dd"
                    formatter.timeZone = TimeZone(identifier: "UTC")
                    birthDate = formatter.date(from: birthString) ?? Date()
                }
            }
        }
    }

    private var placeholderAvatar: some View {
        Circle()
            .fill(Color.cloudBlue.opacity(0.2))
            .overlay(
                Text(nickname.prefix(1).isEmpty ? "云" : nickname.prefix(1))
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.cloudBlue)
            )
    }

    private func saveProfile() {
        Task {
            isLoading = true
            do {
                var finalAvatarURL = avatarURL

                if let imageData = selectedImageData {
                    finalAvatarURL = try await uploadAvatar(imageData: imageData)
                }

                let updated = try await CloudSelfAPI.shared.updateProfile(
                    nickname: nickname,
                    bio: bio,
                    motto: motto,
                    birthDate: birthDate,
                    avatarURL: finalAvatarURL
                )
                await MainActor.run {
                    onSave?(updated)
                    dismiss()
                    isLoading = false
                }
            } catch {
                print("Update profile error: \(error)")
                await MainActor.run {
                    isLoading = false
                }
            }
        }
    }

    private func uploadAvatar(imageData: Data) async throws -> String {
        let uploadInfo = try await CloudSelfAPI.shared.getAvatarUploadURL(
            fileName: "avatar.jpg",
            contentType: "image/jpeg"
        )

        guard let signedURL = URL(string: uploadInfo.signedUrl) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: signedURL)
        request.httpMethod = "PUT"
        request.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        request.httpBody = imageData

        let (_, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.unknown
        }

        return uploadInfo.publicUrl
    }
}
