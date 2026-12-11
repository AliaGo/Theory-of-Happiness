//
//  TypeSelectionView.swift
//  TOH
//

import SwiftUI

struct TypeSelectionView: View {
    @Binding var selectedCategory: PostCategory?

    var body: some View {
        HStack(spacing: 12) {
            categoryButton(for: .castle, title: "城堡", subtitle: "攻城與風景", icon: "building.2")
            categoryButton(for: .ramen, title: "拉麵", subtitle: "一碗的記憶", icon: "fork.knife")
        }
    }

    private func categoryButton(
        for category: PostCategory,
        title: String,
        subtitle: String,
        icon: String
    ) -> some View {
        let isSelected = selectedCategory == category

        return Button {
            selectedCategory = category
        } label: {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                    .frame(width: 28, height: 28)
                    .foregroundStyle(isSelected ? Color.white : Color.primary)
                    .background {
                        Circle()
                            .fill(isSelected ? Color.white.opacity(0.18) : Color.primary.opacity(0.07))
                            .padding(-6)
                    }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    Text(subtitle)
                        .font(.caption2)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.subheadline)
                }
            }
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isSelected ? Color.black : Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .stroke(isSelected ? Color.black : Color.primary.opacity(0.08), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title)分類")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
