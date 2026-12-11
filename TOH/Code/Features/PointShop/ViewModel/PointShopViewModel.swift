//
//  PointShopViewModel.swift
//  TOH
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

enum ShopItemType: String, CaseIterable, Identifiable, Codable {
    case title
    case kamonFrame
    case journalCover
    case mapPin

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .title: "稱號"
        case .kamonFrame: "家紋外框"
        case .journalCover: "攻城簿"
        case .mapPin: "地圖標記"
        }
    }

    var iconName: String {
        switch self {
        case .title: "textformat.size"
        case .kamonFrame: "seal"
        case .journalCover: "book.closed"
        case .mapPin: "mappin.and.ellipse"
        }
    }
}

struct ShopItem: Identifiable, Hashable {
    let id: String
    let name: String
    let description: String
    let cost: Int
    let type: ShopItemType
    let assetName: String?
    let isLimited: Bool
    let isAvailable: Bool

    init(
        id: String,
        name: String,
        description: String,
        cost: Int,
        type: ShopItemType,
        assetName: String? = nil,
        isLimited: Bool = false,
        isAvailable: Bool = true
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.cost = cost
        self.type = type
        self.assetName = assetName
        self.isLimited = isLimited
        self.isAvailable = isAvailable
    }

    init?(document: QueryDocumentSnapshot) {
        let data = document.data()
        guard let name = data["name"] as? String,
              let description = data["description"] as? String,
              let cost = data["cost"] as? Int,
              let typeRawValue = data["type"] as? String,
              let type = ShopItemType(rawValue: typeRawValue) else {
            return nil
        }

        self.init(
            id: document.documentID,
            name: name,
            description: description,
            cost: cost,
            type: type,
            assetName: data["assetName"] as? String,
            isLimited: data["isLimited"] as? Bool ?? false,
            isAvailable: data["isAvailable"] as? Bool ?? true
        )
    }
}

enum ShopCatalog {
    static let launchItems: [ShopItem] = [
        ShopItem(id: "title_tenka_fubu", name: "天下布武中", description: "將征途寫進自己的名號。", cost: 20, type: .title),
        ShopItem(id: "title_one_country_one_castle", name: "一國一城之主", description: "每一座城，都是新的領地。", cost: 20, type: .title),
        ShopItem(id: "title_castle_ronin", name: "城郭浪人", description: "循著石垣與天守踏上旅途。", cost: 20, type: .title),
        ShopItem(id: "title_honmaru_guard", name: "本丸守護者", description: "守護最想珍藏的城。", cost: 20, type: .title),
        ShopItem(id: "title_ouu_expedition", name: "奧州攻略隊", description: "向北方名城前進。", cost: 20, type: .title),
        ShopItem(id: "title_meijo_conqueror", name: "名城踏破者", description: "百名城征途的見證。", cost: 20, type: .title),
        ShopItem(id: "title_castle_town_traveler", name: "城下町旅人", description: "在城下町收集日常風景。", cost: 20, type: .title),
        ShopItem(id: "title_ramen_warrior", name: "麵道武者", description: "以一碗熱湯補給旅途。", cost: 20, type: .title),
        ShopItem(id: "title_seal_collector", name: "朱印蒐集家", description: "每一枚印章，都是攻城證明。", cost: 20, type: .title),
        ShopItem(id: "title_daimyo_apprentice", name: "戰國見習大名", description: "以第一座城為起點。", cost: 20, type: .title),

        ShopItem(id: "frame_gold_kamon", name: "金紋家紋外框", description: "黑金漆藝與家紋，襯托主君的威儀。", cost: 50, type: .kamonFrame, assetName: "shop_frame_gold"),
        ShopItem(id: "frame_ink_seal", name: "朱印墨繪外框", description: "墨色與朱印交織的旅人印記。", cost: 50, type: .kamonFrame, assetName: "shop_frame_ink"),
        ShopItem(id: "frame_kabuto", name: "甲冑家紋外框", description: "鍛鐵甲冑，為勇者而設。", cost: 50, type: .kamonFrame, assetName: "shop_frame_kabuto"),

        ShopItem(id: "cover_black_gold", name: "黑金名城錄", description: "以黑漆與金箔收藏每一場攻城。", cost: 60, type: .journalCover, assetName: "shop_cover_castle"),
        ShopItem(id: "cover_red_seal", name: "朱印攻城帖", description: "和紙、朱印與攻略路線。", cost: 60, type: .journalCover, assetName: "shop_cover_seal"),
        ShopItem(id: "cover_moon_field", name: "月下軍記", description: "靛藍山岳間的夜行戰記。", cost: 60, type: .journalCover, assetName: "shop_cover_moon"),

        ShopItem(id: "pin_war_banner", name: "軍旗收藏標記", description: "讓收藏城堡插上你的軍旗。", cost: 70, type: .mapPin, assetName: "shop_pin_banner"),
        ShopItem(id: "pin_kabuto", name: "武士頭盔標記", description: "以兜盔標記下一座要攻下的城。", cost: 70, type: .mapPin, assetName: "shop_pin_kabuto"),
        ShopItem(id: "pin_shuriken", name: "手裡劍標記", description: "輕巧迅捷的忍者風格圖釘。", cost: 70, type: .mapPin, assetName: "shop_pin_shuriken")
    ]

