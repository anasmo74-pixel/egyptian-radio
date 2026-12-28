import AVKit
import MediaPlayer
import SwiftUI

struct ContentView: View {
    @AppStorage("nightModeEnabled") private var nightModeEnabled = false
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem { Label("الرئيسية", systemImage: "radio.fill") }
                .tag(0)
            PrayerView()
                .tabItem { Label("الصلاة", systemImage: "clock.fill") }
                .tag(1)
            QuranView()
                .tabItem { Label("المصحف", systemImage: "book.fill") }
                .tag(2)
            AdhkarView()
                .tabItem { Label("الأذكار", systemImage: "hand.raised.fill") }
                .tag(3)
            QiblaView()
                .tabItem { Label("القبلة", systemImage: "location.north.fill") }
                .tag(4)
        }
        .onReceive(NotificationCenter.default.publisher(for: .openAdhkarTab)) { _ in
            selectedTab = 3
        }
        .tint(Theme.green)
        // الوضع الليلي الهادئ: مظهر داكن مريح للعين ليلًا.
        .preferredColorScheme(nightModeEnabled ? .dark : nil)
    }
}

struct HomeView: View {
    @AppStorage("nightModeEnabled") private var nightModeEnabled = false
    @AppStorage("interfaceMode") private var interfaceModeRaw = InterfaceMode.full.rawValue
    @EnvironmentObject private var player: RadioPlayer
    @EnvironmentObject private var prayer: PrayerService
    @State private var showingSettings = false
    @State private var videoStation: Station?
    @State private var showingFavoritesOnly = false
    @State private var showingSleepPicker = false
    @State private var searchText = ""
    @State private var smartDestination: String?

