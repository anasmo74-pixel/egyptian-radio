import ActivityKit
import Foundation

/// ملف مشترك بين التطبيق وامتداد الـWidget/Live Activity.
/// البيانات تنتقل عبر App Group: group.com.anas.egyptianradio

enum PrayerSharedStore {
    static let appGroupID = "group.com.anas.egyptianradio"
    static let snapshotKey = "prayerWidgetSnapshot"

    static var defaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    static func save(_ snapshot: PrayerWidgetSnapshot) {
        guard let defaults, let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: snapshotKey)
    }

    static func load() -> PrayerWidgetSnapshot? {
        guard let defaults,
              let data = defaults.data(forKey: snapshotKey),
              let snapshot = try? JSONDecoder().decode(PrayerWidgetSnapshot.self, from: data)
        else { return nil }
        return snapshot
    }
}

struct PrayerWidgetSnapshot: Codable {
    var cityName: String?
    var previousName: String?
    var previousDate: Date?
    var nextName: String?
    var nextDate: Date?
    var updatedAt: Date
}

/// أدعية قصيرة تتبدل دوريًا في الـWidget وشاشة القفل.
enum RotatingDuas {
    static let all: [String] = [
        "اللهم إنك عفو تحب العفو فاعف عنا",
        "ربنا آتنا في الدنيا حسنة وفي الآخرة حسنة وقنا عذاب النار",
        "اللهم أعني على ذكرك وشكرك وحسن عبادتك",
        "يا مقلب القلوب ثبت قلبي على دينك",
        "اللهم إني أسألك علمًا نافعًا ورزقًا طيبًا وعملًا متقبلًا",
        "سبحان الله وبحمده، سبحان الله العظيم",
        "لا إله إلا أنت سبحانك إني كنت من الظالمين",
        "اللهم صل وسلم وبارك على نبينا محمد",
        "حسبنا الله ونعم الوكيل",
        "اللهم إني أعوذ بك من الهم والحزن والعجز والكسل",
        "رب اشرح لي صدري ويسر لي أمري",
        "اللهم اجعل القرآن ربيع قلوبنا ونور صدورنا"
    ]

    /// دعاء يتغير كل ساعة.
    static func dua(at date: Date) -> String {
        let hour = Int(date.timeIntervalSince1970 / 3600)
        return all[abs(hour) % all.count]
    }
}

/// مؤقّت الصلاة على شاشة القفل (Live Activity).
@available(iOS 16.1, *)
struct PrayerActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var previousName: String?
        var previousDate: Date?
        var nextName: String
        var nextDate: Date
        var dua: String
    }

    var cityName: String?
}
