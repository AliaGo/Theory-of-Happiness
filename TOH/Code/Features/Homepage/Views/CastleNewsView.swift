import FirebaseFirestore
import SwiftUI

private let newsInk = Color(red: 0.13, green: 0.24, blue: 0.20)
private let newsPaper = Color(red: 0.97, green: 0.95, blue: 0.89)
private let newsRed = Color(red: 0.62, green: 0.24, blue: 0.18)

struct CastleNewsHomeEntry: View {
    var body: some View {
        NavigationLink {
            CastleNewsView()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "newspaper")
                    .font(.title2)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("百名城雙週報")
                        .font(.headline)
                    Text("百名城與續百名城的巡禮情報")
                        .font(.subheadline)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(newsInk)
            .padding(16)
            .background(newsPaper, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

private enum NewsEdition: String, Codable, CaseIterable, Identifiable {
    case main, sequel

    var id: Self { self }
    var title: String { self == .main ? "百名城" : "續百名城" }
}

private struct NewsArticle: Decodable, Identifiable {
    struct Source: Decodable {
        let label: String
        let url: String
    }

    let id: String
    let edition: NewsEdition
    let castleNumber: Int
    let castleName: String
    let category: String
    let title: String
    let paragraphs: [String]
    let sourcePublishedOn: String?
    let eventStartOn: String?
    let eventEndOn: String?
    let visitTip: String?
    let sources: [Source]

    var eventDates: String? {
        switch (eventStartOn, eventEndOn) {
        case let (start?, end?) where start == end: return start
        case let (start?, end?): return "\(start) 至 \(end)"
        case let (start?, nil): return "\(start) 起"
        case let (nil, end?): return "至 \(end)"
        case (nil, nil): return nil
        }
    }
}

private struct NewsIssue: Decodable, Identifiable {
    @DocumentID var id: String?
    let schemaVersion: Int
    let publishedAt: Date
    let title: String
    let intro: String
    let coverageStart: String
    let coverageEnd: String
    let featuredArticleId: String?
    let articles: [NewsArticle]
}

private struct CastleNewsView: View {
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var premiumAccess = CastlePremiumAccess.shared
    @State private var issues: [NewsIssue] = []
    @State private var selectedIssue: String?
    @State private var edition: NewsEdition = .main
    @State private var category: String?
    @State private var search = ""
    @State private var cursor: QueryDocumentSnapshot?
    @State private var hasMore = false
    @State private var loadingMore = false
    @State private var pageFailed = false
    @State private var access: Access = .loading
    @State private var generation = UUID()
    @State private var showPremium = false

    private enum Access: Equatable {
        case loading, locked, available, failed
    }

    private let pageSize = 6

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                switch access {
                case .loading:
                    ProgressView("載入百名城雙週報…")
                        .frame(maxWidth: .infinity, minHeight: 180)
                case .locked:
                    VStack(spacing: 12) {
                        ContentUnavailableView(
                            "Premium 會員專屬",
                            systemImage: "lock.fill",
                            description: Text("解鎖後即可閱讀百名城與續百名城的雙週報。")
                        )
                        Button("了解 Premium") { showPremium = true }
                            .buttonStyle(.borderedProminent)
                    }
                case .failed:
                    VStack(spacing: 12) {
                        Text("暫時無法載入雙週報")
                        Button("重試") { Task { await reload() } }
                    }
                    .frame(maxWidth: .infinity, minHeight: 180)
                case .available:
                    if let issue = issues.first(where: { $0.id == selectedIssue }) ?? issues.first {
                        issueContent(issue)
                    } else {
                        ContentUnavailableView("尚無已發佈的雙週報", systemImage: "newspaper")
                    }
                    if hasMore {
                        Button(pageFailed ? "重試載入更早期別" : "載入更早期別") {
                            Task { await loadOlder() }
                        }
                        .disabled(loadingMore)
                        if loadingMore { ProgressView() }
                    }
                }
            }
            .frame(maxWidth: 720)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .background(newsPaper.ignoresSafeArea())
        .fullScreenCover(isPresented: $showPremium) { ContinuedCastlePremiumView() }
        .foregroundStyle(newsInk)
        .tint(newsRed)
        .navigationTitle("百名城雙週報")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: scenePhase) {
            if scenePhase == .active {
                await premiumAccess.refresh()
                await reload()
            }
        }
        .refreshable { await reload() }
        .onChange(of: premiumAccess.isPremium) { _, _ in
            Task { await reload() }
        }
        .onChange(of: selectedIssue) { _, _ in category = nil }
        .onChange(of: edition) { _, _ in category = nil }
    }

