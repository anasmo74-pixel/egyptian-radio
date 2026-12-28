import ActivityKit
import SwiftUI
import WidgetKit

private let widgetGreen = Color(red: 0.05, green: 0.35, blue: 0.24)
private let widgetGold = Color(red: 0.83, green: 0.64, blue: 0.25)

struct PrayerEntry: TimelineEntry {
    let date: Date
    let snapshot: PrayerWidgetSnapshot?
    let dua: String
}

struct PrayerTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry {
        PrayerEntry(date: Date(), snapshot: PrayerSharedStore.load(), dua: RotatingDuas.dua(at: Date()))
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let now = Date()
        var snapshot = PrayerSharedStore.load()
        // إذا مرت الصلاة القادمة ولم يُفتح التطبيق، تصبح هي الفائتة
        // ولا نعرض عدّادًا لوقت مضى.
        if var snap = snapshot, let nextDate = snap.nextDate, nextDate <= now {
            snap.previousName = snap.nextName
            snap.previousDate = snap.nextDate
            snap.nextName = nil
            snap.nextDate = nil
            snapshot = snap
        }
        var entries: [PrayerEntry] = []
        // مدخل كل نصف ساعة حتى يتغير الدعاء والذكر،
        // والتطبيق يعيد تحميل الويدجتات عند جلب مواقيت جديدة.
        for offset in 0..<12 {
            let date = now.addingTimeInterval(TimeInterval(offset * 30 * 60))
            entries.append(PrayerEntry(date: date, snapshot: snapshot, dua: RotatingDuas.dua(at: date)))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

/// وقت مختصر مثل 6:26 و11:42 (دون ص/م) كما في ويدجتات شاشة القفل.
private func shortTimeText(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "h:mm"
    return formatter.string(from: date)
}

private func timeText(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "ar")
    formatter.dateFormat = "h:mm a"
    return formatter.string(from: date)
}

// MARK: - ويدجت مواقيت الصلاة (مستقل)

struct PrayerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                inlineView
            case .accessoryCircular:
                circularView
            case .accessoryRectangular:
                rectangularView
            case .systemLarge:
                largeView
            case .systemMedium:
                mediumView
            default:
                smallView
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var snapshot: PrayerWidgetSnapshot? { entry.snapshot }

    @ViewBuilder
    private var inlineView: some View {
        if let name = snapshot?.nextName, let date = snapshot?.nextDate {
            Text("\(name) \(shortTimeText(date)) · متبقي \(Text(date, style: .timer))")
        } else {
            Text("راديو مصر · مواقيت الصلاة")
        }
    }

    @ViewBuilder
    private var circularView: some View {
        VStack(spacing: 1) {
            Image(systemName: "moon.stars.fill")
                .font(.caption)
            if let name = snapshot?.nextName {
                Text(name).font(.caption2.bold())
            }
            if let date = snapshot?.nextDate {
                Text(date, style: .timer)
                    .font(.caption2)
                    .multilineTextAlignment(.center)
            }
        }
    }

