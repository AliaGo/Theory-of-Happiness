//
//  DeveloperRamenImportView.swift
//  TOH
//
//  Debug-only tool for importing Japanese ramen data into Firestore.
//

#if DEBUG
import SwiftUI
import FirebaseFirestore

@MainActor
final class DeveloperRamenImportViewModel: ObservableObject {
    @Published private(set) var completedCount = 0
    @Published private(set) var totalCount = 0
    @Published private(set) var geocodedCount = 0
    @Published private(set) var skippedGeocodingCount = 0
    @Published private(set) var failures: [String] = []
    @Published private(set) var currentName = "準備中"
    @Published private(set) var isImporting = false

    // An explicit isolated target is required; this developer tool never writes ramens.
    private var targetCollectionName: String {
        ProcessInfo.processInfo.environment["TOH_RAMEN_COLLECTION"] ?? ""
    }
    private var ramenCollection: CollectionReference {
        Firestore.firestore().collection(targetCollectionName)
    }

    func importRamenData() {
        guard !isImporting else { return }

        Task {
            isImporting = true
            defer { isImporting = false }

            do {
                guard targetCollectionName.hasPrefix("ramens_test_") else {
                    currentName = "請先指定 ramens_test_ 開頭的測試集合"
                    return
                }
                _ = try AuthenticationManager.shared.getAuthenticatedUser()
                let sourceRamens = try loadSourceRamens()
                totalCount = sourceRamens.count
                completedCount = 0
                geocodedCount = 0
                skippedGeocodingCount = 0
                failures = []

                for ramen in sourceRamens {
                    currentName = ramen.name
                    try await importRamen(ramen)
                    completedCount += 1
                }

                currentName = failures.isEmpty ? "同步完成" : "同步完成，請檢查未找到座標的店家"
            } catch {
                failures.append("匯入未開始：\(error.localizedDescription)")
                currentName = "匯入失敗"
            }
        }
    }

    private func importRamen(_ ramen: SourceRamen) async throws {
        let document = ramenCollection.document(String(ramen.id))
        let existingData = try await document.getDocument().data()
        let existingLatitude = existingData?["latitude"] as? Double
        let existingLongitude = existingData?["longitude"] as? Double

        var data = ramen.data
        // Keep live flags/curated coordinates when updating an existing restaurant.
        for key in ["isFavorite", "isFeatured"] where existingData?[key] != nil {
            data.removeValue(forKey: key)
        }
        let sourceLatitude = data["latitude"] as? Double
        let sourceLongitude = data["longitude"] as? Double
        // JSON 沒有座標時絕不以空值覆蓋 Firestore 已存在的有效座標。
        data.removeValue(forKey: "latitude")
        data.removeValue(forKey: "longitude")

        // Preserve existing valid coordinates; use the source only for new/missing locations.
        if let existingLatitude, let existingLongitude {
            data["latitude"] = existingLatitude
            data["longitude"] = existingLongitude
            skippedGeocodingCount += 1
        } else if let sourceLatitude, let sourceLongitude {
            data["latitude"] = sourceLatitude
            data["longitude"] = sourceLongitude
            data["coordinatesUpdatedAt"] = FieldValue.serverTimestamp()
            data.removeValue(forKey: "geocodingNeedsReview")
            skippedGeocodingCount += 1
        } else if let coordinate = try await geocode(address: ramen.address) {
            data["latitude"] = coordinate.latitude
            data["longitude"] = coordinate.longitude
            data["coordinatesUpdatedAt"] = FieldValue.serverTimestamp()
            data.removeValue(forKey: "geocodingNeedsReview")
            geocodedCount += 1
        } else {
            // 仍同步店家其餘欄位，並讓下次執行可再次嘗試此筆。
            data["geocodingNeedsReview"] = true
            failures.append("\(ramen.name)：\(ramen.address)")
        }

        try await document.setData(data, merge: true)

        // 依序請求，降低官方地址服務被短時間大量呼叫的風險。
        try await Task.sleep(for: .milliseconds(650))
    }

