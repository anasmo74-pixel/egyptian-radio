import MediaPlayer
import SwiftUI

struct ContentView: View {
    @AppStorage("nightModeEnabled") private var nightModeEnabled = false

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("الرئيسية", systemImage: "radio.fill") }
            PrayerView()
                .tabItem { Label("الصلاة", systemImage: "clock.fill") }
            QuranView()
                .tabItem { Label("المصحف", systemImage: "book.fill") }
            AdhkarView()
                .tabItem { Label("الأذكار", systemImage: "hand.raised.fill") }
            QiblaView()
                .tabItem { Label("القبلة", systemImage: "location.north.fill") }
        }
        .tint(Theme.green)
        // الوضع الليلي الهادئ: مظهر داكن مريح للعين ليلًا.
        .preferredColorScheme(nightModeEnabled ? .dark : nil)
    }
}

struct HomeView: View {
    @AppStorage("nightModeEnabled") private var nightModeEnabled = false
    @EnvironmentObject private var player: RadioPlayer
    @EnvironmentObject private var prayer: PrayerService
    @State private var showingFavoritesOnly = false
    @State private var showingSleepPicker = false
    @State private var searchText = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    nextPrayerCard
                    nowPlayingCard
                    taraweehSection
                    nightSection
                    filterBar
                    stationSections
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

    private var sleepLabel: String {
        if let remaining = player.sleepMinutesRemaining {
            return "\(remaining) د"
        }
        return "النوم"
    }

    // MARK: - Next prayer

    private var nextPrayerCard: some View {
        VStack(spacing: 6) {
            Text(hijriDateString())
                .font(.subheadline.bold())
                .foregroundStyle(Theme.gold)
            if let next = prayer.nextPrayer {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    VStack(spacing: 2) {
                        Text("صلاة \(next.name) · \(timeString(next.date))")
                            .font(.title3.bold())
                            .foregroundStyle(.white)
                        Text(countdownString(to: next.date, from: context.date))
                            .font(.headline)
                            .foregroundStyle(.white.opacity(0.85))
                    }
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
        .background(Theme.green, in: RoundedRectangle(cornerRadius: 24))
    }

    // MARK: - Now playing

    private var nowPlayingCard: some View {
        VStack(spacing: 16) {
            Image(systemName: player.nowSymbol)
                .font(.system(size: 54))
                .foregroundStyle(Theme.gold)
                .padding(.top, 8)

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
                    StationRow(station: station)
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

#Preview {
    ContentView()
        .environmentObject(RadioPlayer())
        .environmentObject(PrayerService())
        .environment(\.layoutDirection, .rightToLeft)
}