    /// مستطيل شاشة القفل: الفائتة والقادمة بأوقاتهما وعدّاد حي.
    @ViewBuilder
    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 3) {
            if let prevName = snapshot?.previousName, let prevDate = snapshot?.previousDate {
                HStack(spacing: 6) {
                    Text(prevName).font(.caption.bold())
                    Spacer()
                    Text(shortTimeText(prevDate))
                        .font(.caption)
                        .monospacedDigit()
                }
            }
            if let name = snapshot?.nextName, let date = snapshot?.nextDate {
                HStack(spacing: 6) {
                    Text(name).font(.caption.bold())
                    Spacer()
                    Text(shortTimeText(date))
                        .font(.caption)
                        .monospacedDigit()
                }
                Text(date, style: .timer)
                    .font(.caption.bold())
                    .monospacedDigit()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 2)
                    .background(Color.primary.opacity(0.18), in: Capsule())
            } else {
                Text("افتح التطبيق لتفعيل المواقيت")
                    .font(.caption)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var smallView: some View {
        VStack(alignment: .leading, spacing: 5) {
            Label("مواقيت الصلاة", systemImage: "moon.stars.fill")
                .font(.caption.bold())
                .foregroundStyle(widgetGreen)
            if let prevName = snapshot?.previousName, let prevDate = snapshot?.previousDate {
                Text("الفائتة: \(prevName) · \(timeText(prevDate))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let name = snapshot?.nextName, let date = snapshot?.nextDate {
                Text("القادمة: \(name)")
                    .font(.headline)
                    .foregroundStyle(widgetGreen)
                Text(timeText(date))
                    .font(.subheadline)
                Text(date, style: .timer)
                    .font(.subheadline.bold())
                    .foregroundStyle(widgetGold)
                    .monospacedDigit()
            } else {
                Text("افتح التطبيق وفعّل الموقع")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Text(HijriHelper.hijriText(at: entry.date))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private var mediumView: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Label("راديو مصر", systemImage: "moon.stars.fill")
                    .font(.caption.bold())
                    .foregroundStyle(widgetGreen)
                if let name = snapshot?.nextName, let date = snapshot?.nextDate {
                    Text("القادمة: \(name) · \(timeText(date))")
                        .font(.headline)
                        .foregroundStyle(widgetGreen)
                    HStack(spacing: 4) {
                        Text("متبقي").font(.caption).foregroundStyle(.secondary)
                        Text(date, style: .timer)
                            .font(.subheadline.bold())
                            .foregroundStyle(widgetGold)
                            .monospacedDigit()
                    }
                }
                if let prevName = snapshot?.previousName, let prevDate = snapshot?.previousDate {
                    Text("الفائتة: \(prevName) · \(timeText(prevDate))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(HijriHelper.hijriText(at: entry.date))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            if let times = snapshot?.todayTimes, !times.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(times, id: \.name) { time in
                        HStack(spacing: 8) {
                            Text(time.name)
                                .font(.caption.weight(isNext(time) ? .bold : .regular))
                                .foregroundStyle(isNext(time) ? widgetGreen : .primary)
                            Spacer(minLength: 12)
                            Text(shortTimeText(time.date))
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(isNext(time) ? widgetGreen : .secondary)
                        }
                    }
                }
                .frame(width: 118)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private var largeView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("مواقيت الصلاة", systemImage: "moon.stars.fill")
                    .font(.headline.bold())
                    .foregroundStyle(widgetGreen)
                Spacer()
                if let city = snapshot?.cityName {
                    Text(city).font(.caption).foregroundStyle(.secondary)
                }
            }
            Text(HijriHelper.hijriText(at: entry.date))
                .font(.subheadline)
                .foregroundStyle(widgetGold)
            if let name = snapshot?.nextName, let date = snapshot?.nextDate {
                HStack(spacing: 6) {
                    Text("القادمة: \(name) · \(timeText(date))")
                        .font(.title3.bold())
                        .foregroundStyle(widgetGreen)
                    Spacer()
                    Text(date, style: .timer)
                        .font(.headline.bold())
                        .foregroundStyle(widgetGold)
                        .monospacedDigit()
                }
            }
            if let times = snapshot?.todayTimes, !times.isEmpty {
                VStack(spacing: 0) {
                    ForEach(times, id: \.name) { time in
                        HStack {
                            Text(time.name)
                                .font(.body.weight(isNext(time) ? .bold : .regular))
                                .foregroundStyle(isNext(time) ? widgetGreen : .primary)
                            Spacer()
                            Text(timeText(time.date))
                                .font(.body)
                                .monospacedDigit()
                                .foregroundStyle(isNext(time) ? widgetGreen : .secondary)
                        }
                        .padding(.vertical, 7)
                        if time.name != times.last?.name {
                            Divider()
                        }
                    }
                }
            } else {
                Text("افتح التطبيق وفعّل الموقع لعرض مواقيت اليوم هنا.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func isNext(_ time: PrayerTimeEntry) -> Bool {
        guard let nextName = snapshot?.nextName, let nextDate = snapshot?.nextDate else { return false }
        return nextName == time.name && abs(nextDate.timeIntervalSince(time.date)) < 60
    }
}

struct PrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PrayerWidget", provider: PrayerTimelineProvider()) { entry in
            PrayerWidgetView(entry: entry)
                .modifier(WidgetBackgroundModifier())
        }
        .configurationDisplayName("مواقيت الصلاة")
        .description("الصلاة الفائتة والقادمة وعدّاد تنازلي ومواقيت اليوم، على الشاشة الرئيسية وشاشة القفل.")
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge,
            .accessoryInline, .accessoryCircular, .accessoryRectangular
        ])
    }
}

