import SwiftUI
import FirebaseAuth
import GoogleMobileAds
import UserMessagingPlatform

struct RewardedAdFlowError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

@MainActor
final class RewardedAdManager: NSObject, ObservableObject, FullScreenContentDelegate {
    static let shared = RewardedAdManager()
    @Published private(set) var isBusy = false
    @Published private(set) var dailyClaimed = false
    @Published private(set) var dailyPending = false
    @Published private(set) var privacyOptionsRequired = false
    @Published private(set) var phase = ""

    private var ad: RewardedAd?
    private var interstitial: InterstitialAd?
    private var presentingInterstitial = false
    private var completion: CheckedContinuation<Bool, Error>?
    private var earned = false
    private var consentUpdated = false
    private let baseURL = URL(string: "https://asia-east1-theoryofhappiness2024.cloudfunctions.net")!
    private let testUnit = "ca-app-pub-3940256099942544/1712485313"

    var isTesting: Bool {
        #if DEBUG
        return true
        #else
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }
    var isEnabled: Bool {
        isTesting || Bundle.main.object(forInfoDictionaryKey: "TOHRewardedAdsEnabled") as? Bool == true
    }

    private func api(_ name: String, _ data: [String: Any] = [:]) async throws -> [String: Any] {
        guard let user = Auth.auth().currentUser, !user.isAnonymous else {
            throw RewardedAdFlowError(message: "請先登入後再觀看獎勵廣告。")
        }
        let token = try await user.getIDToken()
        var request = URLRequest(url: baseURL.appendingPathComponent(name))
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["data": data])
        let (body, response) = try await URLSession.shared.data(for: request)
        let json = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any] ?? [:]
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              let result = json["result"] as? [String: Any] else {
            let error = json["error"] as? [String: Any]
            throw RewardedAdFlowError(message: error?["message"] as? String ?? "獎勵服務暫時無法使用，請稍後再試。")
        }
        return result
    }

    func refreshConsent() async {
        guard isEnabled, !consentUpdated else { return }
        do { try await updateConsent() } catch { /* Retry when the user opts in to an ad. */ }
    }
    private func updateConsent() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters()) { error in
                if let error { continuation.resume(throwing: error) }
                else { continuation.resume(returning: ()) }
            }
        }
        consentUpdated = true
        privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }
    private func requestConsent() async throws {
        if !consentUpdated {
            do { try await updateConsent() }
            catch { if !ConsentInformation.shared.canRequestAds { throw error } }
        }
        try await ConsentForm.loadAndPresentIfRequired(from: Utilities.shared.topViewController())
        privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        guard ConsentInformation.shared.canRequestAds else {
            throw RewardedAdFlowError(message: "目前無法載入廣告，你可以繼續使用其他功能。")
        }
    }
    func showPrivacyOptions() async {
        do { try await ConsentForm.presentPrivacyOptionsForm(from: Utilities.shared.topViewController()) }
        catch { /* User remains able to use the app. */ }
        privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    func refreshDailyStatus() async {
        guard isEnabled, !isTesting else { return }
        guard let uid = Auth.auth().currentUser?.uid else { return }
        do {
            let result = try await api("rewardedAdDailyStatus")
            guard Auth.auth().currentUser?.uid == uid else { return }
            dailyClaimed = result["claimed"] as? Bool ?? false
            dailyPending = result["pendingSessionId"] as? String != nil
        } catch { /* A status query must not award points or block ordinary shopping. */ }
    }

    func perform(purpose: String, clanId: String? = nil) async throws {
        guard !isBusy else { throw RewardedAdFlowError(message: "廣告處理中，請稍候。") }
        guard isEnabled else { throw RewardedAdFlowError(message: "獎勵廣告尚未開放，請稍後再試。") }
        guard let user = Auth.auth().currentUser, !user.isAnonymous else {
            throw RewardedAdFlowError(message: "請先登入後再觀看獎勵廣告。")
        }
        let uid = user.uid
        isBusy = true
        defer { isBusy = false; phase = ""; ad = nil; interstitial = nil }
        phase = "準備廣告…"
        try await requestConsent()
        await MobileAds.shared.start()

        // Debug and TestFlight builds use demo units and never change real balances or clans.
        if isTesting {
            if purpose == "clanChange" {
                interstitial = try await InterstitialAd.load(with: "ca-app-pub-3940256099942544/4411468910", request: Request())
            } else {
                ad = try await RewardedAd.load(with: testUnit, request: Request())
            }
            let completed = try await present(isInterstitial: purpose == "clanChange")
            throw RewardedAdFlowError(message: completed ? "測試廣告已完成。測試模式不發放正式點數，也不更換家族。" : "廣告未完成，未領取獎勵。")
        }

        let pendingKey = "TOH.rewardedAd.pending.\(uid)"
        if let pending = UserDefaults.standard.dictionary(forKey: pendingKey),
           let sessionId = pending["sessionId"] as? String {
            if pending["purpose"] as? String == purpose && pending["clanId"] as? String == clanId {
                if purpose == "clanChange" {
                    _ = try await api("completeInterstitialClanChange", ["sessionId": sessionId])
                    UserDefaults.standard.removeObject(forKey: pendingKey)
                } else {
                    try await waitForVerification(sessionId: sessionId, uid: uid)
                }
                return
            }
            let status = try await api("rewardedAdStatus", ["sessionId": sessionId])
            if status["status"] as? String == "rewarded" || status["status"] as? String == "cancelled" || status["status"] as? String == "expired" {
                UserDefaults.standard.removeObject(forKey: pendingKey)
            } else {
                throw RewardedAdFlowError(message: "前一次廣告仍在驗證中，請稍後確認。")
            }
        }
        var payload: [String: Any] = ["purpose": purpose]
        if let clanId { payload["clanId"] = clanId }
        let ticket = try await api("prepareRewardedAd", payload)
        guard let sessionId = ticket["sessionId"] as? String, let unit = ticket["adUnitId"] as? String else {
            throw RewardedAdFlowError(message: "獎勵服務回應不完整，請稍後再試。")
        }
        var completed = false
        do {
            if purpose == "clanChange" {
                interstitial = try await InterstitialAd.load(with: unit, request: Request())
            } else {
                ad = try await RewardedAd.load(with: unit, request: Request())
                let options = ServerSideVerificationOptions()
                options.userIdentifier = uid
                options.customRewardText = sessionId
                ad?.serverSideVerificationOptions = options
            }
            completed = try await present(isInterstitial: purpose == "clanChange")
            guard completed else { throw RewardedAdFlowError(message: "廣告未完成，未領取獎勵。") }
            var pending = ["sessionId": sessionId, "purpose": purpose]
            if let clanId { pending["clanId"] = clanId }
            UserDefaults.standard.set(pending, forKey: pendingKey)
            if purpose == "clanChange" {
                phase = "儲存家族中…"
                _ = try await api("completeInterstitialClanChange", ["sessionId": sessionId])
                UserDefaults.standard.removeObject(forKey: pendingKey)
            } else {
                try await waitForVerification(sessionId: sessionId, uid: uid)
            }
        } catch {
            if !completed { _ = try? await api("cancelRewardedAd", ["sessionId": sessionId]) }
            await refreshDailyStatus()
            throw error
        }
    }

    private func waitForVerification(sessionId: String, uid: String) async throws {
        phase = "獎勵驗證中…"
        for delay in [0, 1, 2, 3, 5, 8, 10, 15] {
            if delay > 0 { try await Task.sleep(for: .seconds(delay)) }
            let result = try await api("rewardedAdStatus", ["sessionId": sessionId])
            guard Auth.auth().currentUser?.uid == uid else { throw RewardedAdFlowError(message: "登入帳號已變更，請重新開啟頁面確認。") }
            if result["status"] as? String == "rewarded" {
                UserDefaults.standard.removeObject(forKey: "TOH.rewardedAd.pending.\(uid)")
                await refreshDailyStatus()
                return
            }
            if result["status"] as? String == "cancelled" || result["status"] as? String == "expired" {
                UserDefaults.standard.removeObject(forKey: "TOH.rewardedAd.pending.\(uid)")
                throw RewardedAdFlowError(message: "這次廣告未完成，請重新嘗試。")
            }
        }
        throw RewardedAdFlowError(message: "廣告已完成，獎勵仍在驗證中。請稍後返回頁面確認，不需要再看一次。")
    }

    private func present(isInterstitial: Bool) async throws -> Bool {
        guard let controller = Utilities.shared.topViewController(),
              isInterstitial ? interstitial != nil : ad != nil else {
            throw RewardedAdFlowError(message: "暫時無法播放廣告，請稍後再試。")
        }
        earned = false
        presentingInterstitial = isInterstitial
        phase = "觀看廣告中…"
        return try await withCheckedThrowingContinuation { continuation in
            completion = continuation
            if isInterstitial {
                interstitial?.fullScreenContentDelegate = self
                interstitial?.present(from: controller)
            } else {
                ad?.fullScreenContentDelegate = self
                ad?.present(from: controller) { [weak self] in self?.earned = true }
            }
        }
    }
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        completion?.resume(returning: presentingInterstitial || earned); completion = nil
    }
    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        completion?.resume(throwing: error); completion = nil
    }
}

