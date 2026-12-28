import SwiftUI

// MARK: - أوضاع الواجهة

/// وضع الواجهة: كامل بكل الأقسام، أو مبسّط هادئ بأهم ما يحتاجه
/// المستخدم فقط. يحفظ الاختيار ويبدَّل من الإعدادات أو الرئيسية.
enum InterfaceMode: String, CaseIterable, Identifiable {
    case full
    case simple

    var id: String { rawValue }

    var title: String {
        switch self {
        case .full: return "الوضع الكامل"
        case .simple: return "الوضع المبسّط"
        }
    }

    var detail: String {
        switch self {
        case .full: return "كل الأقسام والمحطات والبطاقات"
        case .simple: return "واجهة هادئة: الصلاة والإذاعة والأذكار فقط"
        }
    }
}

// MARK: - آية اليوم

enum DailyAyah {
    static let all: [(text: String, reference: String)] = [
        ("أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ", "الرعد 28"),
        ("إِنَّ مَعَ الْعُسْرِ يُسْرًا", "الشرح 6"),
        ("وَقُل رَّبِّ زِدْنِي عِلْمًا", "طه 114"),
        ("إِنَّ اللَّهَ مَعَ الصَّابِرِينَ", "البقرة 153"),
        ("فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ", "البقرة 152"),
        ("وَمَن يَتَّقِ اللَّهَ يَجْعَل لَّهُ مَخْرَجًا", "الطلاق 2"),
        ("إِنَّ رَحْمَتَ اللَّهِ قَرِيبٌ مِّنَ الْمُحْسِنِينَ", "الأعراف 56"),
        ("وَقَالَ رَبُّكُمُ ادْعُونِي أَسْتَجِبْ لَكُمْ", "غافر 60"),
        ("إِنَّ اللَّهَ يُحِبُّ الْمُتَوَكِّلِينَ", "آل عمران 159"),
        ("يَا أَيُّهَا الَّذِينَ آمَنُوا اسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ", "البقرة 153"),
        ("وَهُوَ مَعَكُمْ أَيْنَ مَا كُنتُمْ", "الحديد 4"),
        ("لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا", "البقرة 286"),
        ("إِنَّمَا يُوَفَّى الصَّابِرُونَ أَجْرَهُم بِغَيْرِ حِسَابٍ", "الزمر 10"),
        ("وَمَا تَوْفِيقِي إِلَّا بِاللَّهِ ۚ عَلَيْهِ تَوَكَّلْتُ وَإِلَيْهِ أُنِيبُ", "هود 88")
    ]

    static func today(_ date: Date = Date()) -> (text: String, reference: String) {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        return all[abs(day) % all.count]
    }
}

// MARK: - رأس الصفحة الرئيسية

/// رأس هادئ: آية اليوم، التاريخ الهجري، الصلاة الفائتة والقادمة
/// وعدّاد «القادمة بعد …».
struct HomeHeaderCard: View {
    @EnvironmentObject private var prayer: PrayerService

    var body: some View {
        VStack(spacing: 10) {
            let ayah = DailyAyah.today()
            Text("﴿\(ayah.text)﴾")
                .font(.title3.bold())
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineSpacing(6)
            Text(ayah.reference)
                .font(.caption)
                .foregroundStyle(Theme.gold)

            Divider().overlay(Color.white.opacity(0.35))

            Text(hijriDateString())
                .font(.subheadline.bold())
                .foregroundStyle(Theme.gold)

            if let next = prayer.nextPrayer {
                HStack(alignment: .top, spacing: 12) {
                    if let previous = prayer.previousPrayer {
                        VStack(spacing: 2) {
                            Text("الفائتة")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.75))
                            Text(previous.name)
                                .font(.headline)
                                .foregroundStyle(.white)
                            Text(timeString(previous.date))
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.85))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    VStack(spacing: 2) {
                        Text("القادمة")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.75))
                        Text(next.name)
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text(timeString(next.date))
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .frame(maxWidth: .infinity)
                }
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    Text("\(next.name) \(countdownString(to: next.date, from: context.date))")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.16), in: Capsule())
                }
                if let city = prayer.cityName {
                    Text(city)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))
                }
            } else {
                Text("فعّل الموقع من تبويب الصلاة لعرض مواقيت الصلاة")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(colors: [Theme.green, Theme.green.opacity(0.82)],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 24)
        )
    }
}

// MARK: - بطاقات ذكية حسب الوقت

struct SmartCard: Identifiable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    let color: Color
}