    static func item(id: String?) -> ShopItem? {
        guard let id else { return nil }
        return launchItems.first { $0.id == id }
    }
}

@MainActor
final class PointShopViewModel: ObservableObject {
    @Published private(set) var items: [ShopItem] = ShopCatalog.launchItems
    @Published var selectedType: ShopItemType = .title
    @Published private(set) var userPoints = 0
    @Published private(set) var ownedItemIDs = Set<String>()
    @Published private(set) var equippedItemIDs = [ShopItemType: String]()
    @Published var alertMessage: String?
    @Published private(set) var alertTitle = "商店提示"
    @Published private(set) var isPurchasing = false

    private let db = Firestore.firestore()

    var filteredItems: [ShopItem] {
        items.filter { $0.type == selectedType && $0.isAvailable }
    }

    func loadShop() async {
        guard let userId = Auth.auth().currentUser?.uid else { return }

        do {
            let userDocument = try await db.collection("users").document(userId).getDocument()
            userPoints = userDocument.data()?["points"] as? Int ?? 0
            let userData = userDocument.data() ?? [:]
            equippedItemIDs = [
                .title: userData["equipped_title"] as? String,
                .kamonFrame: userData["equipped_kamon_frame"] as? String,
                .journalCover: userData["equipped_journal_cover"] as? String,
                .mapPin: userData["equipped_map_pin"] as? String
            ].compactMapValues { $0 }

            let ownedSnapshot = try await db.collection("users").document(userId).collection("owned_cosmetics").getDocuments()
            ownedItemIDs = Set(ownedSnapshot.documents.map(\.documentID))

            let remoteSnapshot = try await db.collection("products").getDocuments()
            let remoteItems = remoteSnapshot.documents.compactMap(ShopItem.init(document:))
            if !remoteItems.isEmpty {
                let remoteByID = Dictionary(uniqueKeysWithValues: remoteItems.map { ($0.id, $0) })
                items = ShopCatalog.launchItems.map { remoteByID[$0.id] ?? $0 }
            }
        } catch {
            // 沒有網路或還未建立 products 時，仍保留內建首發目錄。
            print("❌ 點數商店讀取失敗：\(error)")
        }
    }

