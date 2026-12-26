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
        // مدخل كل نصف ساعة حتى يتغير الدعاء ويتحدث العدّاد،
        // والتطبيق يعيد تحميل الـWidget عند جلب مواقيت جديدة.
        for offset in 0..<12 {
            let date = now.addingTimeInterval(TimeInterval(offset * 30 * 60))
            entries.append(PrayerEntry(date: date, snapshot: snapshot, dua: RotatingDuas.dua(at: date)))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

private func timeText(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "ar")
    formatter.dateFormat = "h:mm a"
    return formatter.string(from: date)
}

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
            default:
                homeView
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var snapshot: PrayerWidgetSnapshot? { entry.snapshot }

    @ViewBuilder
    private var inlineView: some View {
        if let name = snapshot?.nextName, let date = snapshot?.nextDate {
            Text("صلاة \(name) \(timeText(date))")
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

    @ViewBuilder
    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let prevName = snapshot?.previousName, let prevDate = snapshot?.previousDate {
                Text("الفائتة: \(prevName) · \(timeText(prevDate))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if let name = snapshot?.nextName, let date = snapshot?.nextDate {
                HStack(spacing: 4) {
                    Text("القادمة: \(name)")
                        .font(.caption.bold())
                    Text(date, style: .timer)
                        .font(.caption)
                }
            } else {
                Text("افتح التطبيق لتفعيل المواقيت")
                    .font(.caption)
            }
            Text(entry.dua)
                .font(.caption2)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var homeView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("راديو مصر", systemImage: "moon.stars.fill")
                    .font(.caption.bold())
                    .foregroundStyle(widgetGreen)
                Spacer()
                if let city = snapshot?.cityName {
                    Text(city)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            if let prevName = snapshot?.previousName, let prevDate = snapshot?.previousDate {
                Text("الصلاة الفائتة: \(prevName) · \(timeText(prevDate))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let name = snapshot?.nextName, let date = snapshot?.nextDate {
                Text("القادمة: صلاة \(name) · \(timeText(date))")
                    .font(.headline)
                    .foregroundStyle(widgetGreen)
                HStack(spacing: 4) {
                    Text("متبقي")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(date, style: .timer)
                        .font(.subheadline.bold())
                        .foregroundStyle(widgetGold)
                }
            } else {
                Text("افتح التطبيق وفعّل الموقع لعرض مواقيت الصلاة هنا.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(entry.dua)
                .font(.caption)
                .lineLimit(3)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(4)
    }
}

struct PrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PrayerWidget", provider: PrayerTimelineProvider()) { entry in
            PrayerWidgetView(entry: entry)
                .modifier(WidgetBackgroundModifier())
        }
        .configurationDisplayName("مواقيت الصلاة")
        .description("الصلاة الفائتة والقادمة وعدّاد تنازلي ودعاء يتغير دوريًا، على الشاشة الرئيسية وشاشة القفل.")
        .supportedFamilies([
            .systemSmall, .systemMedium,
            .accessoryInline, .accessoryCircular, .accessoryRectangular
        ])
    }
}

// MARK: - Live Activity (مؤقّت الصلاة على شاشة القفل)

@available(iOS 16.1, *)
struct PrayerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrayerActivityAttributes.self) { context in
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("راديو مصر", systemImage: "moon.stars.fill")
                        .font(.caption.bold())
                        .foregroundStyle(widgetGreen)
                    Spacer()
                    if let city = context.attributes.cityName {
                        Text(city)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                if let prevName = context.state.previousName,
                   let prevDate = context.state.previousDate {
                    Text("الفائتة: \(prevName) · \(timeText(prevDate))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 6) {
                    Text("القادمة: صلاة \(context.state.nextName) · \(timeText(context.state.nextDate))")
                        .font(.headline)
                        .foregroundStyle(widgetGreen)
                    Spacer()
                    Text(context.state.nextDate, style: .timer)
                        .font(.headline.bold())
                        .foregroundStyle(widgetGold)
                }
                Text(context.state.dua)
                    .font(.caption)
                    .lineLimit(2)
            }
            .padding()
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
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.dua)
                        .font(.caption)
                        .lineLimit(2)
                }
            } compactLeading: {
                Image(systemName: "moon.stars.fill")
            } compactTrailing: {
                Text(context.state.nextDate, style: .timer)
                    .font(.caption2)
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
        PrayerLiveActivity()
    }
}


/// containerBackground متاح من iOS 17؛ قبله نكتفي بحشوة داخلية.
private struct WidgetBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.containerBackground(.fill.tertiary, for: .widget)
        } else {
            content.padding(8)
        }
    }
}

/// تلوين خلفية Live Activity متاح من iOS 16.2.
private struct LiveActivityTintModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.2, *) {
            content
                .activityBackgroundTint(Color.white.opacity(0.85))
                .activitySystemActionForegroundColor(widgetGreen)
        } else {
            content
        }
    }
}
