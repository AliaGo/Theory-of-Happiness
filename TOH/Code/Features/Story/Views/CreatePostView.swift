//
//  CreatePostView.swift
//  TOH
//

import SwiftUI
import PhotosUI
import UIKit

enum PostCategory: String, Codable {
    case castle = "castle"
    case ramen = "ramen"
}

struct CreatePostView: View {
    @EnvironmentObject var viewModel: StoryViewModel
    @StateObject private var tagVM = TagViewModel()

    @State private var postTitle = ""
    @State private var location = ""
    @State private var author = ""
    @State private var comment = ""
    @State private var selectedTags: [String] = []
    @State private var selectedCategory: PostCategory?

    private var canPublish: Bool {
        !postTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && selectedCategory != nil
            && viewModel.selectedImage != nil
            && !viewModel.isImageLoading
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        composerHeader
                        ImagePickerView(viewModel: viewModel)
                        basicInformationCard
                        categoryCard
                        storyCard
                        tagCard
                        publishHint
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 18)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .task {
                try? await viewModel.loadCurrentUser()
            }
            .onChange(of: viewModel.selectedImagePickerItem) { newValue in
                if let newValue {
                    viewModel.selectImage(item: newValue)
                }
            }
            .navigationTitle("發表貼文")
            .navigationBarTitleDisplayMode(.inline)
            .alert(viewModel.alertMsg, isPresented: $viewModel.showAlert) {}
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        viewModel.createPost = false
                        viewModel.selectedImage = nil
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: handleCreatePost) {
                        Text("發表")
                            .fontWeight(.semibold)
                    }
                    .disabled(!canPublish)
                }

                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完成") {
                        dismissKeyboard()
                    }
                }
            }
        }
    }

    private var composerHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("留下這趟旅程的足跡")
                .font(.title2.weight(.bold))

            Text("分享你發現的城堡、拉麵與旅途故事。附有定位資訊的城堡照片，才會進行印章驗證。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 2)
    }

    private var basicInformationCard: some View {
        ComposerCard {
            ComposerSectionTitle(icon: "square.and.pencil", title: "基本資訊")

            VStack(spacing: 14) {
                ComposerTextField(
                    icon: "text.cursor",
                    placeholder: "請填寫城名或拉麵店名",
                    text: $postTitle
                )

                Divider()

                ComposerTextField(
                    icon: "mappin.and.ellipse",
                    placeholder: "請填寫縣市，例如：兵庫縣",
                    text: $location
                )
            }
        }
    }

    private var categoryCard: some View {
        ComposerCard {
            ComposerSectionTitle(icon: "square.grid.2x2", title: "探索分類")
            Text("選擇這次分享的主題")
                .font(.footnote)
                .foregroundStyle(.secondary)

            TypeSelectionView(selectedCategory: $selectedCategory)
                .padding(.top, 4)
        }
    }

    private var storyCard: some View {
        ComposerCard {
            ComposerSectionTitle(icon: "quote.bubble", title: "旅途筆記")

            if let photoDate = viewModel.photoDate {
                Label("拍攝於 \(viewModel.formatDate(photoDate))", systemImage: "calendar")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            ZStack(alignment: .topLeading) {
                if comment.isEmpty {
                    Text("寫下心得、攻略或想分享的小故事…")
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 9)
                        .allowsHitTesting(false)
                }

                TextEditor(text: $comment)
                    .frame(minHeight: 112)
                    .scrollContentBackground(.hidden)
                    .padding(4)
            }
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private var tagCard: some View {
        ComposerCard {
            ComposerSectionTitle(icon: "number", title: "標籤")
            TagView(tagVM: tagVM, selectedTags: $selectedTags)
        }
    }

    private var publishHint: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "info.circle")
                .foregroundStyle(.secondary)
            Text("完成標題、地點、分類與照片後，即可發表。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 10)
    }

    private func handleCreatePost() {
        guard canPublish else { return }

        Task {
            let result = await viewModel.writePost(
                postTitle: postTitle.trimmingCharacters(in: .whitespacesAndNewlines),
                location: location.trimmingCharacters(in: .whitespacesAndNewlines),
                author: author,
                type: selectedCategory?.rawValue ?? "",
                comment: comment.trimmingCharacters(in: .whitespacesAndNewlines),
                tags: selectedTags
            )

            if result == 1 {
                viewModel.updateStamps(stamps: 1, castleName: viewModel.earnedStamp ?? "")
            } else if result == 2 {
                viewModel.updatePoints(points: 1)
            }

            tagVM.updateTagCountsInFirestore()
            selectedTags = []
            tagVM.selectedTags = []
        }

        viewModel.createPost = false
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

private struct ComposerCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.045), radius: 12, y: 4)
    }
}

struct ComposerSectionTitle: View {
    let icon: String
    let title: String

    var body: some View {
        Label(title, systemImage: icon)
            .font(.headline)
            .foregroundStyle(.primary)
    }
}

private struct ComposerTextField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 18)

            TextField(placeholder, text: $text)
                .textInputAutocapitalization(.sentences)
        }
        .font(.body)
    }
}

#Preview {
    CreatePostView()
        .environmentObject(StoryViewModel())
}
