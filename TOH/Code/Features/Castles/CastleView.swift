//
//  CastleView.swift
//  TOH
//
//  Created by Alia on 2025/2/6.
//

import SwiftUI
import FirebaseAnalytics
#if DEBUG
import FirebaseFirestore
#endif

enum CastleListFilter: String, CaseIterable, Identifiable {
    case all = "全部"
    case hundred = "百名城"
    case continued = "續百名城"

    var id: Self { self }
}

struct CastleView: View {
    
    @StateObject private var viewModel = CastleViewModel()
    @EnvironmentObject var userSession: UserSession
    @State private var showSignIn = false
    @State private var selectedFilter: CastleListFilter = .all
    @ObservedObject private var premiumAccess = CastlePremiumAccess.shared
    @State private var showPremium = false

    init(initialFilter: CastleListFilter = .all) {
        _selectedFilter = State(initialValue: initialFilter)
    }

    private var displayedCastles: [Castle] {
        switch selectedFilter {
        case .all:
            viewModel.castles.filter { $0.effectiveSeries == .hundred || premiumAccess.isPremium }
        case .hundred:
            viewModel.castles.filter { $0.effectiveSeries == .hundred }
        case .continued:
            premiumAccess.isPremium ? viewModel.castles.filter { $0.effectiveSeries == .continued } : []
        }
    }
    
    var body: some View {
        List {
            #if DEBUG
            if (try? AuthenticationManager.shared.getAuthenticatedUser().uid) == "AX6fTlZT1OayI72HzkGfmcpeCR53" {
                NavigationLink("續百名城測試預覽") {
                    ContinuedCastleTestView()
                }
            }
            #endif
            Section {
                Picker("城堡類型", selection: Binding(
                    get: { selectedFilter },
                    set: { filter in
                        if filter == .continued && !premiumAccess.isPremium {
                            showPremium = true
                        } else {
                            selectedFilter = filter
                        }
                    }
                )) {
                    ForEach(CastleListFilter.allCases) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityLabel("城堡類型")
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 4, trailing: 16))

            GroupingCastle(area:"北海道・東北", filteredCastles: displayedCastles, showSignIn: $showSignIn)
            
            GroupingCastle(area:"関東・甲信越", filteredCastles: displayedCastles, showSignIn: $showSignIn)
            
            GroupingCastle(area:"北陸・東海", filteredCastles: displayedCastles, showSignIn: $showSignIn)

            GroupingCastle(area:"近畿", filteredCastles: displayedCastles, showSignIn: $showSignIn)
            
            GroupingCastle(area:"中国・四国", filteredCastles: displayedCastles, showSignIn: $showSignIn)
            
            GroupingCastle(area:"九州・沖縄", filteredCastles: displayedCastles, showSignIn: $showSignIn)
        }
        .navigationTitle("日本名城")
        .onAppear {
            // 追蹤畫面瀏覽
            Analytics.logEvent(AnalyticsEventScreenView, parameters: [
                    AnalyticsParameterScreenName: "CastleView",
                    AnalyticsParameterScreenClass: "CastleView"
                  ])
        }
        .task{
            await premiumAccess.refresh()
            if selectedFilter == .continued && !premiumAccess.isPremium {
                selectedFilter = .all
                showPremium = true
            }
            try? await viewModel.getAllCastles()
        }
        .onChange(of: premiumAccess.isPremium) { _, isPremium in
            if !isPremium && selectedFilter == .continued { selectedFilter = .all }
            Task { try? await viewModel.getAllCastles() }
        }
        .fullScreenCover(isPresented: $showPremium) {
            ContinuedCastlePremiumView()
        }
        .fullScreenCover(isPresented: $showSignIn) {
            NavigationStack {
                AuthenticationView(allowGuest: false)
                    .environmentObject(userSession)
            }
        }
    }
}

#if DEBUG
private struct ContinuedCastleTestView: View {
    @State private var castles: [Castle] = []
    @State private var loading = true
    @State private var errorMessage: String?

    var body: some View {
        List {
            Section {
                Text("測試收藏與攻城紀錄僅保存在此裝置，不會同步到正式資料或排行榜。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if loading {
                ProgressView("讀取測試資料中")
            } else if let errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            } else if castles.isEmpty {
                Text("測試集合目前沒有資料")
            } else {
                ForEach(castles) { castle in
                    NavigationLink {
                        CastleInfoView(castle: castle, isTestPreview: true)
                    } label: {
                        VStack(alignment: .leading) {
                            Text("\(castle.id). \(castle.name)")
                            Text(castle.city).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("續百名城測試")
        .task {
            do {
                castles = try await Firestore.firestore().collection("castles_test_continued")
                    .getDocuments(as: Castle.self).sorted { $0.id < $1.id }
            } catch {
                errorMessage = "讀取失敗：\(error.localizedDescription)"
            }
            loading = false
        }
    }
}
#endif

struct GroupingCastle: View {
    @StateObject private var viewModel = CastleViewModel()
    
    @State private var showingDetail = false  //new
    
    @EnvironmentObject var userSession: UserSession
    
    var area: String
    
    var filteredCastles: [Castle]
    
    @Binding var showSignIn: Bool
    
    var body: some View {
        let castlesInArea = filteredCastles.filter { $0.area == area }
        if !castlesInArea.isEmpty {
            Section(header: Text(area)){
                ForEach(castlesInArea) { c in
                NavigationLink{
                    CastleInfoView(castle: c)
                        
                    
                } label: {
                    HStack {
                        AsyncImage(url: URL(string: c.imageURL[0])) { image in
                            image
                                .resizable()
                                .cornerRadius(10)
                        } placeholder: {
                            Color.black
                        }
                        .frame(width: 50, height: 50)
                        .shadow(color:Color.black.opacity(0.4), radius: 4)
                        
                        VStack(alignment: .leading){
                            Text(c.name)
                                .foregroundStyle(.primary)
                            
                            Text(c.city)
                                .foregroundStyle(.secondary)
                        }
                        //Spacer()
                        
                        /*
                        if c.isFavorite {
                            Image(systemName: "heart.fill")
                                .foregroundStyle(.red)
                        }
                         */
                    }
                }
                .contextMenu {
                    Button("Add to Favorites") {
                        if userSession.isSignedIn {
                            viewModel.addUserFavoriteCastle(castleId: c.id)
                        } else {
                            showSignIn = true  // ✅ 觸發登入頁
                        }
                    }
                }
                }
            }
        }
    }
}


#Preview {
    NavigationStack{
        CastleView()
    }
}