// MARK: - ويدجت الدعاء (مستقل)

struct DuaWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text(entry.dua)
            case .accessoryCircular:
                VStack(spacing: 2) {
                    Image(systemName: "hand.raised.fill").font(.title3)
                    Text("دعاء").font(.caption2.bold())
                }
            case .accessoryRectangular:
                Text(entry.dua)
                    .font(.system(.headline, design: .serif).bold())
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.65)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            default:
                VStack(spacing: 10) {
                    Image(systemName: "hand.raised.fill")
                        .font(.title2)
                        .foregroundStyle(widgetGold)
                    Text(entry.dua)
                        .font(.system(family == .systemSmall ? .headline : .title3, design: .serif).bold())
                        .foregroundStyle(widgetGreen)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.7)
                    Text("دعاء يتغير كل ساعة")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(4)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct DuaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DuaWidget", provider: PrayerTimelineProvider()) { entry in
            DuaWidgetView(entry: entry)
                .modifier(WidgetBackgroundModifier())
        }
        .configurationDisplayName("دعاء")
        .description("دعاء قصير بخط واضح يتغير كل ساعة، على الشاشة الرئيسية وشاشة القفل.")
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge,
            .accessoryInline, .accessoryCircular, .accessoryRectangular
        ])
    }
}

// MARK: - ويدجت آية اليوم

struct AyahWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    private var ayah: (text: String, reference: String) {
        RotatingAyahs.ayah(at: entry.date)
    }

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text(ayah.text)
            case .accessoryCircular:
                VStack(spacing: 2) {
                    Image(systemName: "book.fill").font(.title3)
                    Text("آية").font(.caption2.bold())
                }
            case .accessoryRectangular:
                VStack(spacing: 2) {
                    Text(ayah.text)
                        .font(.system(.subheadline, design: .serif).bold())
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.65)
                    Text(ayah.reference)
                        .font(.caption2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            default:
                VStack(spacing: 10) {
                    Label("آية اليوم", systemImage: "book.fill")
                        .font(.caption.bold())
                        .foregroundStyle(widgetGold)
                    Text(ayah.text)
                        .font(.system(family == .systemSmall ? .headline : .title3, design: .serif).bold())
                        .foregroundStyle(widgetGreen)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.7)
                    Text(ayah.reference)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(4)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct AyahWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AyahWidget", provider: PrayerTimelineProvider()) { entry in
            AyahWidgetView(entry: entry)
                .modifier(WidgetBackgroundModifier())
        }
        .configurationDisplayName("آية اليوم")
        .description("آية قصيرة تتغير كل يوم مع اسم السورة ورقمها.")
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge,
            .accessoryInline, .accessoryCircular, .accessoryRectangular
        ])
    }
}

// MARK: - ويدجت الذكر وأذكار الصباح والمساء

struct DhikrWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text(RotatingDhikr.dhikr(at: entry.date))
            case .accessoryCircular:
                VStack(spacing: 2) {
                    Image(systemName: "circle.dotted").font(.title3)
                    Text("ذكر").font(.caption2.bold())
                }
            case .accessoryRectangular:
                VStack(spacing: 2) {
                    Text(RotatingDhikr.periodTitle(at: entry.date))
                        .font(.caption2)
                    Text(RotatingDhikr.dhikr(at: entry.date))
                        .font(.system(.headline, design: .serif).bold())
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            default:
                VStack(spacing: 10) {
                    Label(RotatingDhikr.periodTitle(at: entry.date), systemImage: "sun.max.fill")
                        .font(.caption.bold())
                        .foregroundStyle(widgetGold)
                    Text(RotatingDhikr.dhikr(at: entry.date))
                        .font(.system(family == .systemSmall ? .headline : .title3, design: .serif).bold())
                        .foregroundStyle(widgetGreen)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.7)
                    Text("افتح التطبيق لقراءة الأذكار كاملة")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(4)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .widgetURL(URL(string: "egyptianradio://adhkar"))
    }
}

