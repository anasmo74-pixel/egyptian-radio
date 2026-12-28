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
    /// مواقيت اليوم كاملة (الفجر..العشاء مع الشروق) لويدجت المواقيت الكبير.
    var todayTimes: [PrayerTimeEntry]?
    var updatedAt: Date
}

struct PrayerTimeEntry: Codable, Hashable {
    var name: String
    var date: Date
}

/// أدعية قصيرة تتبدل دوريًا في الـWidget وشاشة القفل.
enum RotatingDuas {
    static let all: [String] = [
        "رب اجعلني من الشاكرين",
        "رب زدني إيمانًا",
        "اللهم إنك عفو تحب العفو فاعف عنا",
        "ربنا تقبل منا إنك أنت السميع العليم",
        "اللهم اهدني وسددني",
        "يا حي يا قيوم برحمتك أستغيث",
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

/// آيات قصيرة لويدجت «آية اليوم» (تتبدل يوميًا).
enum RotatingAyahs {
    static let all: [(text: String, reference: String)] = [
        ("أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ", "الرعد · 28"),
        ("إِنَّ اللَّهَ مَعَ الصَّابِرِينَ", "البقرة · 153"),
        ("وَقُل رَّبِّ زِدْنِي عِلْمًا", "طه · 114"),
        ("فَإِنَّ مَعَ الْعُسْرِ يُسْرًا", "الشرح · 5"),
        ("وَمَن يَتَّقِ اللَّهَ يَجْعَل لَّهُ مَخْرَجًا", "الطلاق · 2"),
        ("إِنَّ رَحْمَتَ اللَّهِ قَرِيبٌ مِّنَ الْمُحْسِنِينَ", "الأعراف · 56"),
        ("وَهُوَ مَعَكُمْ أَيْنَ مَا كُنتُمْ", "الحديد · 4"),
        ("رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً", "البقرة · 201"),
        ("لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا", "البقرة · 286"),
        ("وَقَالَ رَبُّكُمُ ادْعُونِي أَسْتَجِبْ لَكُمْ", "غافر · 60"),
        ("إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ", "الأحزاب · 56"),
        ("حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ", "آل عمران · 173"),
        ("وَمَا تَوْفِيقِي إِلَّا بِاللَّهِ", "هود · 88"),
        ("إِنَّمَا يُوَفَّى الصَّابِرُونَ أَجْرَهُم بِغَيْرِ حِسَابٍ", "الزمر · 10")
    ]

    static func ayah(at date: Date) -> (text: String, reference: String) {
        let day = Int(date.timeIntervalSince1970 / 86400)
        return all[abs(day) % all.count]
    }
}

/// أذكار قصيرة لويدجت الذكر (تتبدل كل ساعة).
enum RotatingDhikr {
    static let all: [String] = [
        "سبحان الله وبحمده",
        "الحمد لله",
        "الله أكبر",
        "لا إله إلا الله",
        "أستغفر الله العظيم",
        "اللهم صل على محمد",
        "سبحان الله العظيم",
        "لا حول ولا قوة إلا بالله",
        "رضيت بالله ربًا",
        "حسبي الله لا إله إلا هو"
    ]

    static func dhikr(at date: Date) -> String {
        let hour = Int(date.timeIntervalSince1970 / 3600)
        return all[abs(hour) % all.count]
    }

    /// عنوان الأذكار بحسب الوقت: صباحًا قبل الظهر، ومساءً بعده.
    static func periodTitle(at date: Date) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        return (hour >= 4 && hour < 12) ? "أذكار الصباح" : "أذكار المساء"
    }
}

/// التاريخ الهجري وعدّاد رمضان (يُحسب داخل الويدجت دون بيانات من التطبيق).
enum HijriHelper {
    static func hijriText(at date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .islamicUmmAlQura)
        formatter.locale = Locale(identifier: "ar")
        formatter.dateFormat = "d MMMM yyyy"
        return formatter.string(from: date) + " هـ"
    }

    static func daysToRamadan(from now: Date) -> Int? {
        let calendar = Calendar(identifier: .islamicUmmAlQura)
        let year = calendar.component(.year, from: now)
        for y in [year, year + 1] {
            var components = DateComponents()
            components.year = y
            components.month = 9
            components.day = 1
            if let ramadan = calendar.date(from: components),
               Calendar.current.startOfDay(for: ramadan) >= Calendar.current.startOfDay(for: now) {
                return Calendar.current.dateComponents(
                    [.day],
                    from: Calendar.current.startOfDay(for: now),
                    to: Calendar.current.startOfDay(for: ramadan)
                ).day
            }
        }
        return nil
    }
}
