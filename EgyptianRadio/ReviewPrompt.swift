import StoreKit
import UIKit

/// طلب تقييم داخل التطبيق نفسه بـ SKStoreReviewController،
/// من غير نقل المستخدم إلى المتجر.
/// ملاحظة: آبل تتحكم في ظهور النافذة فعليًا (بحد أقصى 3 مرات في السنة
/// لكل مستخدم)، فقد لا تظهر رغم استدعائها.
enum ReviewPrompt {
    private static let launchCountKey = "appLaunchCount"
    private static let lastRequestKey = "lastReviewRequestDate"
    private static let lastVersionKey = "lastReviewRequestVersion"

    /// يُستدعى عند فتح التطبيق؛ يطلب التقييم بعد استخدامات متكررة فقط:
    /// من الفتحة الخامسة، ومرة واحدة لكل إصدار، وبفاصل 90 يومًا على الأقل.
    @MainActor
    static func registerLaunchAndMaybeRequest() {
        let defaults = UserDefaults.standard
        let launches = defaults.integer(forKey: launchCountKey) + 1
        defaults.set(launches, forKey: launchCountKey)

        guard launches >= 5 else { return }

        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        guard defaults.string(forKey: lastVersionKey) != version else { return }

        if let last = defaults.object(forKey: lastRequestKey) as? Date,
           Date().timeIntervalSince(last) < 90 * 24 * 3600 {
            return
        }

        // تأخير بسيط حتى لا تظهر النافذة لحظة الفتح.
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            Task { @MainActor in
                requestNow()
                defaults.set(Date(), forKey: lastRequestKey)
                defaults.set(version, forKey: lastVersionKey)
            }
        }
    }

    /// طلب فوري (لزر «قيّم التطبيق» اليدوي).
    @MainActor
    static func requestNow() {
        guard let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
        else { return }
        AppStore.requestReview(in: scene)
    }
}