struct DhikrWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DhikrWidget", provider: PrayerTimelineProvider()) { entry in
            DhikrWidgetView(entry: entry)
                .modifier(WidgetBackgroundModifier())
        }
        .configurationDisplayName("ذكر وأذكار")
        .description("ذكر قصير يتغير كل ساعة، مع عنوان أذكار الصباح أو المساء بحسب الوقت.")
        .supportedFamilies([
            .systemSmall, .systemMedium,
            .accessoryInline, .accessoryCircular, .accessoryRectangular
        ])
    }
}

// MARK: - ويدجت التاريخ الهجري وعدّاد رمضان

struct HijriWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    private var days: Int? { HijriHelper.daysToRamadan(from: entry.date) }

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                if let days {
                    Text("\(HijriHelper.hijriText(at: entry.date)) · رمضان بعد \(days) يوم")
                } else {
                    Text(HijriHelper.hijriText(at: entry.date))
                }
            case .accessoryCircular:
                VStack(spacing: 1) {
                    Image(systemName: "moon.fill").font(.caption)
                    if let days {
                        Text("\(days)").font(.headline.bold()).monospacedDigit()
                        Text("لرمضان").font(.caption2)
                    }
                }
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 3) {
                    Text(HijriHelper.hijriText(at: entry.date))
                        .font(.caption.bold())
                    if let days {
                        Text(days == 0 ? "رمضان اليوم، تقبل الله" : "متبقي على رمضان \(days) يوم")
                            .font(.caption)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            default:
                VStack(alignment: .leading, spacing: 8) {
                    Label("التقويم الهجري", systemImage: "calendar")
                        .font(.caption.bold())
                        .foregroundStyle(widgetGold)
                    Text(HijriHelper.hijriText(at: entry.date))
                        .font(.headline)
                        .foregroundStyle(widgetGreen)
                    if let days {
                        Text(days == 0 ? "رمضان اليوم، تقبل الله صيامكم" : "متبقي على رمضان \(days) يوم")
                            .font(.subheadline.bold())
                        Text("اللهم بلغنا رمضان")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct HijriWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "HijriWidget", provider: PrayerTimelineProvider()) { entry in
            HijriWidgetView(entry: entry)
                .modifier(WidgetBackgroundModifier())
        }
        .configurationDisplayName("هجري ورمضان")
        .description("التاريخ الهجري اليوم وعدد الأيام المتبقية على رمضان.")
        .supportedFamilies([
            .systemSmall, .systemMedium,
            .accessoryInline, .accessoryCircular, .accessoryRectangular
        ])
    }
}

// MARK: - ويدجت الاستماع (يفتح إذاعة القرآن الكريم ويشغّلها)

struct RadioWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text("تشغيل إذاعة القرآن الكريم")
            case .accessoryCircular:
                VStack(spacing: 2) {
                    Image(systemName: "play.fill").font(.title3)
                    Text("استمع").font(.caption2.bold())
                }
            case .accessoryRectangular:
                HStack(spacing: 8) {
                    Image(systemName: "play.circle.fill").font(.title2)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("إذاعة القرآن الكريم").font(.caption.bold())
                        Text("اضغط للتشغيل").font(.caption2)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            default:
                VStack(spacing: 10) {
                    ZStack {
                        Circle().fill(widgetGreen).frame(width: 64, height: 64)
                        Image(systemName: "play.fill")
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                    }
                    Text("إذاعة القرآن الكريم")
                        .font(.headline)
                        .foregroundStyle(widgetGreen)
                        .multilineTextAlignment(.center)
                    Text("من القاهرة · اضغط للتشغيل")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(4)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .widgetURL(URL(string: "egyptianradio://play-quran"))
    }
}

struct RadioWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RadioWidget", provider: PrayerTimelineProvider()) { entry in
            RadioWidgetView(entry: entry)
                .modifier(WidgetBackgroundModifier())
        }
        .configurationDisplayName("استمع الآن")
        .description("اضغط لتشغيل إذاعة القرآن الكريم من القاهرة مباشرة.")
        .supportedFamilies([
            .systemSmall, .systemMedium,
            .accessoryInline, .accessoryCircular, .accessoryRectangular
        ])
    }
}

