//
//  ExploreView.swift
//  TOH
//
//  Created by Alia on 2025/2/26.
//

import SwiftUI
import MapKit
import CoreLocation
import FirebaseAnalytics
#if DEBUG
import FirebaseFirestore
#endif

extension CLLocationCoordinate2D {
    static let osaka = CLLocationCoordinate2D(latitude: 34.685216, longitude: 135.5231272757)
}

enum ExploreSelection {
    case castle(Castle)
    case taiwanRamen(TWRamen)
    case japaneseRamen(Ramen)
}

private enum CastleExploreFilter: String, CaseIterable, Identifiable {
    case all = "全部"
    case favorites = "已收藏"
    case visited = "已攻下"

    var id: Self { self }
}

private enum CastleExploreSeries: String, CaseIterable, Identifiable {
    case all = "全部"
    case hundred = "百名城"
    case continued = "續百名城"
    var id: Self { self }
}

private struct JapaneseRamenCluster: Identifiable {
    let id: String
    let coordinate: CLLocationCoordinate2D
    let count: Int
}

struct ExploreView: View {
    @StateObject private var castleViewModel = CastleViewModel()
    @StateObject private var ramenViewModel = RamenViewModel()
    @StateObject private var twRamenViewModel = TWRamenViewModel()
    
    @State private var selectedCoordinate: CLLocationCoordinate2D?
    @State var selectedItem: ExploreSelection?
    
