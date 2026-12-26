import CoreLocation
import SwiftUI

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
                    Toggle("أذكار الصباح والمساء", isOn: $prayer.adhkarAlertsEnabled)
                    Toggle("ذكر بعد كل صلاة (بعد 15 دقيقة)", isOn: $prayer.afterPrayerAlertsEnabled)
                    Toggle("تنبيه قبل الصلاة بـ5 دقائق", isOn: $prayer.prePrayerAlertsEnabled)
                    Toggle("سورة الكهف يوم الجمعة", isOn: $prayer.kahfAlertEnabled)
                    Toggle("صلاة الضحى", isOn: $prayer.duhaAlertEnabled)
                    Toggle("قيام الليل (الثلث الأخير)", isOn: $prayer.qiyamAlertEnabled)
                    Text("أذكار الصباح بعد الفجر بنصف ساعة، وأذكار المساء بعد العصر بنصف ساعة. تُجدَّد التنبيهات تلقائيًا عند فتح التطبيق.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("الأذان") {
                    Toggle("تشغيل الأذان عند دخول الوقت", isOn: $prayer.adhanEnabled)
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
                            .accessibilityLabel("معاينة أذان \(voice.name)")
                        }
                    }
                    Text("يُشغَّل الأذان كاملًا بصوت المؤذن المختار عند دخول الوقت أثناء فتح التطبيق. أما تنبيه شاشة القفل والتطبيق مغلق فبصوت النظام، لأن آبل تشترط ملف صوت مضمّنًا لا يتجاوز 30 ثانية، ولا نضمّن تسجيلات مؤذنين محمية الحقوق.")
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

    private func isNext(_ time: PrayerTime) -> Bool {
        guard let next = prayer.nextPrayer else { return false }
        return next.name == time.name && abs(next.date.timeIntervalSince(time.date)) < 60
    }
}

// MARK: - Quran

struct QuranView: View {
    @EnvironmentObject private var player: RadioPlayer
    @State private var searchText = ""
    @AppStorage("lastReciterID") private var lastReciterID = "alafasy"
    @AppStorage("lastSurahNumber") private var lastSurahNumber = 0

    private var reciter: Reciter {
        Reciter.all.first(where: { $0.id == lastReciterID }) ?? Reciter.all[0]
    }

    private var filtered: [Surah] {
        if searchText.isEmpty { return Surah.all }
        return Surah.all.filter {
            $0.name.contains(searchText) || String($0.number) == searchText
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        KhatmahView()
                    } label: {
                        Label("ختمة القرآن · متابعة يومية وهدف صفحات", systemImage: "target")
                            .foregroundStyle(Theme.green)
                    }
                    Picker("القارئ", selection: $lastReciterID) {
                        ForEach(Reciter.all) { item in
                            Text(item.name).tag(item.id)
                        }
                    }
                    if lastSurahNumber > 0,
                       let surah = Surah.all.first(where: { $0.number == lastSurahNumber }) {
                        NavigationLink {
                            SurahDetailView(surah: surah, reciter: reciter)
                        } label: {
                            Label("آخر موضع: سورة \(surah.name)", systemImage: "bookmark.fill")
                                .foregroundStyle(Theme.green)
                        }
                    }
                }
                Section("السور") {
                    ForEach(filtered) { surah in
                        NavigationLink {
                            SurahDetailView(surah: surah, reciter: reciter)
                        } label: {
                            HStack(spacing: 12) {
                                Text("\(surah.number)")
                                    .font(.caption.bold())
                                    .frame(width: 34, height: 34)
                                    .background(Theme.green.opacity(0.12), in: Circle())
                                    .foregroundStyle(Theme.green)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("سورة \(surah.name)")
                                    Text("\(surah.ayahs) آية")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if player.mode == .surah, player.currentSurahNumber == surah.number {
                                    Image(systemName: player.isPlaying ? "speaker.wave.2.fill" : "pause.circle.fill")
                                        .foregroundStyle(Theme.gold)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("المصحف")
            .searchable(text: $searchText, prompt: "ابحث عن سورة")
        }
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

struct AdhkarView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        DhikrListView(title: "أذكار الصباح", items: AdhkarData.morning)
                    } label: {
                        Label("أذكار الصباح", systemImage: "sunrise.fill")
                    }
                    NavigationLink {
                        DhikrListView(title: "أذكار المساء", items: AdhkarData.evening)
                    } label: {
                        Label("أذكار المساء", systemImage: "sunset.fill")
                    }
                    NavigationLink {
                        DhikrListView(title: "أذكار بعد الصلاة", items: AdhkarData.afterPrayer)
                    } label: {
                        Label("أذكار بعد الصلاة", systemImage: "hand.raised.fill")
                    }
                    NavigationLink {
                        DhikrListView(title: "أدعية مختارة", items: AdhkarData.duas)
                    } label: {
                        Label("أدعية مختارة", systemImage: "heart.fill")
                    }
                    NavigationLink {
                        AsmaView()
                    } label: {
                        Label("أسماء الله الحسنى ومعانيها", systemImage: "sparkles")
                    }
                    NavigationLink {
                        HijriCalendarView()
                    } label: {
                        Label("التقويم الهجري والمناسبات وعدّاد رمضان", systemImage: "calendar")
                    }
                }
                Section("عن التطبيق") {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("وقف لله تعالى", systemImage: "moon.stars.fill")
                            .font(.headline)
                            .foregroundStyle(Theme.green)
                        Text("هذا التطبيق وقف لله تعالى، ومجاني بالكامل. لا إعلانات ولا أي طلب دفع، فاستخدمه وشاركه ولك الأجر بإذن الله.")
                            .font(.subheadline)
                    }
                    .padding(.vertical, 4)
                    Button {
                        ReviewPrompt.requestNow()
                    } label: {
                        Label("قيّم التطبيق", systemImage: "star.fill")
                    }
                    Text("تقييمك يساعد التطبيق يظهر لناس أكثر في المتجر، جزاك الله خيرًا.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("الأذكار والأدعية")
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

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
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
                    ZStack {
                        Circle()
                            .stroke(Theme.green.opacity(0.25), lineWidth: 2)
                            .frame(width: 260, height: 260)
                        Text("شمال")
                            .font(.caption.bold())
                            .offset(y: -115)
                        ZStack {
                            Image(systemName: "location.north.fill")
                                .font(.system(size: 90))
                                .foregroundStyle(Theme.green)
                            Image(systemName: "building.columns.fill")
                                .font(.title2)
                                .foregroundStyle(Theme.gold)
                                .offset(y: -86)
                        }
                        .frame(width: 260, height: 260)
                        .rotationEffect(.degrees(arrowRotation(bearing: bearing)))
                        .animation(.easeInOut(duration: 0.2), value: prayer.heading)
                    }
                    Text("\(Int(bearing.rounded()))° من الشمال")
                        .font(.title2.bold())
                        .foregroundStyle(Theme.green)
                    if prayer.heading == nil {
                        Text("البوصلة غير متاحة على هذا الجهاز، استخدم الدرجة مع بوصلة خارجية.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    } else {
                        Text("أدر الجوال حتى يشير السهم للأعلى، وحرّكه على شكل رقم 8 لمعايرة البوصلة إن لزم.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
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
        }
    }

    private func arrowRotation(bearing: Double) -> Double {
        guard let heading = prayer.heading else { return bearing }
        return bearing - heading
    }
}
