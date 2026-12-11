
//
//  RamenManager.swift
//  TOH
//
//  Created by Alia on 2025/2/6.
//

import Foundation
import SwiftUI
import FirebaseFirestore
import CoreLocation


struct Ramen: Hashable, Identifiable, Codable {
    var id : Int
    var name: String
    var city: String
    var station: String
    var address: String
    /// 日本國土地理院地址搜尋補齊後，會同步儲存在 Firestore 的座標。
    /// Optional 讓舊資料在尚未執行匯入工具前仍能正常解碼。
    var latitude: Double?
    var longitude: Double?
    var isFeatured: Bool
    var isFavorite: Bool
    var year: [Int]
    var rating: Double
    var review: String
    //var tag: [String]
    var open: String
    var url: String
    var imageURL: [String]
    /// One-based photo position: 1 is the first image, 3 is the third.
    /// Missing or out-of-range values fall back to the first available image.
    var coverPhotoNumber: Int?

    var coverPhotoURL: URL? {
        guard !imageURL.isEmpty else { return nil }
        let number = coverPhotoNumber ?? 1
        let index = (1...imageURL.count).contains(number) ? number - 1 : 0
        return URL(string: imageURL[index])
    }

    
    

    // Enriched scraper fields are optional so existing JSON/Firestore documents still decode.
    var tabelogId: String?
    var scrapedAt: String?
    var nameLocalized: String?
    var localizedUrl: String?
    var reviewCount: Int?
    var genres: [String]?
    var genreText: String?
    var prefecture: String?
    var area: String?
    var subArea: String?
    var addressParts: AddressParts?
    var access: String?
    var walkMinutes: Int?
    var stationDistanceM: Int?
    var phone: String?
    var reservation: String?
    var lunchBudget: Budget?
    var dinnerBudget: Budget?
    var budgetText: String?
    var budgetFromReviews: String?
    var priceRange: String?
    var businessHours: BusinessHours?
    var closedDays: String?
    var payment: Payment?
    var serviceCharge: String?
    var serviceChargeJa: String?
    var seats: Int?
    var seatsText: String?
    var privateRoom: String?
    var privateHire: String?
    var smoking: String?
    var parking: String?
    var space: String?
    var drinks: String?
    var food: String?
    var occasions: String?
    var services: String?
    var children: String?
    var dressCode: String?
    var homepage: String?
    var openedOn: String?
    var awards: [String]?
    var isHyakumeiten: Bool?
    var tabelogAward: String?
    var remarks: String?
    var moved: String?
    var sourceStatus: SourceStatus?

    struct Budget: Hashable, Codable {
        var text: String?
        var minimum: Int?
        var maximum: Int?
        var currency: String?
    }

    struct AddressParts: Hashable, Codable {
        var postcode: String?
        var region: String?
        var locality: String?
        var street: String?
    }

    struct BusinessHours: Hashable, Codable {
        var services: [Service]?
        var notices: [String]?
        var text: String?

        struct Service: Hashable, Codable {
            var days: String?
            var time: String?
            var lastOrder: String?
        }
    }

    struct Payment: Hashable, Codable {
        var text: String?
        var cards: Bool?
        var cardBrands: [String]?
        var eMoney: Bool?
        var qrPay: Bool?
    }

    // This is the status reported by the scraper at scrapedAt, not a live opening status.
    struct SourceStatus: Hashable, Codable {
        var badge: String?
        var live: Bool?
        var gloss: String?
        var titlePrefix: String?
        var notice: String?
    }

    // Keep the scalar for compatibility; use effectiveCategories for membership.
    var category: Category
    var categories: [Category]?

    var effectiveCategories: [Category] {
        var result: [Category] = []
        for item in (categories ?? []) + [category] {
            if !result.contains(item) { result.append(item) }
        }
        return result
    }

    func belongs(to category: Category) -> Bool {
        effectiveCategories.contains(category)
    }
    enum Category: String, CaseIterable, Codable {
        case tokyo = "Tokyo"
        case osaka = "Osaka"
        case east = "East"
        case west = "West"
        case hokkaido = "Hokkaido"
        case kanagawa = "Kanagawa"
        case aichi = "Aichi"
    }
    
    private var imageName: String
    var image: Image {
        Image(imageName)
    }
    
    var featureImage: Image? {
        isFeatured ? Image(imageName + "_feature") : nil
    }
    
    init(
        id : Int,
        name: String,
        city: String,
        station: String,
        address: String,
        latitude: Double? = nil,
        longitude: Double? = nil,
        isFeatured: Bool,
        isFavorite: Bool,
        year: [Int],
        rating: Double,
        review: String,
        //var tag: [String]
        open: String,
        url: String,
        imageURL: [String],
        category: Category,
        imageName: String,
        categories: [Category]? = nil,
        coverPhotoNumber: Int? = nil
        
    ) {
        self.id = id
        self.name = name
        self.city = city
        self.station = station
        self.address = address
        self.latitude = latitude
        self.longitude = longitude
        self.isFavorite = isFavorite
        self.isFeatured = isFeatured
        self.year = year
        self.rating = rating
        self.review = review
        self.open = open
        self.url = url
        self.imageURL = imageURL
        self.coverPhotoNumber = coverPhotoNumber
        self.category = category
        self.categories = categories
        self.imageName = imageName
    }

    var locationCoordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    /*
    var coordinates: Coordinates
    var locationCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(
            latitude: coordinates.latitude,
            longitude: coordinates.longitude)
    }
    
    struct Coordinates: Hashable, Codable {
        var latitude: Double
        var longitude: Double
    }
    
    struct Opentimes: Hashable, Codable {
        var Mon: String
        var Tue: String
        var Wed: String
        var Thu: String
        var Fri: String
        var Sat: String
        var Sun: String
    }
     */
}

final class RamenManager {
    
    static let shared = RamenManager()
    private init() {}
    
    // Debug builds can read an isolated collection during migration tests.
    // Release builds use the versioned collection; old App versions keep reading ramens.
    private var ramenCollection: CollectionReference {
        #if DEBUG
        let requested = ProcessInfo.processInfo.environment["TOH_RAMEN_COLLECTION"]
        let name = (requested?.isEmpty == false) ? requested! : "ramens_v2"
        #else
        let name = "ramens_v2"
        #endif
        return Firestore.firestore().collection(name)
    }
    
    private func ramenDocument(ramenId: String) -> DocumentReference {
        ramenCollection.document(ramenId)
    }
    
    func getRamen(ramenId: String) async throws -> Ramen {
        try await ramenDocument(ramenId: ramenId).getDocument(as: Ramen.self)
    }
    
    func getAllramens() async throws -> [Ramen] {
        try await ramenCollection.getDocuments(as: Ramen.self)
    }
    
    // 可以看影片第13,14學query跟filter
    private func getAllRamensQuery() async throws -> Query {
        ramenCollection
    }
    
}