struct DailyRewardAdCard: View {
    let onBalanceChanged: () async -> Void
    @ObservedObject private var ads = RewardedAdManager.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var message: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("每日廣告獎勵", systemImage: "play.rectangle")
                .font(.headline)
            Text("完成觀看一次廣告可獲得 1 點，每天限領一次，台灣時間午夜重置。")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button {
                Task {
                    do {
                        try await ads.perform(purpose: "dailyPoint")
                        message = "已獲得 1 點！"
                        await onBalanceChanged()
                    } catch { message = error.localizedDescription }
                }
            } label: {
                HStack {
                    if ads.isBusy { ProgressView() }
                    Text(ads.isBusy ? ads.phase : ads.dailyClaimed ? "今日已領取" : ads.dailyPending ? "獎勵驗證中" : "觀看廣告，領取 1 點")
                        .font(.subheadline.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color("MyGreen1"))
            .disabled(ads.isBusy || ads.dailyClaimed || ads.dailyPending || !ads.isEnabled)
            if !ads.isEnabled {
                Text("獎勵廣告尚未開放。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            RewardedAdPrivacyButton()
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        .task(id: scenePhase) {
            if scenePhase == .active {
                await ads.refreshDailyStatus()
                await onBalanceChanged()
            }
        }
        .alert("每日廣告獎勵", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("知道了", role: .cancel) {}
        } message: { Text(message ?? "") }
    }
}

struct RewardedAdPrivacyButton: View {
    @ObservedObject private var ads = RewardedAdManager.shared
    var body: some View {
        if ads.privacyOptionsRequired {
            Button("廣告隱私選項") { Task { await ads.showPrivacyOptions() } }
                .font(.caption)
                .disabled(ads.isBusy)
        }
    }
}
