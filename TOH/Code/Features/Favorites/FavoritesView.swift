//
//  FavoritesView.swift
//  TOH
//
//  Created by Alia on 2025/2/20.
//

import SwiftUI
import FirebaseAnalytics
import CoreLocation

@MainActor
final class FavoritesViewModel: ObservableObject {
    
    @Published private(set) var userFavoriteCastles: [UserFavoriteCastle] = []
    @Published private(set) var userFavoriteRamens: [UserFavoriteRamen] = []
    @Published private(set) var userFavoriteTWRamens: [UserFavoriteTWRamen] = []
    
    
    //同時獲取 fav castle 跟 fav ramen 跟 fav TWRamen 資料
    func getFavorites() {
        Task {
            let authDataResult = try AuthenticationManager.shared.getAuthenticatedUser()
            self.userFavoriteCastles = try await UserManager.shared.getAllUserFavoriteCastles(userId: authDataResult.uid)
            self.userFavoriteRamens = try await UserManager.shared.getAllUserFavoriteRamens(userId: authDataResult.uid)
            self.userFavoriteTWRamens = try await UserManager.shared.getAllUserFavoriteTWRamens(userId: authDataResult.uid)
        }
    }
    
    func removeCastleFromFavorites(favoriteCastleId: String) {
        Task {
            let authDataResult = try AuthenticationManager.shared.getAuthenticatedUser()
            try? await UserManager.shared.removeFavoriteCastle(userId: authDataResult.uid,favoriteCastleId: favoriteCastleId)
            getFavorites()
        }
        
    }
    
    func removeRamenFromFavorites(favoriteRamenId: String) {
        Task {
            let authDataResult = try AuthenticationManager.shared.getAuthenticatedUser()
            try? await UserManager.shared.removeFavoriteRamen(userId: authDataResult.uid,favoriteRamenId: favoriteRamenId)
            
            getFavorites()
        }
        
    }
    
    func removeTWRamenFromFavorites(favoriteTWRamenId: String) {
        Task {
            let authDataResult = try AuthenticationManager.shared.getAuthenticatedUser()
            try? await UserManager.shared.removeFavoriteTWRamen(userId: authDataResult.uid,favoriteTWRamenId: favoriteTWRamenId)
            
            getFavorites()
        }
        
    }
    
}

struct FavoritesView: View {
    
