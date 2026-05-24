import SwiftUI
import PhotosUI

struct NewPostView: View {
    @ObservedObject var viewModel: FeedViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var selectedImageDataList: [Data] = []
    @State private var isLoading = false

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                TextEditor(text: $viewModel.newPostContent)
                    .font(.body)
                    .padding(8)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                    .frame(minHeight: 150)

                // 已选图片预览
                if !selectedImageDataList.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Array(selectedImageDataList.enumerated()), id: \.offset) { index, data in
                                if let uiImage = UIImage(data: data) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 80, height: 80)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                        .overlay(
                                            Button(action: {
                                                selectedImageDataList.remove(at: index)
                                                if index < selectedItems.count {
                                                    selectedItems.remove(at: index)
                                                }
                                            }) {
                                                Image(systemName: "xmark.circle.fill")
                                                    .foregroundColor(.white)
                                                    .background(Color.black.opacity(0.5))
                                                    .clipShape(Circle())
                                            }
                                            .offset(x: 4, y: -4),
                                            alignment: .topTrailing
                                        )
                                }
                            }
                        }
                        .padding(.horizontal, 4)
                    }
                    .frame(height: 90)
                }

                HStack {
                    PhotosPicker(selection: $selectedItems, matching: .images, photoLibrary: .shared()) {
                        Image(systemName: "photo")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }
                    .onChange(of: selectedItems) { newItems in
                        Task {
                            var newDataList: [Data] = []
                            for item in newItems {
                                if let data = try? await item.loadTransferable(type: Data.self) {
                                    newDataList.append(data)
                                }
                            }
                            await MainActor.run {
                                self.selectedImageDataList = newDataList
                            }
                        }
                    }

                    Button(action: {}) {
                        Image(systemName: "at")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }

                    Button(action: {}) {
                        Image(systemName: "number")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }

                    Spacer()

                    Text("\(viewModel.newPostContent.count)/500")
                        .font(.caption)
                        .foregroundColor(viewModel.newPostContent.count > 500 ? .red : .secondary)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("发布动态")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("发布") {
                        Task {
                            await publishPost()
                        }
                    }
                    .disabled(viewModel.newPostContent.isEmpty || viewModel.newPostContent.count > 500 || isLoading)
                }
            }
        }
    }

    private func publishPost() async {
        isLoading = true
        do {
            var imageURLs: [String] = []
            for imageData in selectedImageDataList {
                let url = try await uploadImage(imageData: imageData)
                imageURLs.append(url)
            }
            await viewModel.createPost(images: imageURLs)
            await MainActor.run {
                self.selectedItems = []
                self.selectedImageDataList = []
                self.isLoading = false
                dismiss()
            }
        } catch {
            print("Publish post error: \(error)")
            await MainActor.run {
                self.isLoading = false
            }
        }
    }

    private func uploadImage(imageData: Data) async throws -> String {
        let uploadInfo = try await CloudSelfAPI.shared.getImageUploadURL(
            bucket: "posts",
            fileName: "image.jpg",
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