// MARK: - Live Activity (مؤقّت الصلاة على شاشة القفل، اختياري)

@available(iOS 16.1, *)
struct PrayerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrayerActivityAttributes.self) { context in
            // بطاقة مدمجة داكنة بنص أبيض مقروء، لا بطاقة بيضاء كبيرة.
            HStack(spacing: 12) {
                Image(systemName: "moon.stars.fill")
                    .font(.title3)
                    .foregroundStyle(widgetGold)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        if let prevName = context.state.previousName,
                           let prevDate = context.state.previousDate {
                            Text("\(prevName) \(shortTimeText(prevDate))")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.75))
                                .monospacedDigit()
                        }
                        Text("القادمة: \(context.state.nextName) \(shortTimeText(context.state.nextDate))")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .monospacedDigit()
                    }
                    Text(context.state.dua)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
                Text(context.state.nextDate, style: .timer)
                    .font(.headline.bold())
                    .foregroundStyle(widgetGold)
                    .monospacedDigit()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .environment(\.layoutDirection, .rightToLeft)
            .modifier(LiveActivityTintModifier())
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.state.nextName, systemImage: "moon.stars.fill")
                        .font(.caption.bold())
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.nextDate, style: .timer)
                        .font(.caption.bold())
                        .monospacedDigit()
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.dua)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                }
            } compactLeading: {
                Image(systemName: "moon.stars.fill")
            } compactTrailing: {
                Text(context.state.nextDate, style: .timer)
                    .font(.caption2)
                    .monospacedDigit()
                    .frame(width: 44)
            } minimal: {
                Image(systemName: "moon.stars.fill")
            }
        }
    }
}

@main
struct EgyptianRadioWidgetBundle: WidgetBundle {
    var body: some Widget {
        PrayerWidget()
        DuaWidget()
        AyahWidget()
        DhikrWidget()
        HijriWidget()
        RadioWidget()
        PrayerLiveActivity()
    }
}

/// containerBackground متاح من iOS 17؛ قبله نكتفي بحشوة داخلية.
private struct WidgetBackgroundModifier: ViewModifier {
    @Environment(\.widgetFamily) private var family

    func body(content: Content) -> some View {
        // ويدجتات شاشة القفل (accessory) شفافة بلا خلفية: نص فقط
        // على خلفية المستخدم بأسلوب iOS الافتراضي، كما طلب المستخدم.
        // الخلفية الخفيفة للشاشة الرئيسية فقط.
        let isAccessory = family == .accessoryInline
            || family == .accessoryCircular
            || family == .accessoryRectangular
        if isAccessory {
            if #available(iOS 17.0, *) {
                content.containerBackground(.clear, for: .widget)
            } else {
                content
            }
        } else if #available(iOS 17.0, *) {
            content.containerBackground(.fill.tertiary, for: .widget)
        } else {
            content.padding(8)
        }
    }
}

/// خلفية داكنة شفافة للـLive Activity من iOS 16.2: لا بطاقة بيضاء
/// تغطي صورة المستخدم، والنص الأبيض والدعاء مقروءان على الخلفية.
private struct LiveActivityTintModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.2, *) {
            content
                .activityBackgroundTint(Color.black.opacity(0.45))
                .activitySystemActionForegroundColor(.white)
        } else {
            content
        }
    }
}
