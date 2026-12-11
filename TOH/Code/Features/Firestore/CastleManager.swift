
//
//  CastleManager.swift
//  TOH
//
//  Created by Alia on 2025/2/6.
//

import Foundation
import FirebaseFirestore
import SwiftUI
import CoreLocation
import FirebaseAuth
import StoreKit

@MainActor
final class CastlePremiumAccess: ObservableObject {
    static let shared = CastlePremiumAccess()
    static let productID = "premium2026"
    // The same non-consumable product is available in both sandbox and release.
    static let purchasesEnabled = true
    @Published private(set) var isPremium = false
    @Published private(set) var product: Product?
    @Published private(set) var isLoadingProduct = false
    @Published private(set) var isProcessing = false
    @Published var message: String?
    private var applePremium = false
    private var legacyPremium = false
    private var updatesTask: Task<Void, Never>?

    private init() {
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                if case .verified(let transaction) = result, transaction.productID == Self.productID {
                    await self.refreshAppleEntitlement()
                    await transaction.finish()
                }
            }
        }
    }

    deinit { updatesTask?.cancel() }

    func loadProduct() async {
        guard !isLoadingProduct else { return }
        isLoadingProduct = true
        defer { isLoadingProduct = false }
        do {
            product = try await Product.products(for: [Self.productID]).first
            if product == nil { message = "目前無法取得商品資訊，請稍後再試。" }
        } catch {
            message = "無法連接 App Store，請檢查網路後再試。"
        }
    }

    func purchase() async {
        guard Self.purchasesEnabled else { return }
        guard !isProcessing else { return }
        guard let product else { await loadProduct(); return }
        isProcessing = true
        defer { isProcessing = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    message = "無法驗證購買紀錄，請聯絡客服。"
                    return
                }
                await refreshAppleEntitlement()
                await transaction.finish()
                message = isPremium ? "購買成功，已解鎖 Premium！" : "購買已完成，正在確認您的權益。"
            case .pending: message = "購買正在等待核准，完成後將自動解鎖。"
            case .userCancelled: break
            @unknown default: message = "購買尚未完成，請稍後再試。"
            }
        } catch { message = "購買未完成：\(error.localizedDescription)" }
    }

    func restore() async {
        guard !isProcessing else { return }
        isProcessing = true
        defer { isProcessing = false }
        do {
            try await AppStore.sync()
            await refreshAppleEntitlement()
            message = applePremium ? "已恢復 Premium 購買。" : "找不到此 Apple 帳號的 Premium 購買紀錄。"
        } catch { message = "無法恢復購買：\(error.localizedDescription)" }
    }

    private func refreshAppleEntitlement() async {
        var entitled = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.productID,
               transaction.revocationDate == nil {
                entitled = true
            }
        }
        applePremium = entitled
        isPremium = applePremium || legacyPremium
    }

    func refresh() async {
        await refreshAppleEntitlement()
        legacyPremium = false
        isPremium = applePremium
        guard let user = Auth.auth().currentUser, !user.isAnonymous else { return }
        do {
            let snapshot = try await Firestore.firestore().collection("entitlements")
                .document(user.uid).getDocument(source: .server)
            guard Auth.auth().currentUser?.uid == user.uid,
                  let data = snapshot.data(), data["premium"] as? Bool == true else { return }
            if let expiresAt = data["expiresAt"] as? Timestamp, expiresAt.dateValue() <= Date() { return }
            legacyPremium = true
            isPremium = applePremium || legacyPremium
        } catch {
            isPremium = applePremium
        }
    }
}

enum CastleSeries: String, CaseIterable, Identifiable {
    case hundred
    case continued

    var id: Self { self }

    var title: String {
        switch self {
        case .hundred: "日本百名城"
        case .continued: "續日本百名城"
        }
    }
}

struct Castle: Hashable, Identifiable, Codable {
    var id : Int
    var name: String
    var jpName: String
    var area: String
    var city: String
    var address: String
    var access: String
    /// 新版交通卡使用此欄位；access 保留舊版所需的完整交通與集章內容。
    var accessDisplay: String?
    var description: String
    var castleType: String?
    var constructionPeriod: String?
    var builder: String?
    var mainLords: String?
    var isFavorite: Bool
    var isFeatured: Bool
    var url: String
    /// 未填欄位的既有百名城仍會以已公開資料處理，避免舊資料突然消失。
    var castleSeries: String?
    var isPublished: Bool?
    /// 舊版百名城未獨立儲存這些欄位，缺少時保留原本 access 的內容。
    var stampLocation: String?
    var stampNotes: String?
    var stampInfoSources: [String]?
    var stampInfoSourceDate: String?
    
    private var imageName: String
    var image: Image {
        Image(imageName)
    }
    
    var imageURL: [String]
    
