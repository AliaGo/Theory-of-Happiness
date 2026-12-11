//
//  TagView.swift
//  TOH
//

import SwiftUI

struct TagView: View {
    @ObservedObject var tagVM: TagViewModel
    @Binding var selectedTags: [String]
    @FocusState private var isTagFieldFocused: Bool

    private let tagColumns = [GridItem(.adaptive(minimum: 82), spacing: 8, alignment: .leading)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "number")
                    .foregroundStyle(.secondary)
                    .frame(width: 16)

                TextField("最多加入 3 個標籤", text: $tagVM.tagInput)
                    .focused($isTagFieldFocused)
                    .submitLabel(.done)
                    .onSubmit(addCurrentTag)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            if isTagFieldFocused && !tagVM.tagInput.isEmpty {
                tagSuggestions
            }

            if !selectedTags.isEmpty {
                LazyVGrid(columns: tagColumns, alignment: .leading, spacing: 8) {
                    ForEach(selectedTags, id: \.self) { tag in
                        Button {
                            tagVM.removeTag(tag)
                        } label: {
                            HStack(spacing: 5) {
                                Text("#\(tag)")
                                    .lineLimit(1)
                                Image(systemName: "xmark")
                                    .font(.caption2.weight(.bold))
                            }
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Color.primary.opacity(0.08))
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .onChange(of: tagVM.selectedTags) { newValue in
            selectedTags = newValue
        }
        .onChange(of: selectedTags) { newValue in
            tagVM.selectedTags = newValue
        }
    }

    private var tagSuggestions: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(tagVM.filteredTags, id: \.id) { tag in
                suggestionButton(title: "#\(tag.name)") {
                    tagVM.addTag(tag.name)
                    isTagFieldFocused = false
                }
            }

            if !tagVM.allTags.contains(where: { $0.name == tagVM.tagInput }) {
                suggestionButton(title: "新增「#\(tagVM.tagInput)」") {
                    addCurrentTag()
                }
            }
        }
        .padding(6)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func suggestionButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }

    private func addCurrentTag() {
        let tag = tagVM.tagInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !tag.isEmpty else { return }
        tagVM.addTag(tag)
        isTagFieldFocused = false
    }
}
