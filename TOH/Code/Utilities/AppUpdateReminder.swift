import Foundation

struct AppReleaseVersion: Comparable {
    private let components: [Int]

    init?(_ raw: String) {
        let parts = raw.split(separator: ".", omittingEmptySubsequences: false)
        guard !parts.isEmpty else { return nil }
        var numbers: [Int] = []
        for part in parts {
            guard !part.isEmpty, part.allSatisfy({ $0.isASCII && $0.isNumber }), let number = Int(part) else { return nil }
            numbers.append(number)
        }
        while numbers.count > 1 && numbers.last == 0 { numbers.removeLast() }
        components = numbers
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        for index in 0..<max(lhs.components.count, rhs.components.count) {
            let left = index < lhs.components.count ? lhs.components[index] : 0
            let right = index < rhs.components.count ? rhs.components[index] : 0
            if left != right { return left < right }
        }
        return false
    }
}

struct AppStoreRelease: Codable, Equatable {
    let bundleId: String
    let trackId: Int
    let version: String
    let minimumOsVersion: String?

    var storeURL: URL? {
        guard trackId == AppUpdatePolicy.appID else { return nil }
        return URL(string: "https://apps.apple.com/app/id\(trackId)")
    }
}

struct AppUpdatePolicy {
    static let appID = 6745562346
    static let bundleID = "com.aliaShigeno.TOH"
    static let reminderInterval: TimeInterval = 7 * 24 * 60 * 60
    static let lookupInterval: TimeInterval = 6 * 60 * 60

    static func shouldOffer(_ release: AppStoreRelease, installed: String, system: String,
                            snoozedVersion: String?, snoozedAt: Date?, now: Date) -> Bool {
        guard release.bundleId == bundleID, release.storeURL != nil,
              let latest = AppReleaseVersion(release.version),
              let current = AppReleaseVersion(installed), latest > current else { return false }
        if let minimum = release.minimumOsVersion {
            guard let required = AppReleaseVersion(minimum),
                  let device = AppReleaseVersion(system), device >= required else { return false }
        }
        if let snoozedVersion, AppReleaseVersion(snoozedVersion) == latest,
           let snoozedAt, now.timeIntervalSince(snoozedAt) < reminderInterval { return false }
        return true
    }

    static func countryCode(storefront: String?, fallback: String?) -> String? {
        for raw in [storefront, fallback].compactMap({ $0 }) {
            // StoreKit supplies ISO-3166 alpha-3; Locale canonicalizes it to alpha-2.
            guard let code = Locale(identifier: "en_" + raw).region?.identifier,
                  code.count == 2, code.allSatisfy({ $0.isASCII && $0.isLetter }) else { continue }
            return code.lowercased()
        }
        return nil
    }
}

struct AppStoreLookupResponse: Decodable {
    let results: [AppStoreRelease]
}

struct AppStoreUpdateService {
    var session: URLSession = .shared

    func lookup(country: String) async throws -> AppStoreRelease? {
        var components = URLComponents(string: "https://itunes.apple.com/lookup")!
        components.queryItems = [URLQueryItem(name: "bundleId", value: AppUpdatePolicy.bundleID),
                                URLQueryItem(name: "country", value: country)]
        guard let url = components.url else { throw URLError(.badURL) }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { throw URLError(.badServerResponse) }
        let result = try JSONDecoder().decode(AppStoreLookupResponse.self, from: data)
        return result.results.first { $0.bundleId == AppUpdatePolicy.bundleID && $0.trackId == AppUpdatePolicy.appID }
    }
}

// MARK: - App presentation
import SwiftUI
import StoreKit

@MainActor
final class AppUpdateReminder: ObservableObject {
    @Published private(set) var availableRelease: AppStoreRelease?

    private struct CachedLookup: Codable {
        let country: String
        let fetchedAt: Date
        let release: AppStoreRelease?
    }

    private let defaults = UserDefaults.standard
    private let cacheKey = "TOH.updateReminder.lookup.v1"
    private let snoozeVersionKey = "TOH.updateReminder.snoozedVersion"
    private let snoozeDateKey = "TOH.updateReminder.snoozedAt"
    private var isChecking = false
    private var lastAttempt: Date?

    func check() async {
        let now = Date()
        guard !isChecking, availableRelease == nil,
              lastAttempt.map({ now.timeIntervalSince($0) >= 60 }) ?? true,
              Bundle.main.bundleIdentifier == AppUpdatePolicy.bundleID,
              let installed = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else { return }
        isChecking = true
        lastAttempt = now
        defer { isChecking = false }

        let storefront = await Storefront.current
        guard !Task.isCancelled,
              let country = AppUpdatePolicy.countryCode(storefront: storefront?.countryCode, fallback: Locale.current.region?.identifier) else { return }
        let release: AppStoreRelease?
        if let data = defaults.data(forKey: cacheKey),
           let cached = try? JSONDecoder().decode(CachedLookup.self, from: data),
           cached.country == country, now >= cached.fetchedAt,
           now.timeIntervalSince(cached.fetchedAt) < AppUpdatePolicy.lookupInterval {
            release = cached.release
        } else {
            do {
                release = try await AppStoreUpdateService().lookup(country: country)
                guard !Task.isCancelled else { return }
                let cached = CachedLookup(country: country, fetchedAt: now, release: release)
                if let data = try? JSONEncoder().encode(cached) { defaults.set(data, forKey: cacheKey) }
            } catch {
                // Updating is optional. Network errors must not interrupt normal app use.
                return
            }
        }
        let os = ProcessInfo.processInfo.operatingSystemVersion
        let system = "\(os.majorVersion).\(os.minorVersion).\(os.patchVersion)"
        if let release, AppUpdatePolicy.shouldOffer(release, installed: installed, system: system,
            snoozedVersion: defaults.string(forKey: snoozeVersionKey),
            snoozedAt: defaults.object(forKey: snoozeDateKey) as? Date, now: now) {
            availableRelease = release
        }
    }

    func remindLater() {
        guard let release = availableRelease else { return }
        defaults.set(release.version, forKey: snoozeVersionKey)
        defaults.set(Date(), forKey: snoozeDateKey)
        availableRelease = nil
    }
}

struct AppUpdateReminderModifier: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @StateObject private var reminder = AppUpdateReminder()

    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .top, spacing: 0) {
                if let release = reminder.availableRelease {
                    AppUpdateBanner(version: release.version, onLater: reminder.remindLater) {
                        guard let url = release.storeURL else { return }
                        openURL(url) { accepted in
                            if accepted { reminder.remindLater() }
                        }
                    }
                }
            }
            .task(id: scenePhase) {
                if scenePhase == .active { await reminder.check() }
            }
    }
}

struct AppUpdateBanner: View {
    let version: String
    let onLater: () -> Void
    let onUpdate: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("有新版本 \(version)", systemImage: "arrow.down.circle")
                .font(.subheadline.weight(.semibold))
            Text("更新 TOH，體驗最新功能與修正。")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 16) {
                Button("稍後再說", action: onLater)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Button("立即更新", action: onUpdate)
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.borderedProminent)
                    .tint(Color("MyGreen1"))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(uiColor: .systemBackground))
    }
}
