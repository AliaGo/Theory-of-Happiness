//
//  PhotoWallCell.swift
//  TOH
//
//  Created by Alia on 2025/10/15.
//
// 日記式跟九宮格式
import SwiftUI
import SDWebImageSwiftUI

struct PhotoDiaryCell: View {
    let photo: Photo
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            WebImage(
                url: URL(string: photo.imagePath),
                options: [.retryFailed, .scaleDownLargeImages]
            ) { image in
                image
                    .resizable()
                    .scaledToFill()
                    .frame(width: UIScreen.main.bounds.width - 40, height: 300)
                    .clipped()
                    .cornerRadius(16)
            } placeholder: {
                Rectangle()
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: UIScreen.main.bounds.width - 40, height: 300)
                    .cornerRadius(16)
                    .overlay { ProgressView() }
            }
            .transition(.fade)
            .onTapGesture(perform: onTap)

            if let title = photo.title?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty {
                Text(title).font(.headline)
            }
            if let location = photo.location?.trimmingCharacters(in: .whitespacesAndNewlines), !location.isEmpty {
                Label(location, systemImage: "mappin.and.ellipse")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text(photo.formattedDate).font(.caption).foregroundColor(.gray)
            if let desc = photo.description, !desc.isEmpty {
                Text(desc).font(.body)
            }
        }
        .padding(.horizontal, 20)
    }
}


import SwiftUI

struct PhotoGridCell: View {
    let photo: Photo
    let onTap: () -> Void

    var body: some View {
        WebImage(
            url: URL(string: photo.imagePath),
            options: [.retryFailed, .scaleDownLargeImages]
        ) { image in
            image
                .resizable()
                .scaledToFill()
                .frame(width: (UIScreen.main.bounds.width - 40) / 3, height: (UIScreen.main.bounds.width - 40) / 3)
                .clipped()
                .cornerRadius(8)
        } placeholder: {
            Rectangle()
                .fill(Color.gray.opacity(0.2))
                .frame(width: (UIScreen.main.bounds.width - 40) / 3, height: (UIScreen.main.bounds.width - 40) / 3)
                .cornerRadius(8)
                .overlay { ProgressView() }
        }
        .transition(.fade)
        .onTapGesture(perform: onTap)
    }
}