    @State var queryString: String = ""
    @State private var searchResults: [MKMapItem] = []
    @State var visibleRegion: MKCoordinateRegion?
    @State var selectedResult: MKMapItem?
    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var mapPosition: MapCameraPosition = .region(MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 34.687234, longitude: 135.525842),
        span: MKCoordinateSpan(latitudeDelta: 20, longitudeDelta: 20)
    ))
    @StateObject private var locationManager = LocationManager()
    @State var route: MKRoute?
    
    @Namespace var mapScope
    @State private var isShowingSheet = false
    @State private var isShowingCastle = false
    @State private var isShowingRamen = false
    @State private var isShowingJapaneseRamen = false
    @State private var castleFilter: CastleExploreFilter = .all
    @State private var equippedMapPinAssetName: String?
    @ObservedObject private var premiumAccess = CastlePremiumAccess.shared
    @State private var castleSeries: CastleExploreSeries = .all
    @State private var showCastlePremium = false
    #if DEBUG
    @State private var testCastles: [Castle] = []
    @State private var testMode = false
    @State private var testError: String?
    @State private var testFavoriteIds: Set<Int> = []
    @State private var testVisitedIds: Set<Int> = []
    #endif

    private var canViewContinued: Bool {
        #if DEBUG
        if testMode && isTestAdmin { return true }
        #endif
        return premiumAccess.isPremium
    }

    #if DEBUG
    private var isTestAdmin: Bool {
        (try? AuthenticationManager.shared.getAuthenticatedUser().uid) == "AX6fTlZT1OayI72HzkGfmcpeCR53"
    }
    #endif

    private var displayedCastles: [Castle] {
        var source = castleViewModel.castles
        #if DEBUG
        if testMode && isTestAdmin {
            let testIds = Set(testCastles.map(\.id))
            source.removeAll { testIds.contains($0.id) }
            source.append(contentsOf: testCastles)
        }
        #endif
        let castles = source.filter {
            if $0.effectiveSeries == .continued && !canViewContinued { return false }
            switch castleSeries {
            case .all: return true
            case .hundred: return $0.effectiveSeries == .hundred
            case .continued: return $0.effectiveSeries == .continued
            }
        }
        switch castleFilter {
        case .all:
            return castles
        case .favorites:
            return castles.filter { castle in
                #if DEBUG
                if isTestCastle(castle) { return testFavoriteIds.contains(castle.id) }
                #endif
                return castleViewModel.favoriteCastleIds.contains(castle.id)
            }
        case .visited:
            return castles.filter { castle in
                #if DEBUG
                if isTestCastle(castle) { return testVisitedIds.contains(castle.id) }
                #endif
                return castleViewModel.visitedCastleIds.contains(castle.id)
            }
        }
    }

    /// 日本全國縮小地圖時先以群集呈現；放大到城市尺度後才建立個別店家標記。
    private var shouldClusterJapaneseRamens: Bool {
        let region = currentMapRegion
        return max(region.span.latitudeDelta, region.span.longitudeDelta) > 1.2
    }

    /// 個別標記的硬上限，避免 MapKit 同時配置數百個 SwiftUI Annotation。
    private var visibleJapaneseRamens: [Ramen] {
        let center = currentMapRegion.center
        return ramenViewModel.ramens
            .filter { ramen in
                guard let coordinate = ramen.locationCoordinate else { return false }
                return regionContains(coordinate, in: currentMapRegion)
            }
            .sorted { left, right in
                guard let leftCoordinate = left.locationCoordinate,
                      let rightCoordinate = right.locationCoordinate else { return false }
                return distance(from: center, to: leftCoordinate) < distance(from: center, to: rightCoordinate)
            }
            .prefix(120)
            .map { $0 }
    }

    private var japaneseRamenClusters: [JapaneseRamenCluster] {
        guard shouldClusterJapaneseRamens else { return [] }
        let region = currentMapRegion
        let latitudeStep = max(region.span.latitudeDelta / 5, 0.25)
        let longitudeStep = max(region.span.longitudeDelta / 5, 0.25)

        let grouped = Dictionary(grouping: ramenViewModel.ramens.compactMap { ramen -> Ramen? in
            guard let coordinate = ramen.locationCoordinate, regionContains(coordinate, in: region) else { return nil }
            return ramen
        }) { ramen in
            let latitudeBucket = Int((ramen.latitude! - region.center.latitude) / latitudeStep)
            let longitudeBucket = Int((ramen.longitude! - region.center.longitude) / longitudeStep)
            return "\(latitudeBucket)-\(longitudeBucket)"
        }

        return grouped.compactMap { key, ramens in
            guard !ramens.isEmpty else { return nil }
            let coordinates = ramens.compactMap(\.locationCoordinate)
            let latitude = coordinates.map(\.latitude).reduce(0, +) / Double(coordinates.count)
            let longitude = coordinates.map(\.longitude).reduce(0, +) / Double(coordinates.count)
            return JapaneseRamenCluster(
                id: key,
                coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
                count: ramens.count
            )
        }
        .sorted { $0.count > $1.count }
        .prefix(25)
        .map { $0 }
    }

    private var currentMapRegion: MKCoordinateRegion {
        visibleRegion ?? MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 34.687234, longitude: 135.525842),
            span: MKCoordinateSpan(latitudeDelta: 20, longitudeDelta: 20)
        )
    }

    private var japaneseRamenMapStatus: String? {
        guard isShowingJapaneseRamen else { return nil }
        if shouldClusterJapaneseRamens {
            return "\(japaneseRamenClusters.count) 個拉麵群集・放大地圖查看店家"
        }
        let visibleCount = ramenViewModel.ramens.filter { ramen in
            guard let coordinate = ramen.locationCoordinate else { return false }
            return regionContains(coordinate, in: currentMapRegion)
        }.count
        return visibleCount > 120 ? "此區顯示最近 120 / \(visibleCount) 間拉麵" : "此區 \(visibleCount) 間日本拉麵"
    }

    private func regionContains(_ coordinate: CLLocationCoordinate2D, in region: MKCoordinateRegion) -> Bool {
        let latitudeDelta = abs(coordinate.latitude - region.center.latitude)
        let longitudeDelta = abs(coordinate.longitude - region.center.longitude)
        return latitudeDelta <= region.span.latitudeDelta / 2 && longitudeDelta <= region.span.longitudeDelta / 2
    }

    private func distance(from origin: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) -> CLLocationDistance {
        CLLocation(latitude: origin.latitude, longitude: origin.longitude)
            .distance(from: CLLocation(latitude: destination.latitude, longitude: destination.longitude))
    }

    private func zoomToCluster(_ cluster: JapaneseRamenCluster) {
        mapPosition = .region(MKCoordinateRegion(
            center: cluster.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 1.0, longitudeDelta: 1.0)
        ))
    }

    func search(for query: String) {
        queryString = query
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.resultTypes = .pointOfInterest
        request.region = visibleRegion ?? MKCoordinateRegion(
            center: .osaka,
            span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
        )
         
        Task {
            
            let search = MKLocalSearch(request: request)
            let response = try? await search.start()
            searchResults = response?.mapItems ?? []
        }
    }
    func getRoute(dest: MKMapItem) async -> MKRoute? {
        route = nil
        let request = MKDirections.Request()
        if let xx = locationManager.lastKnownLocation  {
            request.source =  MKMapItem(placemark: MKPlacemark(coordinate: xx))
        } else {
            request.source = MKMapItem(placemark: MKPlacemark(coordinate: .osaka))
        }
        request.destination = dest
        let directions = MKDirections(request: request)
        let resp = try? await directions.calculate()
        return resp?.routes.first
    }
    
    func getDirection() {
        guard let selectedResult else { return }
      Task {
          route = await getRoute(dest: selectedResult)
      }
    }
    //Map(selection: $selectedResult)
    
    
    var body: some View {
        //position: .constant(.region(mapRegion))
        Map(position: $mapPosition, selection: $selectedResult, scope: mapScope){
            UserAnnotation()
            
            if isShowingCastle {
                ForEach(displayedCastles, id: \.self) { c in
                    if let coordinate = c.locationCoordinate {
                        Annotation(c.name, coordinate: coordinate) {
                            CastleAnnotationView(
                                castle: c,
                                equippedMapPinAssetName: isFavoriteCastle(c) ? equippedMapPinAssetName : nil
                            ) {
                                selectedItem = .castle(c)
                                isShowingSheet = true
                            }
                        }
                    }
                }
            }
            
            if isShowingRamen {
                ForEach(twRamenViewModel.twRamens, id: \.self) { r in
                    Annotation(r.name, coordinate: CLLocationCoordinate2D(latitude: r.latitude, longitude: r.longitude)) {
                        RamenAnnotationView(ramen: r) {
                            selectedItem = .taiwanRamen(r)
                            isShowingSheet = true
                        }
                    }
                }
            }

            if isShowingJapaneseRamen {
                if shouldClusterJapaneseRamens {
                    ForEach(japaneseRamenClusters) { cluster in
                        Annotation("\(cluster.count) 間拉麵", coordinate: cluster.coordinate) {
                            Button {
                                zoomToCluster(cluster)
                            } label: {
                                VStack(spacing: 1) {
                                    Image(systemName: "fork.knife")
                                        .font(.caption.bold())
                                    Text("\(cluster.count)")
                                        .font(.caption2.bold())
                                }
                                .foregroundStyle(.white)
                                .frame(width: 38, height: 38)
                                .background(.orange, in: Circle())
                                .overlay { Circle().stroke(.white, lineWidth: 2) }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else {
                    ForEach(visibleJapaneseRamens, id: \.id) { ramen in
                        if let coordinate = ramen.locationCoordinate {
                            Annotation(ramen.name, coordinate: coordinate) {
                            Button {
                                selectedItem = .japaneseRamen(ramen)
                                isShowingSheet = true
                            } label: {
                                Image(systemName: "fork.knife.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(.orange)
                                    .background(.white, in: Circle())
                            }
                            .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            
            if let route {
                MapPolyline(route)
                    .stroke(.blue, lineWidth: 5)
            }
        }
        .mapControls {
            //MapUserLocationButton() // 目前位置
            //MapCompass() // 指北針
            MapScaleView() // 比例尺
        }
        .overlay(alignment: .bottomTrailing) {
            VStack {
                MapUserLocationButton(scope: mapScope)
                MapCompass(scope: mapScope)
                    .mapControlVisibility(.visible)
            }
            .padding(.trailing, 10)
            .buttonBorderShape(.circle)
        }
        .overlay(alignment: .top) {
            if let japaneseRamenMapStatus {
                Label(japaneseRamenMapStatus, systemImage: shouldClusterJapaneseRamens ? "circle.3.inset.filled" : "fork.knife")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.top, 10)
            }
        }
        .mapScope(mapScope)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                if isShowingCastle {
                    VStack(spacing: 6) {
                    HStack(spacing: 8) {
                        Text("城堡系列").font(.caption2).frame(width: 52)
                        Picker("城堡系列", selection: Binding(
                            get: { castleSeries },
                            set: { series in
                                if series == .continued && !canViewContinued {
                                    showCastlePremium = true
                                } else {
                                    castleSeries = series
                                }
                            }
                        )) {
                            ForEach(CastleExploreSeries.allCases) { series in
                                Text(series.rawValue).tag(series)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    HStack(spacing: 8) {
                    Text("我的紀錄").font(.caption2).frame(width: 52)
                    Picker("城堡紀錄", selection: $castleFilter) {
                        ForEach(CastleExploreFilter.allCases) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    .pickerStyle(.segmented)
                    }
                    #if DEBUG
                    if isTestAdmin {
                        Toggle("測試續百名城", isOn: $testMode)
                            .font(.caption)
                            .onChange(of: testMode) { _, enabled in
                                if enabled {
                                    refreshTestRecords()
                                    Task { await loadTestCastles() }
                                } else {
                                    testCastles = []
                                    if castleSeries == .continued && !premiumAccess.isPremium {
                                        castleSeries = .all
                                    }
                                }
                            }
                        if let testError { Text(testError).font(.caption2).foregroundStyle(.red) }
                    }
                    #endif
                    }
                    .padding(8)
                    .frame(maxWidth: 340)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                }

                HStack {
                    Toggle("🏯", isOn: $isShowingCastle)
                        .toggleStyle(.button)
                        .tint(.black)

                    Toggle("🍜🇯🇵", isOn: $isShowingJapaneseRamen)
                        .toggleStyle(.button)
                        .tint(.black)

                    Toggle("🍜🇹🇼", isOn: $isShowingRamen)
                        .toggleStyle(.button)
                        .tint(.black)
                }
                .labelStyle(.iconOnly)
            }
        }
         
        .onTapGesture {
            getDirection()
        }
        .onChange(of: searchResults) {
            position = .automatic
        }
        
         .onMapCameraChange(frequency: .onEnd) {
             context in visibleRegion = context.region
         }
         
        // type: standard or imagery or hybrid
        .mapStyle(.standard(elevation: .realistic))
        //.mapStyle(.imagery(elevation: .realistic))
        .sheet(isPresented: $isShowingSheet) {
            if let selectedItem {
                switch selectedItem {

                case .castle(let castle):
                    CastleInfoView(castle: castle, isTestPreview: isTestCastle(castle))

                case .taiwanRamen(let ramen):
                    TWRamenInfoView(ramen: ramen)

                case .japaneseRamen(let ramen):
                    RamenInfoView(ramen: ramen)
                }
            }
        }
        .onChange(of: premiumAccess.isPremium) { _, isPremium in
            if !isPremium && castleSeries == .continued { castleSeries = .all }
            Task { try? await castleViewModel.getAllCastles() }
        }
        .fullScreenCover(isPresented: $showCastlePremium) {
            ContinuedCastlePremiumView()
        }
        .onAppear {
            // 追蹤畫面瀏覽
            Analytics.logEvent(AnalyticsEventScreenView, parameters: [
                    AnalyticsParameterScreenName: "ExploreView",
                    AnalyticsParameterScreenClass: "ExploreView"
                  ])
            Task {
                await castleViewModel.loadCastleCollectionFilters()
            }
        }
        #if DEBUG
        .onReceive(NotificationCenter.default.publisher(for: ContinuedCastleTestStore.changed)) { _ in
            refreshTestRecords()
        }
        #endif
        .task{
            await premiumAccess.refresh()
            LocationManager().checkIfLocationServicesIsEnabled()
            try? await castleViewModel.getAllCastles()
            try? await ramenViewModel.getAllRamens()
            try? await twRamenViewModel.getAllRamens()
            if let userId = try? AuthenticationManager.shared.getAuthenticatedUser().uid,
               let user = try? await UserManager.shared.getUser(userId: userId) {
                equippedMapPinAssetName = ShopCatalog.item(id: user.equippedMapPin)?.assetName
            }
        }
    }

    private func isTestCastle(_ castle: Castle) -> Bool {
        #if DEBUG
        return testMode && isTestAdmin && testCastles.contains { $0.id == castle.id }
        #else
        return false
        #endif
    }

    private func isFavoriteCastle(_ castle: Castle) -> Bool {
        #if DEBUG
        if isTestCastle(castle) { return testFavoriteIds.contains(castle.id) }
        #endif
        return castleViewModel.favoriteCastleIds.contains(castle.id)
    }

    #if DEBUG
    private func refreshTestRecords() {
        guard isTestAdmin, testMode else {
            testFavoriteIds = []
            testVisitedIds = []
            return
        }
        testFavoriteIds = ContinuedCastleTestStore.favoriteIDs
        testVisitedIds = Set(ContinuedCastleTestStore.visits.map(\.castleId))
    }

    @MainActor
    private func loadTestCastles() async {
        guard isTestAdmin, testMode else { return }
        do {
            let result = try await Firestore.firestore().collection("castles_test_continued")
                .getDocuments(as: Castle.self)
            guard isTestAdmin, testMode else { return }
            testCastles = result
            testError = nil
        } catch {
            testError = "測試資料讀取失敗：\(error.localizedDescription)"
            testCastles = []
        }
    }
    #endif
}

#Preview {
    ExploreView()
}