/// بطاقات تظهر في وقتها فقط: أذكار الصباح بعد الفجر، الضحى بعد
/// الشروق، أذكار المساء بعد العصر، الكهف يوم الجمعة، قيام الليل
/// في الثلث الأخير، والوتر قبل النوم.
enum SmartCards {
    @MainActor
    static func current(prayer: PrayerService, now: Date = Date()) -> [SmartCard] {
        var cards: [SmartCard] = []
        let times = prayer.todayTimes
        func time(_ name: String) -> Date? { times.first(where: { $0.name == name })?.date }

        let fajr = time("الفجر")
        let sunrise = time("الشروق")
        let dhuhr = time("الظهر")
        let asr = time("العصر")
        let maghrib = time("المغرب")
        let isha = time("العشاء")

        if let fajr, let dhuhr, now >= fajr, now < dhuhr {
            cards.append(SmartCard(id: "morning", title: "أذكار الصباح الآن",
                                   detail: "ابدأ يومك بحصن الصباح",
                                   symbol: "sunrise.fill", color: Theme.gold))
        }
        if let sunrise, let dhuhr {
            let duhaStart = sunrise.addingTimeInterval(20 * 60)
            let duhaEnd = dhuhr.addingTimeInterval(-15 * 60)
            if now >= duhaStart, now < duhaEnd {
                cards.append(SmartCard(id: "duha", title: "وقت الضحى الآن",
                                       detail: "ركعتان تجزئان عن صدقات يومك",
                                       symbol: "sun.max.fill", color: .orange))
            }
        }
        if let asr, let isha, now >= asr, now < isha.addingTimeInterval(2 * 3600) {
            cards.append(SmartCard(id: "evening", title: "أذكار المساء الآن",
                                   detail: "حصّن نفسك قبل الليل",
                                   symbol: "sunset.fill", color: .indigo))
        }
        if Calendar.current.component(.weekday, from: now) == 6 {
            cards.append(SmartCard(id: "kahf", title: "سورة الكهف اليوم",
                                   detail: "نورٌ ما بين الجمعتين",
                                   symbol: "book.fill", color: Theme.green))
        }
        if let isha, now >= isha {
            cards.append(SmartCard(id: "witr", title: "لا تنسَ الوتر",
                                   detail: "اختم يومك بركعة وتر قبل النوم",
                                   symbol: "moon.fill", color: .purple))
        }
        if let fajr {
            // الثلث الأخير تقريبًا: آخر ساعتين قبل الفجر.
            let qiyamStart = fajr.addingTimeInterval(-2 * 3600)
            if now >= qiyamStart, now < fajr {
                cards.append(SmartCard(id: "qiyam", title: "الثلث الأخير الآن",
                                       detail: "ينزل ربنا إلى السماء الدنيا فيقول: من يدعوني فأستجيب له",
                                       symbol: "moon.stars.fill", color: Theme.green))
            }
        }
        if let maghrib, let isha, now >= maghrib, now < isha {
            cards.append(SmartCard(id: "maghrib-dua", title: "وقت دعاء بين المغرب والعشاء",
                                   detail: "اغتنم ساعة الإجابة بالدعاء والذكر",
                                   symbol: "hands.sparkles.fill", color: Theme.gold))
        }
        return cards
    }
}

struct SmartCardsView: View {
    @EnvironmentObject private var prayer: PrayerService
    /// عند الضغط على بطاقة: معرّفها لينفّذ الأب الفعل المناسب.
    var onSelect: (String) -> Void = { _ in }

    var body: some View {
        let cards = SmartCards.current(prayer: prayer)
        if !cards.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("الآن")
                    .font(.headline)
                    .foregroundStyle(Theme.green)
                ForEach(cards) { card in
                    Button {
                        onSelect(card.id)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: card.symbol)
                                .font(.title3)
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(card.color, in: RoundedRectangle(cornerRadius: 12))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(card.title)
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text(card.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                            Image(systemName: "chevron.left")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .background(Color(.secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - شاشة صلاة بخط زمني

/// خط زمني لمواقيت اليوم: الوقت الآن، وشريط يوضح موضعك بين
/// الصلاة الفائتة والقادمة، ونقاط المواقيت على الخط.
struct PrayerTimelineView: View {
    @EnvironmentObject private var prayer: PrayerService

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("مواقيت اليوم")
                    .font(.headline)
                    .foregroundStyle(Theme.green)
                Spacer()
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    Label(timeString(context.date), systemImage: "clock.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.gold)
                }
            }

            if prayer.todayTimes.isEmpty {
                Text("فعّل الموقع لعرض الخط الزمني للمواقيت.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                timelineBar
                VStack(spacing: 0) {
                    ForEach(prayer.todayTimes) { time in
                        HStack(spacing: 12) {
                            ZStack {
                                Rectangle()
                                    .fill(Theme.green.opacity(0.25))
                                    .frame(width: 2)
                                Circle()
                                    .fill(isNext(time) ? Theme.gold
                                          : (time.date <= Date() ? Theme.green : Color.secondary.opacity(0.4)))
                                    .frame(width: isNext(time) ? 14 : 10,
                                           height: isNext(time) ? 14 : 10)
                            }
                            .frame(width: 16)
                            Label(time.name, systemImage: time.symbol)
                                .fontWeight(isNext(time) ? .bold : .regular)
                                .foregroundStyle(isNext(time) ? Theme.green : .primary)
                            if isNext(time) {
                                Text("القادمة")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(Theme.gold, in: Capsule())
                            }
                            Spacer()
                            Text(timeString(time.date))
                                .fontWeight(isNext(time) ? .bold : .regular)
                                .foregroundStyle(isNext(time) ? Theme.green : .secondary)
                        }
                        .frame(minHeight: 38)
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16))
    }

    /// شريط تقدم بين الفائتة والقادمة.
    private var timelineBar: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Theme.green.opacity(0.15))
                        Capsule()
                            .fill(Theme.green)
                            .frame(width: geo.size.width * progress(now: context.date))
                    }
                }
                .frame(height: 8)
                HStack {
                    if let previous = prayer.previousPrayer {
                        Text("\(previous.name) \(timeString(previous.date))")
                    }
                    Spacer()
                    if let next = prayer.nextPrayer {
                        Text("\(next.name) \(timeString(next.date)) · \(countdownString(to: next.date, from: context.date))")
                            .bold()
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }

    @MainActor
    private func progress(now: Date) -> Double {
        guard let previous = prayer.previousPrayer,
              let next = prayer.nextPrayer,
              next.date > previous.date else { return 0 }
        let value = now.timeIntervalSince(previous.date)
            / next.date.timeIntervalSince(previous.date)
        return min(1, max(0, value))
    }

    @MainActor
    private func isNext(_ time: PrayerTime) -> Bool {
        guard let next = prayer.nextPrayer else { return false }
        return next.name == time.name && abs(next.date.timeIntervalSince(time.date)) < 60
    }
}
