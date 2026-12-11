//
//  ImagePickerView.swift
//  TOH
//

import SwiftUI
import PhotosUI

struct ImagePickerView: View {
    @ObservedObject var viewModel: StoryViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ComposerSectionTitle(icon: "photo", title: "旅途照片")
                Spacer()
                if viewModel.selectedImage != nil {
                    photoPickerLabel(title: "更換")
                }
            }

            if viewModel.isImageLoading {
                loadingView
            } else if let image = viewModel.selectedImage {
                selectedPhoto(image)
            } else {
                emptyPhotoPicker
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.045), radius: 12, y: 4)
        .animation(.easeInOut(duration: 0.2), value: viewModel.isImageLoading)
        .animation(.easeInOut(duration: 0.2), value: viewModel.selectedImage != nil)
    }

    private var emptyPhotoPicker: some View {
        PhotosPicker(
            selection: $viewModel.selectedImagePickerItem,
            matching: .images,
            photoLibrary: .shared()
        ) {
            VStack(spacing: 10) {
                Image(systemName: "photo.badge.plus")
                    .font(.system(size: 30, weight: .medium))
                Text("選擇一張旅途照片")
                    .font(.subheadline.weight(.semibold))
                Text("城堡貼文請保留原始照片的定位資訊，以驗證印章。")
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 170)
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [6]))
                    .foregroundStyle(Color.secondary.opacity(0.35))
            }
        }
        .buttonStyle(.plain)
    }

    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView(value: viewModel.downloadProgress)
                .tint(.black)
            Text("正在準備照片 \(Int(viewModel.downloadProgress * 100))%")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 170)
        .padding(.horizontal, 20)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func selectedPhoto(_ image: UIImage) -> some View {
        ZStack(alignment: .bottomLeading) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity)
                .frame(height: 220)
                .clipped()

            LinearGradient(
                colors: [.clear, .black.opacity(0.58)],
                startPoint: .center,
                endPoint: .bottom
            )

            HStack(spacing: 7) {
                Image(systemName: "checkmark.circle.fill")
                Text("照片已選擇")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(.white)
            .padding(12)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func photoPickerLabel(title: String) -> some View {
        PhotosPicker(
            selection: $viewModel.selectedImagePickerItem,
            matching: .images,
            photoLibrary: .shared()
        ) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color(uiColor: .secondarySystemGroupedBackground))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
