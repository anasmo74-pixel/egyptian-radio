import Foundation

struct Station: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let category: String
    let streamURL: URL
    let symbol: String

    /// بث فيديو مباشر داخل التطبيق (قناتا القرآن والسنة HLS).
    /// نفس رابط الصوت؛ المشغّل يعرض الصورة والصوت معًا.
    var videoURL: URL? {
        switch id {
        case "makkah-live", "madinah-live":
            return streamURL
        default:
            return nil
        }
    }

    /// صورة عالية الجودة (1200×1200) لبطاقة التشغيل على شاشة القفل.
    var artworkName: String {
        switch id {
        case "quran-cairo":
            return "ArtworkQuranRadio"
        case "makkah-live":
            return "ArtworkMakkah"
        case "madinah-live":
            return "ArtworkMadinah"
        default:
            return "ArtworkReciters"
        }
    }

    // كل المحطات قرآن كريم أو برامج دينية فقط، بلا أغاني.
    // تم التحقق من كل رابط: نهاية HTTPS وحالة 200 وصوت فعلي.
    static let all: [Station] = [
        Station(id: "quran-cairo",
                name: "إذاعة القرآن الكريم",
                subtitle: "من القاهرة · 98.2 FM",
                category: "بث مباشر",
                streamURL: URL(string: "https://radio.xecod.com/station/quran-cairo")!,
                symbol: "moon.stars.fill"),
        Station(id: "makkah-live",
                name: "بث الحرم المكي",
                subtitle: "قناة القرآن الكريم · مكة المكرمة مباشرة",
                category: "بث مباشر",
                streamURL: URL(string: "https://win.holol.com/live/quran/playlist.m3u8")!,
                symbol: "building.columns.fill"),
        Station(id: "madinah-live",
                name: "بث المسجد النبوي",
                subtitle: "قناة السنة النبوية · المدينة المنورة مباشرة",
                category: "بث مباشر",
                streamURL: URL(string: "https://win.holol.com/live/sunnah/playlist.m3u8")!,
                symbol: "building.columns.fill"),
        Station(id: "tarateel",
                name: "تراتيل قصيرة متميزة",
                subtitle: "أشهر المشايخ بأشهر مقاطعهم القصيرة",
                category: "بث مباشر",
                streamURL: URL(string: "https://backup.qurango.net/radio/tarateel")!,
                symbol: "sparkles"),
        Station(id: "mustafa-ismail",
                name: "إذاعة مصطفى إسماعيل",
                subtitle: "تلاوات الشيخ مصطفى إسماعيل",
                category: "إذاعات القراء",
                streamURL: URL(string: "https://qurango.net/radio/mustafa_ismail")!,
                symbol: "book.fill"),
        Station(id: "hussary",
                name: "إذاعة الحصري",
                subtitle: "المصحف المرتل · محمود خليل الحصري",
                category: "إذاعات القراء",
                streamURL: URL(string: "https://qurango.net/radio/mahmoud_khalil_alhussary")!,
                symbol: "book.fill"),
        Station(id: "minshawi",
                name: "إذاعة المنشاوي",
                subtitle: "تلاوات الشيخ محمد صديق المنشاوي",
                category: "إذاعات القراء",
                streamURL: URL(string: "https://radio.xecod.com/station/alminshawi")!,
                symbol: "book.fill"),
        Station(id: "abdulbasit",
                name: "إذاعة عبد الباسط",
                subtitle: "تلاوات الشيخ عبد الباسط عبد الصمد",
                category: "إذاعات القراء",
                streamURL: URL(string: "https://radio.xecod.com/station/abdulbasit")!,
                symbol: "book.fill"),
        Station(id: "alafasy",
                name: "إذاعة مشاري العفاسي",
                subtitle: "تلاوات الشيخ مشاري راشد العفاسي",
                category: "إذاعات القراء",
                streamURL: URL(string: "https://qurango.net/radio/mishary_alafasi")!,
                symbol: "book.fill"),
        Station(id: "maher",
                name: "إذاعة ماهر المعيقلي",
                subtitle: "تلاوات الشيخ ماهر المعيقلي",
                category: "إذاعات القراء",
                streamURL: URL(string: "https://backup.qurango.net/radio/maher")!,
                symbol: "book.fill"),
        Station(id: "sudais",
                name: "إذاعة عبد الرحمن السديس",
                subtitle: "تلاوات الشيخ عبد الرحمن السديس",
                category: "إذاعات القراء",
                streamURL: URL(string: "https://backup.qurango.net/radio/abdulrahman_alsudaes")!,
                symbol: "book.fill"),
        Station(id: "shuraim",
                name: "إذاعة سعود الشريم",
                subtitle: "تلاوات الشيخ سعود الشريم",
                category: "إذاعات القراء",
                streamURL: URL(string: "https://qurango.net/radio/saud_alshuraim")!,
                symbol: "book.fill"),
        Station(id: "dosari",
                name: "إذاعة ياسر الدوسري",
                subtitle: "تلاوات الشيخ ياسر الدوسري",
                category: "إذاعات القراء",
                streamURL: URL(string: "https://qurango.net/radio/yasser_aldosari")!,
                symbol: "book.fill"),
        Station(id: "ghamdi",
                name: "إذاعة سعد الغامدي",
                subtitle: "تلاوات الشيخ سعد الغامدي",
                category: "إذاعات القراء",
                streamURL: URL(string: "https://backup.qurango.net/radio/saad_alghamdi")!,
                symbol: "book.fill"),
        Station(id: "akhdar",
                name: "إذاعة إبراهيم الأخضر",
                subtitle: "تلاوات الشيخ إبراهيم الأخضر",
                category: "إذاعات القراء",
                streamURL: URL(string: "https://backup.qurango.net/radio/ibrahim_alakdar")!,
                symbol: "book.fill"),
        Station(id: "fatwa",
                name: "إذاعة الفتاوى العامة",
                subtitle: "برامج وفتاوى دينية",
                category: "برامج دينية",
                streamURL: URL(string: "https://backup.qurango.net/radio/fatwa")!,
                symbol: "text.book.closed.fill")
    ]

    static var categories: [String] {
        var seen: [String] = []
        for station in all where !seen.contains(station.category) {
            seen.append(station.category)
        }
        return seen
    }
}