    private func issueContent(_ issue: NewsIssue) -> some View {
        let editionArticles = issue.articles.filter { $0.edition == edition }
        let categories = Set(editionArticles.map(\.category)).sorted()
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let visible = editionArticles.filter { article in
            let searchable = [article.title, article.castleName, article.category]
                + article.paragraphs + [article.visitTip ?? ""]
            return (category == nil || article.category == category)
                && (term.isEmpty || searchable.contains { $0.localizedStandardContains(term) })
        }

        return VStack(alignment: .leading, spacing: 18) {
            LabeledContent("期別") {
                Picker("期別", selection: $selectedIssue) {
                    ForEach(issues) { pastIssue in
                        Text(pastIssue.id ?? "").tag(pastIssue.id)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(issue.title).font(.system(.largeTitle, design: .serif).bold())
                    .accessibilityAddTraits(.isHeader)
                Text(issue.publishedAt, format: .dateTime.year().month().day())
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(newsRed)
                    .environment(\.timeZone, TimeZone(identifier: "Asia/Taipei") ?? .current)
                Text("蒐集期間 \(issue.coverageStart) 至 \(issue.coverageEnd)")
                    .font(.caption)
                Text(issue.intro).font(.body)
            }

            Picker("城堡系列", selection: $edition) {
                ForEach(NewsEdition.allCases) { item in Text(item.title).tag(item) }
            }
            .pickerStyle(.segmented)

            if !editionArticles.isEmpty {
                TextField("搜尋本期城名或關鍵字", text: $search)
                    .textFieldStyle(.roundedBorder)
                LabeledContent("文章分類") {
                    Picker("文章分類", selection: $category) {
                        Text("全部").tag(nil as String?)
                        ForEach(categories, id: \.self) { Text($0).tag(Optional($0)) }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }
            }

            if visible.isEmpty {
                Text(editionArticles.isEmpty ? "這一期沒有此系列的消息。" : "找不到符合條件的文章。")
                    .foregroundStyle(.secondary)
            }
            if let featured = visible.first(where: { $0.id == issue.featuredArticleId }) {
                articleCard(featured, featured: true)
            }
            ForEach(visible.filter { $0.id != issue.featuredArticleId }) { article in
                articleCard(article, featured: false)
            }

        }
    }

    private func articleCard(_ article: NewsArticle, featured: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(featured ? "焦點文章・\(article.category)" : article.category)
                .font(.caption.weight(.semibold))
                .foregroundStyle(newsRed)
            Text(article.title)
                .font(.system(.title2, design: .serif).bold())
                .accessibilityAddTraits(.isHeader)
            Text("No. \(article.castleNumber)・\(article.castleName)")
                .font(.subheadline.weight(.semibold))
            if let published = article.sourcePublishedOn {
                Text("原文公告日 \(published)").font(.caption)
            }
            if let dates = article.eventDates {
                Text("影響期間（日本時間） \(dates)").font(.caption)
            }
            ForEach(Array(article.paragraphs.enumerated()), id: \.offset) { item in
                Text(item.element).lineSpacing(4)
            }
            if let tip = article.visitTip {
                VStack(alignment: .leading, spacing: 5) {
                    Label("攻城提醒", systemImage: "flag")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(newsRed)
                    Text(tip)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(newsPaper, in: RoundedRectangle(cornerRadius: 8))
            }
            ForEach(Array(article.sources.enumerated()), id: \.offset) { item in
                if let url = URL(string: item.element.url), url.scheme == "https" || url.scheme == "http" {
                    Link(destination: url) {
                        Label(item.element.label, systemImage: "arrow.up.right")
                            .font(.subheadline)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 14))
    }

    private var publishedIssues: Query {
        Firestore.firestore().collection("castle_news_issues")
            .whereField("status", isEqualTo: "published")
            .order(by: FieldPath.documentID(), descending: true)
            .limit(to: pageSize)
    }

    @MainActor
    private func reload() async {
        let request = UUID()
        generation = request
        access = .loading
        issues = []
        cursor = nil
        hasMore = false
        loadingMore = false
        pageFailed = false
        guard premiumAccess.isPremium else {
            access = .locked
            return
        }
        do {
            let firstPage = try await publishedIssues.getDocuments(source: .server)
            guard generation == request, !Task.isCancelled else { return }
            guard premiumAccess.isPremium else {
                access = .locked
                return
            }
            try append(firstPage)
            if !issues.contains(where: { $0.id == selectedIssue }) {
                selectedIssue = issues.first?.id
            }
            access = .available
        } catch {
            guard generation == request, !Task.isCancelled else { return }
            access = .failed
        }
    }

    @MainActor
    private func loadOlder() async {
        guard let cursor, !loadingMore, premiumAccess.isPremium else { return }
        let request = generation
        loadingMore = true
        pageFailed = false
        defer { if generation == request { loadingMore = false } }
        do {
            let page = try await publishedIssues.start(afterDocument: cursor).getDocuments(source: .server)
            guard generation == request, !Task.isCancelled else { return }
            guard premiumAccess.isPremium else {
                issues = []
                access = .locked
                return
            }
            try append(page)
        } catch {
            guard generation == request, !Task.isCancelled else { return }
            pageFailed = true
        }
    }

    private func append(_ page: QuerySnapshot) throws {
        let supported = try page.documents.compactMap { document -> NewsIssue? in
            // Future schema versions are omitted by older versions of the app.
            guard document.data()["schemaVersion"] as? Int == 1 else { return nil }
            return try document.data(as: NewsIssue.self)
        }
        issues.append(contentsOf: supported)
        cursor = page.documents.last
        hasMore = page.documents.count == pageSize
    }

}