    private func geocode(address: String) async throws -> (latitude: Double, longitude: Double)? {
        let candidates = [address, simplifiedAddress(from: address)]
            .filter { !$0.isEmpty }
            .removingDuplicates()

        for candidate in candidates {
            var components = URLComponents(
                string: "https://msearch.gsi.go.jp/address-search/AddressSearch"
            )!
            components.queryItems = [URLQueryItem(name: "q", value: candidate)]

            let (data, response) = try await URLSession.shared.data(from: components.url!)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                continue
            }

            let results = try JSONDecoder().decode([GSIAddressResult].self, from: data)
            if let coordinates = results.first?.geometry.coordinates,
               coordinates.count >= 2 {
                // GeoJSON 的順序固定為 longitude、latitude。
                return (latitude: coordinates[1], longitude: coordinates[0])
            }
        }
        return nil
    }

    private func simplifiedAddress(from address: String) -> String {
        address
            .split(whereSeparator: { $0 == " " || $0 == "　" })
            .first
            .map(String.init) ?? address
    }

    private func loadSourceRamens() throws -> [SourceRamen] {
        guard let url = Bundle.main.url(forResource: "ramenData", withExtension: "json") else {
            throw ImportError.sourceFileMissing
        }

        let rawData = try Data(contentsOf: url)
        guard let rawRamens = try JSONSerialization.jsonObject(with: rawData) as? [[String: Any]] else {
            throw ImportError.invalidSourceFile
        }

        return try rawRamens.map(SourceRamen.init)
    }
}

private struct SourceRamen {
    let id: Int
    let name: String
    let address: String
    let data: [String: Any]

    init(data: [String: Any]) throws {
        guard let id = data["id"] as? Int,
              let name = data["name"] as? String,
              let address = data["address"] as? String else {
            throw ImportError.invalidSourceFile
        }
        self.id = id
        self.name = name
        self.address = address
        self.data = data
    }
}

private struct GSIAddressResult: Decodable {
    let geometry: Geometry

    struct Geometry: Decodable {
        let coordinates: [Double]
    }
}

private enum ImportError: LocalizedError {
    case sourceFileMissing
    case invalidSourceFile

    var errorDescription: String? {
        switch self {
        case .sourceFileMissing:
            "找不到 ramenData.json，請確認它已加入 App target。"
        case .invalidSourceFile:
            "ramenData.json 的格式不正確，需包含 id、name、address。"
        }
    }
}

private extension Array where Element == String {
    func removingDuplicates() -> [String] {
        reduce(into: []) { result, value in
            if !result.contains(value) { result.append(value) }
        }
    }
}

struct DeveloperRamenImportView: View {
    @StateObject private var viewModel = DeveloperRamenImportViewModel()

    var body: some View {
        List {
            Section("資料來源") {
                Text("ramenData.json → 指定的 ramens_test_ 測試集合")
                Text("先設定 TOH_RAMEN_COLLECTION；既有收藏、精選與座標會保留。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("進度") {
                ProgressView(value: Double(viewModel.completedCount), total: Double(max(viewModel.totalCount, 1)))
                LabeledContent("目前店家", value: viewModel.currentName)
                LabeledContent("完成", value: "\(viewModel.completedCount) / \(viewModel.totalCount)")
                LabeledContent("本次新補座標", value: "\(viewModel.geocodedCount)")
                LabeledContent("沿用／手動校正座標", value: "\(viewModel.skippedGeocodingCount)")
            }

            if !viewModel.failures.isEmpty {
                Section("需人工確認（\(viewModel.failures.count)）") {
                    ForEach(viewModel.failures, id: \.self) { failure in
                        Text(failure)
                            .font(.footnote)
                    }
                }
            }

            Section {
                Button(viewModel.isImporting ? "同步中…" : "補齊座標並同步 Firestore") {
                    viewModel.importRamenData()
                }
                .disabled(viewModel.isImporting)
            } footer: {
                Text("僅允許寫入 ramens_test_ 開頭的測試集合，避免誤改正式資料。請使用有權限的開發帳號登入。")
            }
        }
        .navigationTitle("拉麵資料匯入工具")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        DeveloperRamenImportView()
    }
}
#endif
