//
//  CardView.swift
//  TOH
//

import SwiftUI
import FirebaseAnalytics

struct CardView: View {
    @StateObject private var viewModel = CardViewModel()
    @State private var selectedCard: Card?

    let type: String

    private var isGlossary: Bool { type == CardType.castleQA.rawValue }
    private var title: String { isGlossary ? "日本城用語辭典" : "日本城相關知識" }
    private var subtitle: String {
        isGlossary ? "從天守、石垣到曲輪，快速認識築城文化。" : "從歷史、結構到文化脈絡，循序讀懂日本城。"
    }

    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    libraryHeader

                    if viewModel.isLoading {
                        ProgressView("正在整理城郭資料…")
                            .frame(maxWidth: .infinity, minHeight: 220)
                    } else if let errorMessage = viewModel.errorMessage {
                        ContentUnavailableView("暫時無法載入", systemImage: "exclamationmark.triangle", description: Text(errorMessage))
                            .frame(maxWidth: .infinity, minHeight: 280)
                    } else if viewModel.cards.isEmpty {
                        ContentUnavailableView("尚無資料", systemImage: "books.vertical", description: Text("這個單元的內容正在整理中。"))
                            .frame(maxWidth: .infinity, minHeight: 280)
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(viewModel.cards.sorted(by: { $0.id < $1.id })) { card in
                                KnowledgeRow(card: card, showsTopic: !isGlossary) {
                                    selectedCard = card
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedCard) { card in
            KnowledgeDetailView(card: card, isGlossary: isGlossary)
        }
        .onAppear {
            Analytics.logEvent(AnalyticsEventScreenView, parameters: [
                AnalyticsParameterScreenName: "CardView",
                AnalyticsParameterScreenClass: "CardView"
            ])
        }
        .task(id: type) {
            await viewModel.loadCards(for: type)
        }
    }

    private var libraryHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: isGlossary ? "character.book.closed.fill" : "building.columns.fill")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Color("MyGreen1"))
                    .frame(width: 44, height: 44)
                    .background(Color("MyGreen1").opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(isGlossary ? "CASTLE GLOSSARY" : "CASTLE LIBRARY")
                        .font(.caption.weight(.bold))
                        .tracking(1.1)
                        .foregroundStyle(Color("MyGreen1"))
                    Text(title).font(.title2.weight(.bold))
                }
            }

            Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            Label("共 \(viewModel.cards.count) 則內容，點選卡片閱讀完整說明", systemImage: "hand.tap")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct KnowledgeRow: View {
    let card: Card
    let showsTopic: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 14) {
                Text(String(card.id))
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(Color("MyGreen1"))
                    .frame(width: 38, height: 38)
                    .background(Color("MyGreen1").opacity(0.12), in: Circle())

                VStack(alignment: .leading, spacing: 7) {
                    if showsTopic, let topic = card.topic, !topic.isEmpty {
                        Text(topic).font(.caption.weight(.semibold)).foregroundStyle(Color("MyGreen1"))
                    }

                    Text(card.question)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)

                    Text(card.answer)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
                    .padding(.top, 5)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct KnowledgeDetailView: View {
    @Environment(\.dismiss) private var dismiss

    let card: Card
    let isGlossary: Bool

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    if let topic = card.topic, !topic.isEmpty {
                        Text(topic)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color("MyGreen1"))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color("MyGreen1").opacity(0.12), in: Capsule())
                    }

                    Text(card.question).font(.title2.weight(.bold)).fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: 8) {
                        Label(isGlossary ? "快速解答" : "內容摘要", systemImage: "sparkles")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Color("MyGreen1"))
                        Text(card.answer).font(.body).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color("MyGreen1").opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    if let description = card.description, !description.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("延伸說明", systemImage: "text.alignleft").font(.headline)
                            Text(description).font(.body).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    if let urlString = card.url, let url = URL(string: urlString) {
                        Link(destination: url) {
                            Label("閱讀原始資料", systemImage: "safari")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(Color("MyGreen1"), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                        }
                    }
                }
                .padding(22)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(isGlossary ? "用語解說" : "城郭知識")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}

#Preview("日本城相關知識") {
    NavigationStack {
        CardView(type: CardType.castleKnowledge.rawValue)
    }
}