    /// 部分續百名城尚未建立精確座標；保留城堡資料，但不在地圖與路線規劃中顯示。
    var coordinates: Coordinates?
    var locationCoordinate: CLLocationCoordinate2D? {
        guard let coordinates else { return nil }
        return CLLocationCoordinate2D(
            latitude: coordinates.latitude,
            longitude: coordinates.longitude)
    }

    var effectiveSeries: CastleSeries {
        if let castleSeries, let series = CastleSeries(rawValue: castleSeries) {
            return series
        }
        return id > 100 ? .continued : .hundred
    }

    var isVisibleInApp: Bool {
        isPublished ?? true
    }
    
    struct Coordinates: Hashable, Codable {
        var latitude: Double
        var longitude: Double
    }
    
    // CodingKey可以確保協作者不用去猜資料欄位的名稱

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case jpName = "jpName"
        case area = "area"
        case city = "city"
        case address = "address"
        case coordinates = "coordinates"
        case access = "access"
        case accessDisplay = "accessDisplay"
        case isFavorite = "isFavorite"
        case isFeatured = "isFeatured"
        case imageName = "imageName"
        case imageURL = "imageURL"
        case description = "description"
        case castleType = "castleType"
        case constructionPeriod = "constructionPeriod"
        case builder = "builder"
        case mainLords = "mainLords"
        case url = "url"
        case castleSeries = "castleSeries"
        case isPublished = "isPublished"
        case stampLocation = "stampLocation"
        case stampNotes = "stampNotes"
        case stampInfoSources = "stampInfoSources"
        case stampInfoSourceDate = "stampInfoSourceDate"
    }
    
    // mutate the struct from within the struct itself
    mutating func toggleFavorite() {
        let currentValue = isFavorite
        isFavorite = !currentValue
    }
    
    /*
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(Int.self, forKey: .id)
        self.name = try container.decode(String.self, forKey: .name)
        self.jpName = try container.decode(String.self, forKey: .jpName)
        self.area = try container.decode(String.self, forKey: .area)
        self.city = try container.decode(String.self, forKey: .city)
        self.address = try container.decode(String.self, forKey: .address)
        self.coordinates = try container.decode(Coordinates.self, forKey: .coordinates)
        self.access = try container.decode(String.self, forKey: .access)
        self.isFavorite = try container.decode(Bool.self, forKey: .isFavorite)
        self.isFeatured = try container.decode(Bool.self, forKey: .isFeatured)
        self.imageName = try container.decode(String.self, forKey: .imageName)
        self.imageURL = try container.decode([String].self, forKey: .imageURL)
        self.description = try container.decode(String.self, forKey: .description)
    }
    
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.name, forKey: .name)
        try container.encode(self.jpName, forKey: .jpName)
        try container.encode(self.area, forKey: .area)
        try container.encode(self.city, forKey: .city)
        try container.encode(self.address, forKey: .address)
        try container.encode(self.coordinates, forKey: .coordinates)
        try container.encode(self.access, forKey: .access)
        try container.encode(self.isFavorite, forKey: .isFavorite)
        try container.encode(self.isFeatured, forKey: .isFeatured)
        try container.encode(self.imageName, forKey: .imageName)
        try container.encode(self.imageURL, forKey: .imageURL)
        try container.encode(self.description, forKey: .description)
    }
     */
}




final class CastleManager {
    
    static let shared = CastleManager()
    private init() {}
    
    private let castleCollection = Firestore.firestore().collection("castles")
    private let continuedCollection = Firestore.firestore().collection("continued_castles")

    enum CastleAccessError: Error { case premiumRequired }

    @MainActor
    func getCastle(castleId: String) async throws -> Castle {
        if let id = Int(castleId), (101...200).contains(id) {
            guard CastlePremiumAccess.shared.isPremium else { throw CastleAccessError.premiumRequired }
            return try await continuedCollection.document(castleId).getDocument(as: Castle.self)
        }
        return try await castleCollection.document(castleId).getDocument(as: Castle.self)
    }

    @MainActor
    func getAllCastles() async throws -> [Castle] {
        let hundred = try await castleCollection.getDocuments(as: Castle.self)
            .filter { $0.isVisibleInApp && $0.effectiveSeries == .hundred }
        guard CastlePremiumAccess.shared.isPremium else { return hundred }
        do {
            let continued = try await continuedCollection.getDocuments(as: Castle.self)
                .filter { $0.isVisibleInApp && $0.effectiveSeries == .continued }
            guard CastlePremiumAccess.shared.isPremium else { return hundred }
            return hundred + continued
        } catch {
            // A failed optional collection must never hide the original castles.
            print("續百名城讀取失敗：\(error.localizedDescription)")
            return hundred
        }
    }
    
    // 可以看影片第13,14學query跟filter
    private func getAllCastlesQuery() async throws -> Query {
        castleCollection
    }
    
}

extension Query {
    
    func getDocuments<T>(as type: T.Type) async throws -> [T] where T : Decodable {
        let snapshot = try await self.getDocuments()
        
        return try snapshot.documents.map({ document in
            try document.data(as: T.self)
        })
    }
}