    @StateObject private var viewModel = FavoritesViewModel()
    @State private var selectedTab = 0
    
    
    var body: some View {
        NavigationStack {
            CustomSegmentedControl(selected: $selectedTab, options: [
                ("城堡", AnyView(castleFavorites)),
                ("拉麵", AnyView(ramenFavorites))
            ])
            .frame(maxWidth: .infinity)
            .navigationTitle("我的最愛")
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear{
            viewModel.getFavorites()
            // 追蹤畫面瀏覽
            Analytics.logEvent(AnalyticsEventScreenView, parameters: [
                    AnalyticsParameterScreenName: "FavoritesView",
                    AnalyticsParameterScreenClass: "FavoritesView"
                  ])
        }

    }

    private var castleFavorites: some View {
        List {
            Section {
                NavigationLink {
                    CastleItineraryPlannerView(favoriteCastleIDs: Set(viewModel.userFavoriteCastles.map(\.castleId)))
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "point.topleft.down.curvedto.point.bottomright.up")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 46, height: 46)
                            .background(.black, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                        VStack(alignment: .leading, spacing: 4) {
                            Text("規劃攻城路線")
                                .font(.headline)
                            Text(viewModel.userFavoriteCastles.isEmpty ? "從機場與天數，推薦你的第一條城郭之旅" : "將收藏城堡一鍵排成攻城順序")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            if viewModel.userFavoriteCastles.isEmpty {
                favoriteEmptyState("還沒有已收藏的城堡", symbol: "building.columns")
            } else {
                Section("已收藏的城堡") {
                    ForEach(viewModel.userFavoriteCastles, id: \.id) { item in
                        CastleCellViewBuilder(castleId: String(item.castleId))
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    viewModel.removeCastleFromFavorites(favoriteCastleId: item.id)
                                } label: {
                                    Label("取消收藏", systemImage: "heart.slash")
                                }
                            }
                    }
                }
            }
        }
    }

    private var ramenFavorites: some View {
        List {
            if viewModel.userFavoriteRamens.isEmpty && viewModel.userFavoriteTWRamens.isEmpty {
                favoriteEmptyState("還沒有收藏的拉麵", symbol: "fork.knife")
            } else {
                if !viewModel.userFavoriteRamens.isEmpty {
                    Section("日本拉麵") {
                        ForEach(viewModel.userFavoriteRamens, id: \.id) { item in
                            RamenCellViewBuilder(ramenId: String(item.ramenId))
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        viewModel.removeRamenFromFavorites(favoriteRamenId: item.id)
                                    } label: {
                                        Label("取消收藏", systemImage: "heart.slash")
                                    }
                                }
                        }
                    }
                }

                if !viewModel.userFavoriteTWRamens.isEmpty {
                    Section("台灣拉麵") {
                        ForEach(viewModel.userFavoriteTWRamens, id: \.id) { item in
                            TWRamenCellViewBuilder(ramenId: item.ramenId)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        viewModel.removeTWRamenFromFavorites(favoriteTWRamenId: item.id)
                                    } label: {
                                        Label("取消收藏", systemImage: "heart.slash")
                                    }
                                }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func favoriteEmptyState(_ title: String, symbol: String) -> some View {
        ContentUnavailableView(title, systemImage: symbol, description: Text("從探索頁開始收藏吧"))
            .listRowSeparator(.hidden)
    }
}

private enum ItinerarySource: String, CaseIterable, Identifiable {
    case recommendations = "機場推薦"
    case favorites = "我的收藏"
    case prefectures = "指定縣市"

    var id: Self { self }

    var description: String {
        switch self {
        case .recommendations: "依出入機場挑選適合攻略的百名城。"
        case .favorites: "只安排你收藏、下次想去的城堡。"
        case .prefectures: "複選這趟會去的縣市，挑出適合攻略的城。"
        }
    }
}

private enum JapanAirport: String, CaseIterable, Identifiable {
    case haneda = "東京・羽田 HND"
    case narita = "東京・成田 NRT"
    case kansai = "大阪・關西 KIX"
    case itami = "大阪・伊丹 ITM"
    case chubu = "名古屋・中部 NGO"
    case fukuoka = "福岡 FUK"
    case newChitose = "新千歲 CTS"
    case sendai = "仙台 SDJ"
    case hiroshima = "廣島 HIJ"
    case naha = "那霸 OKA"

    var id: Self { self }

    var coordinate: CLLocationCoordinate2D {
        switch self {
        case .haneda: .init(latitude: 35.5494, longitude: 139.7798)
        case .narita: .init(latitude: 35.7719, longitude: 140.3929)
        case .kansai: .init(latitude: 34.4347, longitude: 135.2440)
        case .itami: .init(latitude: 34.7855, longitude: 135.4382)
        case .chubu: .init(latitude: 34.8584, longitude: 136.8054)
        case .fukuoka: .init(latitude: 33.5859, longitude: 130.4510)
        case .newChitose: .init(latitude: 42.7752, longitude: 141.6923)
        case .sendai: .init(latitude: 38.1397, longitude: 140.9170)
        case .hiroshima: .init(latitude: 34.4361, longitude: 132.9190)
        case .naha: .init(latitude: 26.1958, longitude: 127.6459)
        }
    }
}

private struct CastleItineraryDay: Identifiable {
    let day: Int
    let castles: [Castle]
    let estimatedDistanceKm: Int

    var id: Int { day }
}

@MainActor
private final class CastleItineraryPlannerViewModel: ObservableObject {
    @Published private(set) var castles: [Castle] = []
    @Published private(set) var isLoading = true
    @Published private(set) var itinerary: [CastleItineraryDay] = []
    @Published private(set) var unscheduledCount = 0

    func load() async {
        defer { isLoading = false }
        castles = (try? await CastleManager.shared.getAllCastles()) ?? []
    }

    func plan(
        source: ItinerarySource,
        airport: JapanAirport,
        days: Int,
        favoriteCastleIDs: Set<Int>,
        selectedPrefectures: Set<String>
    ) {
        let preferred = candidates(
            source: source,
            airport: airport,
            days: days,
            favoriteCastleIDs: favoriteCastleIDs,
            selectedPrefectures: selectedPrefectures
        )
        let plan = makeItinerary(from: preferred, airport: airport, maximumDays: days)
        itinerary = plan.days
        unscheduledCount = plan.unscheduledCount
    }

    func suggestedDays(
        source: ItinerarySource,
        airport: JapanAirport,
        favoriteCastleIDs: Set<Int>,
        selectedPrefectures: Set<String>
    ) -> Int {
        let preferred = candidates(
            source: source,
            airport: airport,
            days: max(castles.count, 1),
            favoriteCastleIDs: favoriteCastleIDs,
            selectedPrefectures: selectedPrefectures
        )
        return makeItinerary(from: preferred, airport: airport, maximumDays: max(preferred.count, 1)).days.count
    }

    private func candidates(
        source: ItinerarySource,
        airport: JapanAirport,
        days: Int,
        favoriteCastleIDs: Set<Int>,
        selectedPrefectures: Set<String>
    ) -> [Castle] {
        let castlesWithCoordinates = castles.filter { $0.locationCoordinate != nil }
        switch source {
        case .recommendations:
            return castlesWithCoordinates
                .sorted { distance(from: airport.coordinate, to: $0.locationCoordinate!) < distance(from: airport.coordinate, to: $1.locationCoordinate!) }
                .prefix(days * 2)
                .map { $0 }
        case .favorites:
            return castlesWithCoordinates.filter { favoriteCastleIDs.contains($0.id) }
        case .prefectures:
            return castlesWithCoordinates.filter { selectedPrefectures.contains($0.city) }
        }
    }

    private func makeItinerary(
        from preferred: [Castle],
        airport: JapanAirport,
        maximumDays: Int
    ) -> (days: [CastleItineraryDay], unscheduledCount: Int) {
        var remaining = preferred
        var result: [CastleItineraryDay] = []
        for day in 1...maximumDays where !remaining.isEmpty {
            let firstIndex = nearestCastleIndex(in: remaining, from: airport.coordinate)
            let first = remaining.remove(at: firstIndex)
            var stops = [first]
            var totalDistance = distance(from: airport.coordinate, to: first.locationCoordinate!)

            // 一日一城為原則。只有同縣市且概略自駕車程不超過 3 小時才合併第二城。
            if let secondIndex = closestEligibleSecondCastleIndex(in: remaining, from: first) {
                let second = remaining.remove(at: secondIndex)
                stops.append(second)
                totalDistance += distance(from: first.locationCoordinate!, to: second.locationCoordinate!)
            }

            result.append(CastleItineraryDay(day: day, castles: stops, estimatedDistanceKm: Int(totalDistance.rounded())))
        }

        return (result, remaining.count)
    }

    private func nearestCastleIndex(in castles: [Castle], from coordinate: CLLocationCoordinate2D) -> Int {
        castles.indices.min { lhs, rhs in
            distance(from: coordinate, to: castles[lhs].locationCoordinate!) < distance(from: coordinate, to: castles[rhs].locationCoordinate!)
        } ?? 0
    }

    private func closestEligibleSecondCastleIndex(in castles: [Castle], from first: Castle) -> Int? {
        let candidates = castles.indices.filter { index in
            let candidate = castles[index]
            return candidate.city == first.city
                && estimatedDrivingHours(from: first.locationCoordinate!, to: candidate.locationCoordinate!) <= 3
        }
        return candidates.min { lhs, rhs in
            distance(from: first.locationCoordinate!, to: castles[lhs].locationCoordinate!) < distance(from: first.locationCoordinate!, to: castles[rhs].locationCoordinate!)
        }
    }

    /// 未串接即時導航時，將直線距離乘上道路繞行係數後，以 50 km/h 估算。
    private func estimatedDrivingHours(from origin: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) -> Double {
        distance(from: origin, to: destination) * 1.3 / 50
    }

    private func distance(from origin: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) -> CLLocationDistance {
        CLLocation(latitude: origin.latitude, longitude: origin.longitude)
            .distance(from: CLLocation(latitude: destination.latitude, longitude: destination.longitude)) / 1_000
    }
}

private struct CastleItineraryPlannerView: View {
    let favoriteCastleIDs: Set<Int>
    @StateObject private var viewModel = CastleItineraryPlannerViewModel()
    @State private var source: ItinerarySource = .recommendations
    @State private var airport: JapanAirport = .haneda
    @State private var days = 2
    @State private var selectedPrefectures = Set<String>()

    private var recommendedDays: Int {
        max(1, viewModel.suggestedDays(
            source: source,
            airport: airport,
            favoriteCastleIDs: favoriteCastleIDs,
            selectedPrefectures: selectedPrefectures
        ))
    }

    private var availablePrefectures: [String] {
        Array(Set(viewModel.castles.map(\.city))).sorted()
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                hero
                plannerControls

                if viewModel.isLoading {
                    ProgressView("正在整備百名城資料…")
                        .frame(maxWidth: .infinity, minHeight: 220)
                } else if viewModel.itinerary.isEmpty {
                    emptyPlan
                } else {
                    planSummary
                    itineraryList
                }
            }
            .padding(20)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("攻城路線")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.load()
            makePlan()
        }
        .onChange(of: source) { _, newSource in
            if newSource == .favorites, favoriteCastleIDs.isEmpty { source = .recommendations }
            makePlan()
        }
        .onChange(of: airport) { _, _ in makePlan() }
        .onChange(of: days) { _, _ in makePlan() }
        .onChange(of: selectedPrefectures) { _, _ in makePlan() }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 9) {
            Label("軍師的攻城行程", systemImage: "map.fill")
                .font(.title3.bold())
            Text("從\(airport.rawValue)出陣。一日一城為原則，僅同縣市且概略車程 3 小時內才安排第二座城。")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.88))
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.black, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var plannerControls: some View {
        VStack(alignment: .leading, spacing: 16) {
            Picker("規劃方式", selection: $source) {
                ForEach(ItinerarySource.allCases) { source in
                    Text(source.rawValue).tag(source)
                }
            }
            .pickerStyle(.segmented)

            Text(source.description)
                .font(.caption)
                .foregroundStyle(.secondary)

            if source == .prefectures {
                VStack(alignment: .leading, spacing: 9) {
                    Text("這趟會去的縣市")
                        .font(.subheadline.weight(.semibold))
                    Text("可複選；只會推薦這些縣市內的百名城。")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 74), spacing: 8)], spacing: 8) {
                        ForEach(availablePrefectures, id: \.self) { prefecture in
                            Button {
                                if selectedPrefectures.contains(prefecture) {
                                    selectedPrefectures.remove(prefecture)
                                } else {
                                    selectedPrefectures.insert(prefecture)
                                }
                            } label: {
                                Text(prefecture)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(selectedPrefectures.contains(prefecture) ? .white : .primary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(selectedPrefectures.contains(prefecture) ? Color.black : Color(uiColor: .secondarySystemGroupedBackground), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            Picker("出入機場", selection: $airport) {
                ForEach(JapanAirport.allCases) { airport in
                    Text(airport.rawValue).tag(airport)
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("攻略天數").font(.subheadline.weight(.semibold))
                    if source == .favorites {
                        Text("\(favoriteCastleIDs.count) 座收藏城，建議至少 \(recommendedDays) 天")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if source == .prefectures {
                        Text(selectedPrefectures.isEmpty ? "請先選擇至少一個縣市" : "建議至少 \(recommendedDays) 天完成所選城堡")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("一日一城；符合條件才會加排第二座")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Stepper("\(days) 天", value: $days, in: 1...10)
                    .font(.subheadline.weight(.bold))
                    .fixedSize()
            }

            if (source == .favorites && !favoriteCastleIDs.isEmpty) || (source == .prefectures && !selectedPrefectures.isEmpty) {
                Button {
                    days = min(10, recommendedDays)
                    makePlan()
                } label: {
                    Label("一鍵採用建議：\(recommendedDays) 天", systemImage: "wand.and.stars")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(.black, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var emptyPlan: some View {
        let isFavorites = source == .favorites
        let isPrefectures = source == .prefectures
        return ContentUnavailableView(
            isFavorites ? "先收藏城堡" : (isPrefectures ? "選擇這趟會去的縣市" : "暫時無法規劃路線"),
            systemImage: isFavorites ? "heart" : "map",
            description: Text(isFavorites ? "收藏城堡後，軍師會自動排出攻略順序。" : (isPrefectures ? "可複選縣市，軍師會挑選其中的百名城。" : "請稍後再試一次。"))
        )
        .frame(maxWidth: .infinity, minHeight: 250)
    }

    private var planSummary: some View {
        VStack(alignment: .leading, spacing: 5) {
            Label("出陣建議", systemImage: "flag.checkered")
                .font(.headline)
            Text("共安排 \(viewModel.itinerary.flatMap(\.castles).count) 座城堡，\(viewModel.itinerary.count) 天完成。")
                .font(.subheadline)
            if viewModel.unscheduledCount > 0 {
                Text("尚有 \(viewModel.unscheduledCount) 座未排入；可增加天數，或採用建議天數。")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var itineraryList: some View {
        LazyVStack(spacing: 13) {
            ForEach(viewModel.itinerary) { day in
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("DAY \(day.day)")
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(.black, in: Capsule())
                        Spacer()
                        Label("約 \(day.estimatedDistanceKm) km", systemImage: "car.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    ForEach(Array(day.castles.enumerated()), id: \.element.id) { index, castle in
                        HStack(spacing: 12) {
                            Text("\(index + 1)")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(.black, in: Circle())
                            VStack(alignment: .leading, spacing: 3) {
                                Text(castle.name).font(.headline)
                                Text(castle.city)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: index == day.castles.count - 1 ? "flag.checkered" : "arrow.down")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(16)
                .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
    }

    private func makePlan() {
        guard !viewModel.isLoading else { return }
        viewModel.plan(
            source: source,
            airport: airport,
            days: days,
            favoriteCastleIDs: favoriteCastleIDs,
            selectedPrefectures: selectedPrefectures
        )
    }
}

#Preview {
    NavigationStack{
        FavoritesView()
    }
}


struct FavoriteCastleBlockView: View {
    var castle: Castle
    
    var body: some View {
        NavigationLink{
            CastleInfoView(castle: castle)
                
            
        } label: {
            HStack {
                AsyncImage(url: URL(string: castle.imageURL[0])) { image in
                    image
                        .resizable()
                        .cornerRadius(10)
                } placeholder: {
                    Color.black
                }
                .frame(width: 50, height: 50)
                .shadow(color:Color.black.opacity(0.4), radius: 4)
                
                VStack(alignment: .leading){
                    Text(castle.name)
                        .foregroundStyle(.primary)
                    
                    Text(castle.city)
                        .foregroundStyle(.secondary)
                }
                
            }
        }
    }
}


struct FavoriteRamenBlockView: View {
    var ramen: Ramen
    
    var body: some View {
        NavigationLink{
            RamenInfoView(ramen: ramen)
                
            
        } label: {
            HStack {
                AsyncImage(url: URL(string: ramen.imageURL[0])) { image in
                    image
                        .resizable()
                        .cornerRadius(10)
                } placeholder: {
                    Color.black
                }
                .frame(width: 50, height: 50)
                .shadow(color:Color.black.opacity(0.4), radius: 4)
                
                VStack(alignment: .leading){
                    Text(ramen.name)
                        .foregroundStyle(.primary)
                    
                    HStack {
                        Text(ramen.category.rawValue)
                            .foregroundStyle(.secondary)
                        
                        Text(ramen.city)
                            .foregroundStyle(.secondary)
                        
                        Text(ramen.station)
                            .foregroundStyle(.secondary)
                    }
                }
                
            }
        }
    }
}

struct FavoriteTWRamenBlockView: View {
    var ramen: TWRamen
    
    var body: some View {
        NavigationLink{
            TWRamenInfoView(ramen: ramen)
                
            
        } label: {
            HStack {
                AsyncImage(url: URL(string: ramen.reviewImageUrls?[0] ?? ramen.streetView)) { image in
                    image
                        .resizable()
                        .cornerRadius(10)
                } placeholder: {
                    Color.black
                }
                .frame(width: 50, height: 50)
                .shadow(color:Color.black.opacity(0.4), radius: 4)
                
                VStack(alignment: .leading){
                    Text(ramen.name)
                        .foregroundStyle(.primary)
                    
                    HStack {
                        Text(ramen.city)
                            .foregroundStyle(.secondary)
                        
                        Text(ramen.mrt)
                            .foregroundStyle(.secondary)
                    }
                }
                
            }
        }
    }
}