    private var interfaceMode: InterfaceMode {
        InterfaceMode(rawValue: interfaceModeRaw) ?? .full
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    HomeHeaderCard()
                    SmartCardsView { id in smartDestination = id }
                    nowPlayingCard
                    if interfaceMode == .full {
                        PrayerTimelineView()
                        haramainSection
                        taraweehSection
                        nightSection
                        filterBar
                        stationSections
                    } else {
                        simpleShortcuts
                    }
                    waqfFooter
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("راديو مصر")
            .searchable(text: $searchText, prompt: "ابحث عن محطة")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSleepPicker = true
                    } label: {
                        Label(sleepLabel, systemImage: "moon.zzz.fill")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Label("الإعدادات", systemImage: "gearshape.fill")
                    }
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .sheet(isPresented: Binding(
                get: { smartDestination != nil },
                set: { if !$0 { smartDestination = nil } }
            )) {
                smartDestinationView
            }
            .fullScreenCover(item: $videoStation) { station in
                LiveVideoView(station: station)
            }
            .confirmationDialog("مؤقّت النوم", isPresented: $showingSleepPicker, titleVisibility: .visible) {
                ForEach([15, 30, 45, 60, 90], id: \.self) { minutes in
                    Button("بعد \(minutes) دقيقة") { player.setSleepTimer(minutes: minutes) }
                }
                if player.sleepMinutesRemaining != nil {
                    Button("إلغاء المؤقّت", role: .destructive) { player.setSleepTimer(minutes: nil) }
                }
                Button("إلغاء", role: .cancel) {}
            }
            .onAppear { prayer.refreshIfNeeded() }
        }
    }

    @MainActor
    private var sleepLabel: String {
        if let remaining = player.sleepMinutesRemaining {
            return "\(remaining) د"
        }
        return "النوم"
    }

    /// وجهة البطاقة الذكية المضغوطة.
    @ViewBuilder
    private var smartDestinationView: some View {
        NavigationStack {
            Group {
                switch smartDestination {
                case "morning":
                    AzkarListView(title: "أذكار الصباح", items: AdhkarData.morning)
                case "evening":
                    AzkarListView(title: "أذكار المساء", items: AdhkarData.evening)
                case "kahf":
                    if let kahf = Surah.all.first(where: { $0.number == 18 }) {
                        SurahDetailView(surah: kahf, reciter: Reciter.all[0])
                    } else {
                        AzkarSectionsView()
                    }
                default:
                    DuaCardView()
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("إغلاق") { smartDestination = nil }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    /// اختصارات الوضع المبسّط الهادئ.
    private var simpleShortcuts: some View {
        VStack(spacing: 12) {
            Button {
                player.playQuranRadio()
            } label: {
                Label("إذاعة القرآن الكريم من القاهرة", systemImage: "radio.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.green)

            HStack(spacing: 12) {
                NavigationLink {
                    MushafPaperView()
                } label: {
                    Label("المصحف", systemImage: "book.fill")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.bordered)
                NavigationLink {
                    AzkarSectionsView()
                } label: {
                    Label("الأذكار", systemImage: "hand.raised.fill")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.bordered)
            }
            .tint(Theme.green)

            Button {
                interfaceModeRaw = InterfaceMode.full.rawValue
            } label: {
                Label("التبديل إلى الوضع الكامل", systemImage: "square.grid.2x2.fill")
                    .font(.subheadline)
            }
        }
    }

    // MARK: - Now playing

    private var nowPlayingCard: some View {
        VStack(spacing: 16) {
            Image(player.nowArtworkName)
                .resizable()
                .scaledToFill()
                .frame(width: 168, height: 168)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(radius: 6, y: 3)
                .padding(.top, 8)
                .accessibilityLabel(player.nowTitle)

            VStack(spacing: 4) {
                Text(player.nowTitle)
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                Text(player.nowSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            if player.isBuffering {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("جارٍ التحميل…")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } else if player.isPlaying {
                Label(player.isLive ? "يبث الآن مباشرة" : "يُشغَّل الآن",
                      systemImage: "dot.radiowaves.left.and.right")
                    .font(.footnote.bold())
                    .foregroundStyle(Theme.green)
            }

            if let error = player.errorMessage {
                VStack(spacing: 8) {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                    Button("إعادة المحاولة") { player.retry() }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.green)
                }
            }

            if !player.isLive, player.duration > 0 {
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

            HStack(spacing: 28) {
                Button { player.previous() } label: {
                    Image(systemName: "backward.fill").font(.title2)
                }
                Button { player.togglePlayPause() } label: {
                    ZStack {
                        Circle().fill(Theme.green).frame(width: 84, height: 84)
                        if player.isBuffering {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 34, weight: .bold))
                                .foregroundStyle(.white)
                        }
                    }
                }
                .accessibilityLabel(player.isPlaying ? "إيقاف" : "تشغيل")
                Button { player.next() } label: {
                    Image(systemName: "forward.fill").font(.title2)
                }
            }
            .foregroundStyle(Theme.green)

            VolumeView()
                .frame(height: 32)
                .padding(.horizontal, 8)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
    }

    private func durationString(_ seconds: Double) -> String {
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    // MARK: - Haramain live video

    /// بث الحرمين فيديو وصوت داخل التطبيق، مع خيار الصوت فقط.
    private var haramainSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("بث الحرمين مباشرة · فيديو وصوت")
                .font(.headline)
                .foregroundStyle(Theme.green)
            ForEach(haramainStations) { station in
                HStack(spacing: 12) {
                    Image(station.artworkName)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 56, height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(station.name).font(.body.weight(.semibold))
                        Text(station.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(spacing: 6) {
                        Button {
                            videoStation = station
                        } label: {
                            Label("فيديو", systemImage: "play.rectangle.fill")
                                .font(.caption.bold())
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.green)
                        Button {
                            player.play(station)
                        } label: {
                            Label("صوت فقط", systemImage: "speaker.wave.2.fill")
                                .font(.caption)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    private var haramainStations: [Station] {
        ["makkah-live", "madinah-live"].compactMap { id in
            Station.all.first(where: { $0.id == id })
        }
    }

    // MARK: - Taraweeh live (Ramadan)

    /// بث صلاة التراويح في رمضان من أشهر الأماكن.
    /// الحرم المكي والمسجد النبوي عبر قناتي القرآن والسنة،
    /// وإذاعة القرآن الكريم من القاهرة التي تنقل تراويح الجامع الأزهر.
    /// البث يعمل طوال العام، والتراويح تُنقل في رمضان بعد العشاء
    /// بتوقيت كل مكان.
    private var taraweehSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("صلاة التراويح في رمضان · بث مباشر")
                .font(.headline)
                .foregroundStyle(Theme.green)
            Text("تُنقل التراويح والقيام في رمضان بعد صلاة العشاء بتوقيت كل مكان، والبث نفسه يعمل طوال العام.")
                .font(.caption)
                .foregroundStyle(.secondary)
            VStack(spacing: 0) {
                ForEach(taraweehStations) { station in
                    HStack(spacing: 8) {
                        StationRow(station: station)
                        if station.videoURL != nil {
                            Button {
                                videoStation = station
                            } label: {
                                Label("فيديو", systemImage: "play.rectangle.fill")
                                    .font(.caption.bold())
                            }
                            .buttonStyle(.bordered)
                            .padding(.trailing, 12)
                        }
                    }
                    if station.id != taraweehStations.last?.id {
                        Divider().padding(.leading, 56)
                    }
                }
            }
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private var taraweehStations: [Station] {
        ["makkah-live", "madinah-live", "quran-cairo"].compactMap { id in
            Station.all.first(where: { $0.id == id })
        }
    }

    // MARK: - Night mode & sleep on Quran radio

    private var nightSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("الوضع الليلي الهادئ")
                .font(.headline)
                .foregroundStyle(Theme.green)
            Toggle("مظهر داكن مريح للعين", isOn: $nightModeEnabled)
            Button {
                player.playQuranRadio()
                player.setSleepTimer(minutes: 30)
                nightModeEnabled = true
            } label: {
                Label("النوم على إذاعة القرآن الكريم (إيقاف بعد 30 دقيقة)",
                      systemImage: "moon.zzz.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.green)
            Text("يشغّل إذاعة القرآن الكريم من القاهرة ويفعّل الوضع الليلي، ويتوقف الصوت تلقائيًا بعد نصف ساعة.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Stations

    private var filterBar: some View {
        Picker("عرض المحطات", selection: $showingFavoritesOnly) {
            Text("كل المحطات").tag(false)
            Text("المفضلة").tag(true)
        }
        .pickerStyle(.segmented)
    }

    @MainActor
    private var visibleStations: [Station] {
        var stations = showingFavoritesOnly ? player.favoriteStations : Station.all
        if !searchText.isEmpty {
            stations = stations.filter {
                $0.name.contains(searchText) || $0.subtitle.contains(searchText)
            }
        }
        return stations
    }

    @ViewBuilder
    private var stationSections: some View {
        if visibleStations.isEmpty {
            UnavailableView(
                title: showingFavoritesOnly ? "لا توجد محطات مفضلة" : "لا توجد نتائج",
                symbol: showingFavoritesOnly ? "heart" : "magnifyingglass",
                message: showingFavoritesOnly
                    ? "اضغط على القلب بجانب أي محطة لإضافتها هنا."
                    : "جرّب كلمة بحث أخرى."
            )
            .padding(.top, 24)
        } else {
            ForEach(Station.categories, id: \.self) { category in
                let stations = visibleStations.filter { $0.category == category }
                if !stations.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(category)
                            .font(.headline)
                            .foregroundStyle(Theme.green)
                        stationList(stations)
                    }
                }
            }
        }
    }

    private func stationList(_ stations: [Station]) -> some View {
        VStack(spacing: 0) {
            ForEach(stations) { station in
                StationRow(station: station)
                if station.id != stations.last?.id {
                    Divider().padding(.leading, 56)
                }
            }
        }
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Waqf footer

    private var waqfFooter: some View {
        VStack(spacing: 6) {
            Label("وقف لله تعالى", systemImage: "moon.stars.fill")
                .font(.headline)
                .foregroundStyle(Theme.green)
            Text("هذا التطبيق وقف لله تعالى، ومجاني بالكامل. لا إعلانات ولا أي طلب دفع، فاستخدمه وشاركه ولك الأجر بإذن الله.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Theme.gold.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct StationRow: View {
    @EnvironmentObject private var player: RadioPlayer
    let station: Station

    var body: some View {
        HStack(spacing: 12) {
            Button {
                player.play(station)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: station.symbol)
                        .font(.title3)
                        .foregroundStyle(Theme.green)
                        .frame(width: 36, height: 36)
                        .background(Theme.green.opacity(0.12),
                                    in: RoundedRectangle(cornerRadius: 10))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(station.name)
                            .font(.body.weight(isCurrent ? .bold : .regular))
                            .foregroundStyle(.primary)
                        Text(station.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if isCurrent && player.isPlaying {
                        Image(systemName: "speaker.wave.2.fill")
                            .foregroundStyle(Theme.gold)
                    } else if isCurrent {
                        Image(systemName: "pause.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                player.toggleFavorite(station)
            } label: {
                Image(systemName: player.isFavorite(station) ? "heart.fill" : "heart")
                    .foregroundStyle(player.isFavorite(station) ? .red : .secondary)
            }
            .accessibilityLabel(player.isFavorite(station) ? "إزالة من المفضلة" : "إضافة إلى المفضلة")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    @MainActor
    private var isCurrent: Bool {
        player.mode == .radio && player.currentStation.id == station.id
    }
}

/// System volume slider (controls the device volume).
private struct VolumeView: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView {
        let view = MPVolumeView(frame: .zero)
        view.showsRouteButton = true
        return view
    }

    func updateUIView(_ uiView: MPVolumeView, context: Context) {}
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(RadioPlayer.shared)
            .environmentObject(PrayerService())
            .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - الإعدادات

struct SettingsView: View {
    @EnvironmentObject private var prayer: PrayerService
    @Environment(\.dismiss) private var dismiss
    @AppStorage("nightModeEnabled") private var nightModeEnabled = false
    @AppStorage("interfaceMode") private var interfaceModeRaw = InterfaceMode.full.rawValue
    @ObservedObject private var adhanPlayer = AdhanPlayer.shared

    var body: some View {
        NavigationStack {
            List {
                Section("شاشة القفل والويدجتات") {
                    Toggle("مؤقّت الصلاة على شاشة القفل", isOn: $prayer.liveActivityEnabled)
                    Text("اختياري ولا يعمل إلا إذا فعّلته بنفسك. يظهر عدّاد الصلاة القادمة ودعاء عندما تقترب الصلاة (خلال 3 ساعات) والتطبيق مفتوح.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text("لإضافة ويدجت: اضغط مطولًا على الشاشة الرئيسية أو شاشة القفل، ثم +، وابحث عن «راديو مصر». ستجد ويدجتات مستقلة: مواقيت الصلاة، دعاء، آية اليوم، ذكر وأذكار، هجري ورمضان، واستمع الآن، بأحجام وأشكال متعددة.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("التنبيهات") {
                    if !prayer.notificationsAuthorized {
                        Button {
                            prayer.requestNotificationPermission()
                        } label: {
                            Label("تفعيل الإشعارات", systemImage: "bell.fill")
                        }
                    }
                    Toggle("تنبيه عند كل صلاة", isOn: $prayer.prayerAlertsEnabled)
                    Toggle("تنبيه قبل الصلاة بـ5 دقائق", isOn: $prayer.prePrayerAlertsEnabled)
                    Toggle("إشعار ذكر الصباح", isOn: $prayer.morningDhikrAlertEnabled)
                    Toggle("إشعار ذكر المساء", isOn: $prayer.eveningDhikrAlertEnabled)
                    Toggle("ذكر بعد كل صلاة (بعد 15 دقيقة)", isOn: $prayer.afterPrayerAlertsEnabled)
                    Toggle("سورة الكهف يوم الجمعة", isOn: $prayer.kahfAlertEnabled)
                    Toggle("صلاة الضحى", isOn: $prayer.duhaAlertEnabled)
                    Toggle("قيام الليل (الثلث الأخير)", isOn: $prayer.qiyamAlertEnabled)
                    Picker("أسلوب الإشعارات", selection: $prayer.notificationStyle) {
                        Text("صوت").tag("sound")
                        Text("اهتزاز فقط").tag("vibrate")
                        Text("صامت").tag("silent")
                    }
                    Picker("حد الإشعارات في اليوم", selection: $prayer.maxNotificationsPerDay) {
                        Text("5 إشعارات").tag(5)
                        Text("8 إشعارات").tag(8)
                        Text("12 إشعارًا").tag(12)
                    }
                    Text("إشعارات لطيفة بعناوين هادئة، تحترم وضع التركيز، ولا إشعارات ليلية مزعجة إلا الفجر وقيام الليل إن فعّلتهما. الاهتزاز يتبع إعدادات جهازك.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("التكبير عند دخول الوقت") {
                    Toggle("تشغيل التكبير عند دخول الوقت", isOn: $prayer.adhanEnabled)
                    Picker("صوت التكبير (المؤذن)", selection: $prayer.selectedAdhanID) {
                        ForEach(AdhanVoice.all) { voice in
                            Text(voice.name).tag(voice.id)
                        }
                    }
                    Button {
                        adhanPlayer.togglePreview(prayer.selectedAdhanVoice)
                    } label: {
                        Label(adhanPlayer.isPlaying ? "إيقاف التكبير" : "اسمع التكبير",
                              systemImage: adhanPlayer.isPlaying ? "stop.circle.fill" : "play.circle.fill")
                    }
                    Text("١٣ مؤذنًا بأصوات مختلفة: الحرمان والأقصى ومصر وحلب، ومشاري راشد العفاسي وأحمد النفيس ومنصور الزهراني ومصطفى أوزجان من تركيا وغيرهم. عند دخول الوقت يشتغل تكبير قصير «الله أكبر» فقط بصوت المؤذن اللي تختاره والتطبيق مفتوح — لا أذان كامل. تنبيه شاشة القفل والتطبيق مغلق بصوت النظام.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("الصلاة والموقع") {
                    Picker("طريقة الحساب", selection: $prayer.methodID) {
                        ForEach(CalculationMethod.all) { method in
                            Text(method.name).tag(method.id)
                        }
                    }
                    if let city = prayer.cityName {
                        LabeledContent("المدينة", value: city)
                    }
                    Button {
                        prayer.requestLocationPermission()
                        prayer.start()
                    } label: {
                        Label("تحديث الموقع والمواقيت", systemImage: "location.fill")
                    }
                }

                Section("المظهر") {
                    Picker("وضع الواجهة", selection: $interfaceModeRaw) {
                        ForEach(InterfaceMode.allCases) { mode in
                            Text(mode.title).tag(mode.rawValue)
                        }
                    }
                    Text((InterfaceMode(rawValue: interfaceModeRaw) ?? .full).detail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Toggle("الوضع الليلي الهادئ", isOn: $nightModeEnabled)
                }

                Section("عن التطبيق") {
                    Label("وقف لله تعالى", systemImage: "moon.stars.fill")
                        .foregroundStyle(Theme.green)
                    Text("هذا التطبيق وقف لله تعالى، ومجاني بالكامل. لا إعلانات ولا أي طلب دفع.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    LabeledContent("الإصدار", value: appVersion)
                }
            }
            .navigationTitle("الإعدادات")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("تم") { dismiss() }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "2"
        return "\(version) (\(build))"
    }
}

// MARK: - بث فيديو مباشر داخل التطبيق (الحرمين والتراويح)

struct LiveVideoView: View {
    @EnvironmentObject private var player: RadioPlayer
    @Environment(\.dismiss) private var dismiss
    let station: Station
    @State private var videoPlayer: AVPlayer?
    @State private var failed = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if let videoPlayer {
                    VideoPlayer(player: videoPlayer)
                        .aspectRatio(16 / 9, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.black.opacity(0.85))
                            .aspectRatio(16 / 9, contentMode: .fit)
                        if failed {
                            VStack(spacing: 8) {
                                Image(systemName: "wifi.slash")
                                    .font(.title)
                                    .foregroundStyle(.white)
                                Text("تعذّر تحميل البث، تأكد من الإنترنت وحاول مرة أخرى.")
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                    .multilineTextAlignment(.center)
                                Button("إعادة المحاولة") { start() }
                                    .buttonStyle(.borderedProminent)
                                    .tint(Theme.green)
                            }
                            .padding()
                        } else {
                            ProgressView().tint(.white)
                        }
                    }
                }

                VStack(spacing: 4) {
                    Text(station.name)
                        .font(.title3.bold())
                        .foregroundStyle(Theme.green)
                    Text(station.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Label("بث مباشر فيديو وصوت داخل التطبيق", systemImage: "dot.radiowaves.left.and.right")
                        .font(.footnote.bold())
                        .foregroundStyle(Theme.gold)
                }

                Button {
                    // الصوت فقط: نغلق الفيديو ونشغّل المحطة في الخلفية.
                    dismiss()
                    player.play(station)
                } label: {
                    Label("الاستماع صوتًا فقط في الخلفية", systemImage: "speaker.wave.2.fill")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
                .tint(Theme.green)

                Spacer()
            }
            .padding()
            .navigationTitle("بث مباشر")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("إغلاق") { dismiss() }
                }
            }
            .onAppear { start() }
            .onDisappear {
                videoPlayer?.pause()
                videoPlayer = nil
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    @MainActor
    private func start() {
        failed = false
        guard let url = station.videoURL else {
            failed = true
            return
        }
        // إيقاف صوت الراديو حتى لا يتداخل مع صوت الفيديو.
        if player.isPlaying || player.isBuffering {
            player.pause()
        }
        let item = AVPlayerItem(url: url)
        let avPlayer = AVPlayer(playerItem: item)
        avPlayer.allowsExternalPlayback = true
        videoPlayer = avPlayer
        avPlayer.play()
        // إن لم يبدأ التشغيل خلال 12 ثانية نعرض إعادة المحاولة.
        DispatchQueue.main.asyncAfter(deadline: .now() + 12) {
            if let current = videoPlayer, current.timeControlStatus == .paused,
               current.currentItem?.status == .failed {
                failed = true
                videoPlayer = nil
            }
        }
    }
}