    func purchase(_ item: ShopItem) async {
        guard !isPurchasing else { return }
        alertTitle = "無法兌換"
        guard let userId = Auth.auth().currentUser?.uid else {
            alertMessage = "請先登入後再兌換。"
            return
        }
        guard !ownedItemIDs.contains(item.id) else {
            alertMessage = "這項裝備已在你的收藏中。"
            return
        }
        guard userPoints >= item.cost else {
            alertMessage = "點數不足，再完成幾次探索吧！"
            return
        }

        isPurchasing = true
        defer { isPurchasing = false }
        let userRef = db.collection("users").document(userId)
        let ownedRef = userRef.collection("owned_cosmetics").document(item.id)
        let productRef = db.collection("products").document(item.id)

        do {
            let remainingPoints: Int = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Int, Error>) in
                db.runTransaction({ transaction, errorPointer in
                    do {
                        let productDocument = try transaction.getDocument(productRef)
                        guard let product = productDocument.data(),
                              let cost = product["cost"] as? Int,
                              cost >= 0,
                              cost == item.cost,
                              product["type"] as? String == item.type.rawValue,
                              product["isAvailable"] as? Bool ?? true else {
                            errorPointer?.pointee = NSError(domain: "TOHShop", code: 3, userInfo: [NSLocalizedDescriptionKey: "商品資訊已變更或尚未上架，請重新開啟商店。"])
                            return nil
                        }
                        let userDocument = try transaction.getDocument(userRef)
                        let points = userDocument.data()?["points"] as? Int ?? 0
                        let ownershipDocument = try transaction.getDocument(ownedRef)

                        guard !ownershipDocument.exists else {
                            errorPointer?.pointee = NSError(domain: "TOHShop", code: 1, userInfo: [NSLocalizedDescriptionKey: "這項裝備已兌換。"])
                            return nil
                        }
                        guard points >= cost else {
                            errorPointer?.pointee = NSError(domain: "TOHShop", code: 2, userInfo: [NSLocalizedDescriptionKey: "點數不足。"])
                            return nil
                        }

                        transaction.updateData(["points": points - cost], forDocument: userRef)
                        transaction.setData([
                            "productId": item.id,
                            "type": item.type.rawValue,
                            "assetName": product["assetName"] as? String ?? "",
                            "purchasedAt": FieldValue.serverTimestamp(),
                            "isEquipped": false
                        ], forDocument: ownedRef)
                        return points - cost
                    } catch {
                        errorPointer?.pointee = error as NSError
                        return nil
                    }
                }, completion: { result, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else if let points = result as? Int {
                        continuation.resume(returning: points)
                    } else {
                        continuation.resume(throwing: NSError(domain: "TOHShop", code: 4, userInfo: [NSLocalizedDescriptionKey: "無法確認兌換結果，請重新開啟商店確認。"]))
                    }
                })
            }

            userPoints = remainingPoints
            ownedItemIDs.insert(item.id)
            alertTitle = "戰利品入手"
            alertMessage = "獲得「\(item.name)」！可在個人檔案的裝備頁套用。"
        } catch {
            let firestoreError = error as NSError
            if firestoreError.domain == FirestoreErrorDomain,
               firestoreError.code == FirestoreErrorCode.permissionDenied.rawValue {
                alertMessage = "商店權限尚未開通，兌換未完成，點數未扣除。請稍後再試。"
            } else {
                alertMessage = "兌換未完成：\(error.localizedDescription)"
            }
        }
    }

    func ownedItems(for type: ShopItemType) -> [ShopItem] {
        items.filter { $0.type == type && ownedItemIDs.contains($0.id) }
    }

    func equippedItemID(for type: ShopItemType) -> String? {
        equippedItemIDs[type]
    }

    func equip(_ item: ShopItem?) async {
        guard !isPurchasing else { return }
        alertTitle = "裝備提示"
        guard let userId = Auth.auth().currentUser?.uid else {
            alertMessage = "請先登入後再管理裝備。"
            return
        }

        let type: ShopItemType
        if let item {
            guard ownedItemIDs.contains(item.id) else {
                alertMessage = "請先到點數商店兌換這項裝備。"
                return
            }
            type = item.type
        } else {
            return
        }

        isPurchasing = true
        let userRef = db.collection("users").document(userId)
        let ownedItemsOfType = ownedItems(for: type)
        let equippedField: String
        switch type {
        case .title: equippedField = "equipped_title"
        case .kamonFrame: equippedField = "equipped_kamon_frame"
        case .journalCover: equippedField = "equipped_journal_cover"
        case .mapPin: equippedField = "equipped_map_pin"
        }

        let batch = db.batch()
        for ownedItem in ownedItemsOfType {
            let ref = userRef.collection("owned_cosmetics").document(ownedItem.id)
            batch.setData(["isEquipped": ownedItem.id == item?.id], forDocument: ref, merge: true)
        }
        batch.setData([equippedField: item?.id ?? FieldValue.delete()], forDocument: userRef, merge: true)

        do {
            try await batch.commit()
            if let item {
                equippedItemIDs[type] = item.id
                alertMessage = "已套用「\(item.name)」。"
            }
        } catch {
            alertMessage = "套用裝備失敗：\(error.localizedDescription)"
        }
        isPurchasing = false
    }
}
