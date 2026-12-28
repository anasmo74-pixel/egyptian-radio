import CoreLocation
import SwiftUI
import UIKit

enum Theme {
    static let green = Color(red: 0.05, green: 0.35, blue: 0.24)
    static let gold = Color(red: 0.83, green: 0.64, blue: 0.25)
}

func hijriDateString(_ date: Date = Date()) -> String {
    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .islamicUmmAlQura)
    formatter.locale = Locale(identifier: "ar")
    formatter.dateFormat = "EEEE d MMMM yyyy"
    return formatter.string(from: date) + " هـ"
}

func timeString(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "ar")
    formatter.dateFormat = "h:mm a"
    return formatter.string(from: date)
}

func countdownString(to date: Date, from now: Date) -> String {
    let seconds = max(0, Int(date.timeIntervalSince(now)))
    let hours = seconds / 3600
    let minutes = (seconds % 3600) / 60
    let secs = seconds % 60
    if hours > 0 {
        return "بعد \(hours) ساعة و\(minutes) دقيقة"
    }
    if minutes > 0 {
        return "بعد \(minutes) دقيقة و\(secs) ثانية"
    }
    return "بعد \(secs) ثانية"
}

struct UnavailableView: View {
    let title: String
    let symbol: String
    let message: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
            Text(title).font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

// MARK: - Prayer times

struct PrayerView: View {
    @EnvironmentObject private var prayer: PrayerService
    @ObservedObject private var adhanPlayer = AdhanPlayer.shared

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(hijriDateString())
                            .font(.headline)
                            .foregroundStyle(Theme.green)
                        if let city = prayer.cityName {
                            Label(city, systemImage: "location.fill")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        if let previous = prayer.previousPrayer {
                            Text("الصلاة الفائتة: \(previous.name) · \(timeString(previous.date))")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        if let next = prayer.nextPrayer {
                            TimelineView(.periodic(from: .now, by: 1)) { context in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("الصلاة القادمة: \(next.name) · \(timeString(next.date))")
                                        .font(.title3.bold())
                                    Text(countdownString(to: next.date, from: context.date))
                                        .foregroundStyle(Theme.gold)
                                        .font(.headline)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                if prayer.authorizationStatus == .denied || prayer.authorizationStatus == .restricted {
                    Section {
                        Label("إذن الموقع مرفوض، فعّله من الإعدادات ← الخصوصية ← خدمات الموقع ← راديو مصر، ثم ارجع هنا.",
                              systemImage: "location.slash.fill")
                            .foregroundStyle(.red)
                    }
                } else if prayer.todayTimes.isEmpty {
                    Section {
                        if prayer.isLoading {
                            HStack { ProgressView(); Text("جارٍ جلب المواقيت…") }
                        } else {
                            Button {
                                prayer.requestLocationPermission()
                                prayer.start()
                            } label: {
                                Label("تفعيل الموقع وجلب المواقيت", systemImage: "location.fill")
                            }
                        }
                        if let error = prayer.errorMessage {
                            Text(error).foregroundStyle(.red).font(.footnote)
                        }
                    }
                } else {
                    Section("مواقيت اليوم") {
                        ForEach(prayer.todayTimes) { time in
                            HStack {
                                Label(time.name, systemImage: time.symbol)
                                    .fontWeight(isNext(time) ? .bold : .regular)
                                    .foregroundStyle(isNext(time) ? Theme.green : .primary)
                                Spacer()
                                Text(timeString(time.date))
                                    .fontWeight(isNext(time) ? .bold : .regular)
                                    .foregroundStyle(isNext(time) ? Theme.green : .secondary)
                            }
                        }
                    }
                }

                if !prayer.todayTimes.isEmpty {
                    Section {
                        PrayerTimelineView()
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    }
                }

                Section("طريقة الحساب") {
                    Picker("الطريقة", selection: $prayer.methodID) {
                        ForEach(CalculationMethod.all) { method in
                            Text(method.name).tag(method.id)
                        }
                    }
                }

                Section("التنبيهات على شاشة القفل") {
                    if !prayer.notificationsAuthorized {
                        Button {
                            prayer.requestNotificationPermission()
                        } label: {
                            Label("تفعيل الإشعارات", systemImage: "bell.fill")
                        }
                    }
                    Toggle("تنبيه عند كل صلاة", isOn: $prayer.prayerAlertsEnabled)
                    Toggle("إشعار ذكر الصباح", isOn: $prayer.morningDhikrAlertEnabled)
                    Toggle("إشعار ذكر المساء", isOn: $prayer.eveningDhikrAlertEnabled)
                    Toggle("ذكر بعد كل صلاة (بعد 15 دقيقة)", isOn: $prayer.afterPrayerAlertsEnabled)
                    Toggle("تنبيه قبل الصلاة بـ5 دقائق", isOn: $prayer.prePrayerAlertsEnabled)
                    Toggle("سورة الكهف يوم الجمعة", isOn: $prayer.kahfAlertEnabled)
                    Toggle("صلاة الضحى", isOn: $prayer.duhaAlertEnabled)
                    Toggle("قيام الليل (الثلث الأخير)", isOn: $prayer.qiyamAlertEnabled)
                    Text("أذكار الصباح بعد الفجر بنصف ساعة، وأذكار المساء بعد العصر بنصف ساعة. تُجدَّد التنبيهات تلقائيًا عند فتح التطبيق.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("التكبير عند دخول الوقت") {
                    Toggle("تشغيل التكبير عند دخول الوقت", isOn: $prayer.adhanEnabled)
                    ForEach(AdhanVoice.all) { voice in
                        HStack(spacing: 12) {
                            Button {
                                prayer.selectedAdhanID = voice.id
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: prayer.selectedAdhanID == voice.id
                                          ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(prayer.selectedAdhanID == voice.id
                                                         ? Theme.green : .secondary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(voice.name)
                                            .foregroundStyle(.primary)
                                        Text(voice.detail)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Spacer()
                            Button {
                                adhanPlayer.togglePreview(voice)
                            } label: {
                                Image(systemName: adhanPlayer.isPlaying
                                      && adhanPlayer.playingVoiceID == voice.id
                                      ? "stop.circle.fill" : "play.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(Theme.gold)
                            }
                            .accessibilityLabel("اسمع التكبير بصوت \(voice.name)")
                        }
                    }
                    Text("عند دخول الوقت يشتغل تكبير قصير «الله أكبر» فقط بصوت المؤذن اللي تختاره من ١٣ مؤذنًا، أثناء فتح التطبيق — لا أذان كامل. أما تنبيه شاشة القفل والتطبيق مغلق فبصوت النظام، لأن آبل تشترط ملف صوت مضمّنًا لا يتجاوز 30 ثانية، ولا نضمّن تسجيلات مؤذنين محمية الحقوق.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("شاشة القفل والشاشة الرئيسية") {
                    Toggle("مؤقّت الصلاة على شاشة القفل", isOn: $prayer.liveActivityEnabled)
                    Text("فعّل المؤقّت ليظهر العد التنازلي للصلاة القادمة على شاشة القفل عندما تقترب الصلاة (خلال 3 ساعات) والتطبيق مفتوح. ولإضافة أداة المواقيت: اضغط مطولًا على الشاشة الرئيسية أو شاشة القفل، ثم +، وابحث عن «راديو مصر»؛ تعرض الأداة الصلاة الفائتة والقادمة وعدّادًا ودعاءً يتغير كل ساعة.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("مواقيت الصلاة")
            .refreshable { prayer.start() }
            .onAppear { prayer.refreshIfNeeded() }
        }
    }

    @MainActor
    private func isNext(_ time: PrayerTime) -> Bool {
        guard let next = prayer.nextPrayer else { return false }
        return next.name == time.name && abs(next.date.timeIntervalSince(time.date)) < 60
    }
}

// MARK: - Quran

/// تبويب المصحف: شاشة مصحف متخصصة كاملة (انظر MushafHomeView).
struct QuranView: View {
    var body: some View {
        MushafHomeView()
    }
}

struct SurahDetailView: View {
    @EnvironmentObject private var player: RadioPlayer
    let surah: Surah
    let reciter: Reciter

    @State private var ayahs: [String] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @AppStorage("quranFontSize") private var fontSize = 24.0

    @MainActor
    private var isCurrent: Bool {
        player.mode == .surah && player.currentSurahNumber == surah.number
            && player.currentReciterID == reciter.id
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text("سورة \(surah.name)")
                        .font(.title.bold())
                        .foregroundStyle(Theme.green)
                    Text("\(surah.ayahs) آية · بصوت \(reciter.name)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Button {
                    player.playSurah(number: surah.number, name: surah.name, reciter: reciter)
                } label: {
                    Label(isCurrent && player.isPlaying ? "إيقاف مؤقت" : "تشغيل السورة",
                          systemImage: isCurrent && player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.green)

                if isCurrent, player.duration > 0 {
                    VStack(spacing: 4) {
                        Slider(
                            value: Binding(
                                get: { player.duration > 0 ? player.currentTime / player.duration : 0 },
                                set: { player.seek(toFraction: $0) }
                            ),
                            in: 0...1
                        )
                        .tint(Theme.gold)
                        HStack {
                            Text(durationString(player.currentTime))
                            Spacer()
                            Text(durationString(player.duration))
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }

                HStack {
                    Button { fontSize = max(18, fontSize - 2) } label: {
                        Label("تصغير الخط", systemImage: "textformat.size.smaller")
                    }
                    Spacer()
                    Button { fontSize = min(36, fontSize + 2) } label: {
                        Label("تكبير الخط", systemImage: "textformat.size.larger")
                    }
                }
                .font(.footnote)

                if isLoading {
                    ProgressView("جارٍ تحميل السورة…")
                        .padding(.top, 24)
                } else if let errorMessage {
                    VStack(spacing: 8) {
                        Text(errorMessage).foregroundStyle(.red)
                        Button("إعادة المحاولة") { Task { await load() } }
                    }
                    .padding(.top, 24)
                } else {
                    Text(ayahs.enumerated().map { index, text in
                        "\(text) ﴿\(index + 1)﴾"
                    }.joined(separator: " "))
                        .font(.system(size: fontSize))
                        .lineSpacing(10)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("سورة \(surah.name)")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .onAppear {
            UserDefaults.standard.set(surah.number, forKey: "lastSurahNumber")
        }
    }

    private func durationString(_ seconds: Double) -> String {
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private func load() async {
        if !ayahs.isEmpty { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let cacheURL = FileManager.default
            .urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("surah-\(surah.number).json")

        if let data = try? Data(contentsOf: cacheURL),
           let decoded = try? JSONDecoder().decode(SurahResponse.self, from: data) {
            ayahs = decoded.data.ayahs.map(\.text)
            return
        }

        guard let url = URL(string: "https://api.alquran.cloud/v1/surah/\(surah.number)") else { return }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                errorMessage = "تعذّر تحميل السورة، حاول مرة أخرى."
                return
            }
            let decoded = try JSONDecoder().decode(SurahResponse.self, from: data)
            ayahs = decoded.data.ayahs.map(\.text)
            try? data.write(to: cacheURL)
        } catch {
            errorMessage = "تعذّر تحميل السورة، تأكد من الإنترنت وحاول مرة أخرى."
        }
    }
}

private struct SurahResponse: Decodable {
    struct DataBlock: Decodable {
        struct Ayah: Decodable { let text: String }
        let ayahs: [Ayah]
    }
    let data: DataBlock
}

// MARK: - Adhkar & duas

/// اسم بديل لقائمة أقسام الأذكار (يُستخدم من الرئيسية).
typealias AzkarSectionsView = AzkarPlusView

struct AdhkarView: View {
    var body: some View {
        NavigationStack {
            AzkarPlusView()
        }
    }
}

struct DhikrListView: View {
    let title: String
    let items: [Dhikr]
    @State private var remaining: [Int] = []

    var body: some View {
        List {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                VStack(alignment: .leading, spacing: 8) {
                    if let note = item.note {
                        Text(note)
                            .font(.caption.bold())
                            .foregroundStyle(Theme.gold)
                    }
                    Text(item.text)
                        .font(.body)
                        .lineSpacing(6)
                    if item.repeatCount > 1 {
                        HStack {
                            let left = index < remaining.count ? remaining[index] : item.repeatCount
                            Button {
                                if left > 0 { remaining[index] = left - 1 }
                            } label: {
                                Label(left == 0 ? "تم بحمد الله" : "المتبقي \(left) من \(item.repeatCount)",
                                      systemImage: left == 0 ? "checkmark.circle.fill" : "hand.tap.fill")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(left == 0 ? Theme.green : Theme.gold)
                            }
                            .buttonStyle(.bordered)
                            Spacer()
                            Button("إعادة") { remaining[index] = item.repeatCount }
                                .font(.footnote)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if remaining.count != items.count {
                remaining = items.map(\.repeatCount)
            }
        }
    }
}

// MARK: - Qibla

struct QiblaView: View {
    @EnvironmentObject private var prayer: PrayerService
    @State private var wasAligned = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                if prayer.authorizationStatus == .denied || prayer.authorizationStatus == .restricted {
                    UnavailableView(
                        title: "إذن الموقع مرفوض",
                        symbol: "location.slash.fill",
                        message: "فعّل إذن الموقع من الإعدادات ← الخصوصية ← خدمات الموقع ← راديو مصر."
                    )
                } else if let bearing = prayer.qiblaBearing {
                    Text("اتجاه القبلة من موقعك")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    if let city = prayer.cityName {
                        Text(city).font(.subheadline).foregroundStyle(.secondary)
                    }

                    compassDial(bearing: bearing)

                    Text("\(Int(bearing.rounded()))° من الشمال الحقيقي")
                        .font(.title2.bold())
                        .foregroundStyle(Theme.green)

                    if let km = prayer.distanceToKaabaKm {
                        Text("المسافة إلى الكعبة: \(Int(km.rounded())) كم تقريبًا")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    if isAligned(bearing: bearing) {
                        Label("أنت الآن في اتجاه القبلة", systemImage: "checkmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(Theme.green)
                    } else if prayer.heading == nil {
                        Text("البوصلة غير متاحة على هذا الجهاز، استخدم الدرجة مع بوصلة خارجية.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    } else {
                        Text("أدر الجوال حتى تصبح الكعبة في الأعلى عند العلامة الذهبية.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    if let accuracy = prayer.headingAccuracy, accuracy < 0 || accuracy > 25 {
                        Label("معايرة البوصلة ضعيفة: حرّك الجوال على شكل رقم 8 بعيدًا عن المعادن والمغناطيس.",
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                            .multilineTextAlignment(.center)
                    }
                } else {
                    UnavailableView(
                        title: "نحتاج موقعك لحساب القبلة",
                        symbol: "location.fill",
                        message: "اضغط الزر لتفعيل الموقع، ولا يُحفظ موقعك خارج جهازك."
                    )
                    Button {
                        prayer.requestLocationPermission()
                        prayer.start()
                    } label: {
                        Label("تفعيل الموقع", systemImage: "location.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.green)
                }
            }
            .padding()
            .navigationTitle("القبلة")
            .onAppear {
                prayer.startHeading()
                prayer.refreshIfNeeded()
            }
            .onDisappear { prayer.stopHeading() }
            .task(id: prayer.heading) {
                guard let bearing = prayer.qiblaBearing else { return }
                let aligned = isAligned(bearing: bearing)
                if aligned && !wasAligned {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                }
                wasAligned = aligned
            }
        }
    }

    /// قرص بوصلة يدور مع اتجاه الجوال، وعلامة الكعبة ثابتة عند زاوية
    /// القبلة على القرص، والعلامة الذهبية في الأعلى هي اتجاه وجهك.
    @MainActor
    private func compassDial(bearing: Double) -> some View {
        let heading = prayer.heading ?? 0
        return ZStack {
            // القرص الدوّار: اتجاهات أصلية وعلامات درجات وكعبة
            ZStack {
                Circle()
                    .fill(Theme.green.opacity(0.06))
                Circle()
                    .stroke(Theme.green.opacity(0.35), lineWidth: 2)

                ForEach(0..<72, id: \.self) { tick in
                    let major = tick % 18 == 0
                    Rectangle()
                        .fill(major ? Theme.green : Color.secondary.opacity(0.5))
                        .frame(width: major ? 3 : 1.5, height: major ? 16 : 9)
                        .offset(y: -122)
                        .rotationEffect(.degrees(Double(tick) * 5))
                }

                directionLabel("شمال", angle: 0, color: .red)
                directionLabel("شرق", angle: 90, color: .secondary)
                directionLabel("جنوب", angle: 180, color: .secondary)
                directionLabel("غرب", angle: 270, color: .secondary)

                // الكعبة عند زاوية القبلة على القرص
                KaabaMark()
                    .frame(width: 54, height: 54)
                    .offset(y: -88)
                    .rotationEffect(.degrees(bearing))
            }
            .frame(width: 270, height: 270)
            .rotationEffect(.degrees(-heading))
            .animation(.easeOut(duration: 0.15), value: prayer.heading)

            // علامة الاتجاه الحالي (الأعلى) وسهم ثابت
            VStack(spacing: 0) {
                Image(systemName: "triangle.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.gold)
                    .rotationEffect(.degrees(180))
                Spacer()
            }
            .frame(height: 292)

            Image(systemName: "location.north.fill")
                .font(.system(size: 34))
                .foregroundStyle(Theme.green.opacity(0.85))
        }
        .frame(width: 292, height: 292)
        .accessibilityLabel("بوصلة القبلة، الاتجاه \(Int(bearing.rounded())) درجة من الشمال")
    }

    private func directionLabel(_ text: String, angle: Double, color: Color) -> some View {
        Text(text)
            .font(.caption.bold())
            .foregroundStyle(color)
            .offset(y: -104)
            .rotationEffect(.degrees(angle))
    }

    @MainActor
    private func isAligned(bearing: Double) -> Bool {
        guard let heading = prayer.heading else { return false }
        var diff = abs(bearing - heading).truncatingRemainder(dividingBy: 360)
        if diff > 180 { diff = 360 - diff }
        return diff <= 4
    }
}

/// رسم مبسط للكعبة المشرفة بحزامها الذهبي وبابها.
struct KaabaMark: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                // الوجه الجانبي
                Path { path in
                    path.move(to: CGPoint(x: w * 0.78, y: h * 0.22))
                    path.addLine(to: CGPoint(x: w * 0.98, y: h * 0.10))
                    path.addLine(to: CGPoint(x: w * 0.98, y: h * 0.82))
                    path.addLine(to: CGPoint(x: w * 0.78, y: h * 0.94))
                    path.closeSubpath()
                }
                .fill(Color(white: 0.16))
                // السطح
                Path { path in
                    path.move(to: CGPoint(x: w * 0.06, y: h * 0.22))
                    path.addLine(to: CGPoint(x: w * 0.26, y: h * 0.10))
                    path.addLine(to: CGPoint(x: w * 0.98, y: h * 0.10))
                    path.addLine(to: CGPoint(x: w * 0.78, y: h * 0.22))
                    path.closeSubpath()
                }
                .fill(Color(white: 0.28))
                // الوجه الأمامي
                Rectangle()
                    .fill(Color(white: 0.07))
                    .frame(width: w * 0.72, height: h * 0.72)
                    .position(x: w * 0.42, y: h * 0.58)
                // الحزام الذهبي
                Rectangle()
                    .fill(Theme.gold)
                    .frame(width: w * 0.72, height: h * 0.15)
                    .position(x: w * 0.42, y: h * 0.36)
                // الباب الذهبي
                RoundedRectangle(cornerRadius: 2)
                    .fill(Theme.gold)
                    .frame(width: w * 0.16, height: h * 0.38)
                    .position(x: w * 0.63, y: h * 0.75)
            }
        }
    }
}
