import ActivityKit
import Combine
import CoreLocation
import Foundation
import UserNotifications
import WidgetKit

struct PrayerTime: Identifiable, Equatable {
    let name: String
    let date: Date
    let symbol: String
    var id: String { name + String(date.timeIntervalSince1970) }
    var isPrayer: Bool { name != "الشروق" }
}

struct CalculationMethod: Identifiable, Hashable {
    let id: Int
    let name: String
    static let all: [CalculationMethod] = [
        CalculationMethod(id: 4, name: "أم القرى · مكة المكرمة"),
        CalculationMethod(id: 3, name: "رابطة العالم الإسلامي"),
        CalculationMethod(id: 5, name: "الهيئة المصرية العامة للمساحة"),
        CalculationMethod(id: 2, name: "الجمعية الإسلامية لأمريكا الشمالية"),
        CalculationMethod(id: 1, name: "جامعة العلوم الإسلامية · كراتشي")
    ]
}

@MainActor
final class PrayerService: NSObject, ObservableObject {
    @Published private(set) var todayTimes: [PrayerTime] = []
    @Published private(set) var tomorrowFajr: Date?
    @Published private(set) var cityName: String?
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var authorizationStatus: CLAuthorizationStatus
    @Published private(set) var location: CLLocation?
    @Published private(set) var heading: CLLocationDirection?
    @Published private(set) var notificationsAuthorized = false

    @Published var methodID: Int {
        didSet {
            UserDefaults.standard.set(methodID, forKey: "prayerMethodID")
            if let location { Task { await fetchTimes(for: location) } }
        }
    }
    @Published var prayerAlertsEnabled: Bool {
        didSet { UserDefaults.standard.set(prayerAlertsEnabled, forKey: "prayerAlerts"); reschedule() }
    }
    /// تنبيه قبل الصلاة بخمس دقائق.
    @Published var prePrayerAlertsEnabled: Bool {
        didSet { UserDefaults.standard.set(prePrayerAlertsEnabled, forKey: "prePrayerAlerts"); reschedule() }
    }
    /// تشغيل الأذان بصوت المؤذن المختار عند دخول الوقت والتطبيق مفتوح.
    @Published var adhanEnabled: Bool {
        didSet { UserDefaults.standard.set(adhanEnabled, forKey: "adhanEnabled") }
    }
    @Published var selectedAdhanID: String {
        didSet { UserDefaults.standard.set(selectedAdhanID, forKey: "selectedAdhanID") }
    }
    @Published var kahfAlertEnabled: Bool {
        didSet { UserDefaults.standard.set(kahfAlertEnabled, forKey: "kahfAlert"); reschedule() }
    }
    @Published var duhaAlertEnabled: Bool {
        didSet { UserDefaults.standard.set(duhaAlertEnabled, forKey: "duhaAlert"); reschedule() }
    }
    @Published var qiyamAlertEnabled: Bool {
        didSet { UserDefaults.standard.set(qiyamAlertEnabled, forKey: "qiyamAlert"); reschedule() }
    }
    /// مؤقّت الصلاة على شاشة القفل (Live Activity).
    @Published var liveActivityEnabled: Bool {
        didSet {
            UserDefaults.standard.set(liveActivityEnabled, forKey: "liveActivityEnabled")
            if liveActivityEnabled { startLiveActivityIfNeeded() } else { stopLiveActivities() }
        }
    }
    @Published var adhkarAlertsEnabled: Bool {
        didSet { UserDefaults.standard.set(adhkarAlertsEnabled, forKey: "adhkarAlerts"); reschedule() }
    }
    @Published var afterPrayerAlertsEnabled: Bool {
        didSet { UserDefaults.standard.set(afterPrayerAlertsEnabled, forKey: "afterPrayerAlerts"); reschedule() }
    }

    private let manager = CLLocationManager()
    private var upcomingDays: [[PrayerTime]] = []
    private var yesterdayTimes: [PrayerTime] = []
    private var lastFetchDay: Date?
    private var adhanTimer: Timer?
    private var lastAnnouncedPrayerID: String?
    private var lastSnapshotKey: String?

    override init() {
        authorizationStatus = manager.authorizationStatus
        methodID = UserDefaults.standard.object(forKey: "prayerMethodID") as? Int ?? 4
        prayerAlertsEnabled = UserDefaults.standard.object(forKey: "prayerAlerts") as? Bool ?? true
        prePrayerAlertsEnabled = UserDefaults.standard.object(forKey: "prePrayerAlerts") as? Bool ?? true
        adhanEnabled = UserDefaults.standard.object(forKey: "adhanEnabled") as? Bool ?? true
        selectedAdhanID = UserDefaults.standard.string(forKey: "selectedAdhanID") ?? AdhanVoice.all[0].id
        liveActivityEnabled = UserDefaults.standard.object(forKey: "liveActivityEnabled") as? Bool ?? true
        kahfAlertEnabled = UserDefaults.standard.object(forKey: "kahfAlert") as? Bool ?? true
        duhaAlertEnabled = UserDefaults.standard.object(forKey: "duhaAlert") as? Bool ?? false
        qiyamAlertEnabled = UserDefaults.standard.object(forKey: "qiyamAlert") as? Bool ?? false
        adhkarAlertsEnabled = UserDefaults.standard.object(forKey: "adhkarAlerts") as? Bool ?? true
        afterPrayerAlertsEnabled = UserDefaults.standard.object(forKey: "afterPrayerAlerts") as? Bool ?? true
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        cityName = UserDefaults.standard.string(forKey: "lastCityName")
        if let lat = UserDefaults.standard.object(forKey: "lastLatitude") as? Double,
           let lon = UserDefaults.standard.object(forKey: "lastLongitude") as? Double {
            location = CLLocation(latitude: lat, longitude: lon)
        }
    }

    var nextPrayer: PrayerTime? {
        let now = Date()
        if let upcoming = todayTimes.first(where: { $0.isPrayer && $0.date > now }) {
            return upcoming
        }
        if let tomorrowFajr {
            return PrayerTime(name: "الفجر", date: tomorrowFajr, symbol: "sunrise.fill")
        }
        return nil
    }

    /// آخر صلاة دخل وقتها (الفائتة).
    var previousPrayer: PrayerTime? {
        let now = Date()
        let all = (yesterdayTimes + todayTimes).filter { $0.isPrayer && $0.date <= now }
        return all.max(by: { $0.date < $1.date })
    }

    var selectedAdhanVoice: AdhanVoice {
        AdhanVoice.voice(id: selectedAdhanID)
    }

    var qiblaBearing: Double? {
        guard let location else { return nil }
        let kaabaLat = 21.422487 * .pi / 180
        let kaabaLon = 39.826206 * .pi / 180
        let lat = location.coordinate.latitude * .pi / 180
        let lon = location.coordinate.longitude * .pi / 180
        let deltaLon = kaabaLon - lon
        let y = sin(deltaLon)
        let x = cos(lat) * tan(kaabaLat) - sin(lat) * cos(deltaLon)
        var bearing = atan2(y, x) * 180 / .pi
        if bearing < 0 { bearing += 360 }
        return bearing
    }

    func start() {
        startAdhanTimer()
        Task { await refreshNotificationStatus() }
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            manager.requestLocation()
        } else if let location {
            Task { await fetchTimes(for: location) }
        }
    }

    func refreshIfNeeded() {
        if let lastFetchDay, Calendar.current.isDateInToday(lastFetchDay), !todayTimes.isEmpty {
            reschedule()
            return
        }
        start()
    }

    func requestLocationPermission() {
        if authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            manager.requestLocation()
        }
    }

    func startHeading() {
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
    }

    func stopHeading() {
        manager.stopUpdatingHeading()
    }

    func requestNotificationPermission() {
        Task {
            let center = UNUserNotificationCenter.current()
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
            notificationsAuthorized = granted
            if granted { reschedule() }
        }
    }

    private func refreshNotificationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationsAuthorized = settings.authorizationStatus == .authorized
            || settings.authorizationStatus == .provisional
    }

    // MARK: - Fetch prayer times (Aladhan API, location sent only to fetch times)

    func fetchTimes(for location: CLLocation) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let calendar = Calendar.current
        var byOffset: [Int: [PrayerTime]] = [:]
        // أمس أيضًا حتى تظهر الصلاة الفائتة قبل فجر اليوم.
        for offset in -1..<7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: Date()) else { continue }
            if let times = await fetchDay(day, location: location) {
                byOffset[offset] = times
            }
        }
        guard byOffset[0] != nil else {
            errorMessage = "تعذّر جلب مواقيت الصلاة، تأكد من الإنترنت وحاول مرة أخرى."
            return
        }
        yesterdayTimes = byOffset[-1] ?? []
        todayTimes = byOffset[0] ?? []
        upcomingDays = (0..<7).compactMap { byOffset[$0] }
        tomorrowFajr = byOffset[1]?.first(where: { $0.name == "الفجر" })?.date
        lastFetchDay = Date()
        reschedule()
        updateWidgetSnapshot()
        startLiveActivityIfNeeded()
    }

    private func fetchDay(_ day: Date, location: CLLocation) async -> [PrayerTime]? {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MM-yyyy"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.aladhan.com"
        components.path = "/v1/timings/\(formatter.string(from: day))"
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(location.coordinate.latitude)),
            URLQueryItem(name: "longitude", value: String(location.coordinate.longitude)),
            URLQueryItem(name: "method", value: String(methodID))
        ]
        guard let url = components.url else { return nil }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            let decoded = try JSONDecoder().decode(AladhanResponse.self, from: data)
            let timings = decoded.data.timings
            let entries: [(String, String, String)] = [
                ("الفجر", timings.Fajr, "sunrise.fill"),
                ("الشروق", timings.Sunrise, "sun.max.fill"),
                ("الظهر", timings.Dhuhr, "sun.max.fill"),
                ("العصر", timings.Asr, "sun.min.fill"),
                ("المغرب", timings.Maghrib, "sunset.fill"),
                ("العشاء", timings.Isha, "moon.stars.fill")
            ]
            return entries.compactMap { name, value, symbol in
                guard let date = Self.parseTime(value, on: day) else { return nil }
                return PrayerTime(name: name, date: date, symbol: symbol)
            }
        } catch {
            return nil
        }
    }

    private static func parseTime(_ value: String, on day: Date) -> Date? {
        let clean = String(value.prefix(5))
        let parts = clean.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return nil }
        return Calendar.current.date(
            bySettingHour: parts[0], minute: parts[1], second: 0, of: day
        )
    }

    // MARK: - Local notifications (appear on the lock screen)

    private func reschedule() {
        guard !upcomingDays.isEmpty else { return }
        let center = UNUserNotificationCenter.current()
        Task {
            let settings = await center.notificationSettings()
            guard settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional else { return }
            notificationsAuthorized = true

            let pending = await center.pendingNotificationRequests()
            let ours = pending.map(\.identifier).filter { $0.hasPrefix("radio-") }
            center.removePendingNotificationRequests(withIdentifiers: ours)

            // نجمع كل التنبيهات ثم نرتبها زمنيًا ونأخذ أقرب 60
            // (حد iOS هو 64 تنبيهًا معلقًا)، حتى لا يضيع تنبيه قريب
            // بسبب تنبيهات أبعد منه.
            struct PendingAlert {
                let id: String
                let title: String
                let body: String
                let date: Date
            }
            var alerts: [PendingAlert] = []
            let now = Date()

            for dayTimes in upcomingDays {
                for prayer in dayTimes where prayer.isPrayer {
                    if prePrayerAlertsEnabled {
                        let preDate = prayer.date.addingTimeInterval(-5 * 60)
                        if preDate > now {
                            alerts.append(PendingAlert(
                                id: "radio-pre-\(Int(prayer.date.timeIntervalSince1970))",
                                title: "صلاة \(prayer.name) بعد 5 دقائق",
                                body: "استعد لصلاة \(prayer.name)، تقبل الله منا ومنك.",
                                date: preDate
                            ))
                        }
                    }
                    if prayerAlertsEnabled, prayer.date > now {
                        alerts.append(PendingAlert(
                            id: "radio-prayer-\(Int(prayer.date.timeIntervalSince1970))",
                            title: "حان الآن وقت صلاة \(prayer.name)",
                            body: "حيّ على الصلاة، حيّ على الفلاح.",
                            date: prayer.date
                        ))
                    }
                    if afterPrayerAlertsEnabled {
                        let afterDate = prayer.date.addingTimeInterval(15 * 60)
                        if afterDate > now {
                            alerts.append(PendingAlert(
                                id: "radio-after-\(Int(prayer.date.timeIntervalSince1970))",
                                title: "أذكار ما بعد صلاة \(prayer.name)",
                                body: "استغفر الله ثلاثًا، وسبّح الله ثلاثًا وثلاثين.",
                                date: afterDate
                            ))
                        }
                    }
                }
                if kahfAlertEnabled,
                   let fajr = dayTimes.first(where: { $0.name == "الفجر" }),
                   Calendar.current.component(.weekday, from: fajr.date) == 6 {
                    // الجمعة: تنبيه سورة الكهف بعد الفجر بساعة.
                    let kahfDate = fajr.date.addingTimeInterval(60 * 60)
                    if kahfDate > now {
                        alerts.append(PendingAlert(
                            id: "radio-kahf-\(Int(kahfDate.timeIntervalSince1970))",
                            title: "سورة الكهف · يوم الجمعة",
                            body: "من قرأ سورة الكهف يوم الجمعة أضاء له من النور ما بين الجمعتين.",
                            date: kahfDate
                        ))
                    }
                }
                if duhaAlertEnabled,
                   let sunrise = dayTimes.first(where: { $0.name == "الشروق" }) {
                    // الضحى بعد الشروق بنحو 25 دقيقة.
                    let duhaDate = sunrise.date.addingTimeInterval(25 * 60)
                    if duhaDate > now {
                        alerts.append(PendingAlert(
                            id: "radio-duha-\(Int(duhaDate.timeIntervalSince1970))",
                            title: "صلاة الضحى",
                            body: "صلاة الأوابين حين ترمض الفصال، ركعتان تجزئان عن صدقات يومك.",
                            date: duhaDate
                        ))
                    }
                }
                if adhkarAlertsEnabled {
                    if let fajr = dayTimes.first(where: { $0.name == "الفجر" }) {
                        let morning = fajr.date.addingTimeInterval(30 * 60)
                        if morning > now {
                            alerts.append(PendingAlert(
                                id: "radio-adhkar-morning-\(Int(morning.timeIntervalSince1970))",
                                title: "أذكار الصباح",
                                body: "ابدأ يومك بذكر الله، افتح التطبيق لقراءة أذكار الصباح.",
                                date: morning
                            ))
                        }
                    }
                    if let asr = dayTimes.first(where: { $0.name == "العصر" }) {
                        let evening = asr.date.addingTimeInterval(30 * 60)
                        if evening > now {
                            alerts.append(PendingAlert(
                                id: "radio-adhkar-evening-\(Int(evening.timeIntervalSince1970))",
                                title: "أذكار المساء",
                                body: "اختم يومك بذكر الله، افتح التطبيق لقراءة أذكار المساء.",
                                date: evening
                            ))
                        }
                    }
                }
            }

            if qiyamAlertEnabled {
                // قيام الليل: بداية الثلث الأخير من الليل
                // (من المغرب إلى فجر اليوم التالي).
                for index in upcomingDays.indices.dropLast() {
                    guard let maghrib = upcomingDays[index].first(where: { $0.name == "المغرب" }),
                          let nextFajr = upcomingDays[index + 1].first(where: { $0.name == "الفجر" })
                    else { continue }
                    let nightLength = nextFajr.date.timeIntervalSince(maghrib.date)
                    let qiyamDate = maghrib.date.addingTimeInterval(nightLength * 2 / 3)
                    if qiyamDate > now {
                        alerts.append(PendingAlert(
                            id: "radio-qiyam-\(Int(qiyamDate.timeIntervalSince1970))",
                            title: "قيام الليل · الثلث الأخير",
                            body: "ينزل ربنا إلى السماء الدنيا فيقول: من يدعوني فأستجيب له؟",
                            date: qiyamDate
                        ))
                    }
                }
            }

            for alert in alerts.sorted(by: { $0.date < $1.date }).prefix(60) {
                addNotification(id: alert.id, title: alert.title, body: alert.body, date: alert.date)
            }
        }
    }

    // MARK: - Adhan at prayer time (app open)

    /// يفحص كل 15 ثانية؛ إذا دخل وقت صلاة والتطبيق مفتوح يُشغَّل الأذان
    /// بصوت المؤذن المختار. تنبيه شاشة القفل نفسه بصوت النظام الافتراضي،
    /// لأن iOS يشترط ملف صوت مضمّنًا لا يتجاوز 30 ثانية، ولا نضمّن
    /// تسجيلات مؤذنين محمية الحقوق داخل التطبيق.
    private func startAdhanTimer() {
        guard adhanTimer == nil else { return }
        adhanTimer = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.checkAdhanTime() }
        }
    }

    private func checkAdhanTime() {
        updateWidgetSnapshot()
        guard adhanEnabled else { return }
        let now = Date()
        let all = (yesterdayTimes + todayTimes).filter { $0.isPrayer }
        guard let due = all.last(where: {
            $0.date <= now && now.timeIntervalSince($0.date) < 90
        }) else { return }
        let key = "\(due.name)-\(Int(due.date.timeIntervalSince1970))"
        guard lastAnnouncedPrayerID != key else { return }
        lastAnnouncedPrayerID = key
        AdhanPlayer.shared.play(selectedAdhanVoice)
    }

    // MARK: - Widget snapshot & Live Activity

    func updateWidgetSnapshot() {
        // لا نعيد تحميل الـWidget إلا إذا تغيرت البيانات فعليًا.
        let key = "\(previousPrayer?.name ?? "")|\(nextPrayer?.name ?? "")|\(Int(nextPrayer?.date.timeIntervalSince1970 ?? 0))|\(cityName ?? "")"
        guard key != lastSnapshotKey else { return }
        lastSnapshotKey = key
        let snapshot = PrayerWidgetSnapshot(
            cityName: cityName,
            previousName: previousPrayer?.name,
            previousDate: previousPrayer?.date,
            nextName: nextPrayer?.name,
            nextDate: nextPrayer?.date,
            updatedAt: Date()
        )
        PrayerSharedStore.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// يبدأ مؤقّت الصلاة على شاشة القفل إذا كانت الصلاة القادمة
    /// خلال 3 ساعات ولم يكن هناك مؤقّت يعمل.
    func startLiveActivityIfNeeded() {
        guard liveActivityEnabled, #available(iOS 16.1, *) else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        guard let next = nextPrayer,
              next.date.timeIntervalSinceNow > 0,
              next.date.timeIntervalSinceNow < 3 * 3600 else { return }
        guard Activity<PrayerActivityAttributes>.activities.isEmpty else { return }

        let attributes = PrayerActivityAttributes(cityName: cityName)
        let state = PrayerActivityAttributes.ContentState(
            previousName: previousPrayer?.name,
            previousDate: previousPrayer?.date,
            nextName: next.name,
            nextDate: next.date,
            dua: RotatingDuas.dua(at: Date())
        )
        do {
            if #available(iOS 16.2, *) {
                _ = try Activity<PrayerActivityAttributes>.request(
                    attributes: attributes,
                    content: ActivityContent(state: state, staleDate: next.date),
                    pushType: nil
                )
            } else {
                _ = try Activity<PrayerActivityAttributes>.request(
                    attributes: attributes,
                    contentState: state,
                    pushType: nil
                )
            }
        } catch {
            // Live Activity ميزة إضافية؛ فشلها لا يؤثر على باقي التطبيق.
        }
    }

    func stopLiveActivities() {
        guard #available(iOS 16.1, *) else { return }
        Task {
            for activity in Activity<PrayerActivityAttributes>.activities {
                if #available(iOS 16.2, *) {
                    await activity.end(nil, dismissalPolicy: .immediate)
                } else {
                    await activity.end(dismissalPolicy: .immediate)
                }
            }
        }
    }

    private func addNotification(id: String, title: String, body: String, date: Date) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute], from: date
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    private func updateCity(for location: CLLocation) {
        let geocoder = CLGeocoder()
        geocoder.reverseGeocodeLocation(location, preferredLocale: Locale(identifier: "ar")) { [weak self] placemarks, _ in
            Task { @MainActor in
                if let city = placemarks?.first?.locality ?? placemarks?.first?.administrativeArea {
                    self?.cityName = city
                    UserDefaults.standard.set(city, forKey: "lastCityName")
                }
            }
        }
    }
}

extension PrayerService: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            authorizationStatus = manager.authorizationStatus
            if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
                manager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let newLocation = locations.last else { return }
        Task { @MainActor in
            let moved = location.map { $0.distance(from: newLocation) > 5000 } ?? true
            location = newLocation
            UserDefaults.standard.set(newLocation.coordinate.latitude, forKey: "lastLatitude")
            UserDefaults.standard.set(newLocation.coordinate.longitude, forKey: "lastLongitude")
            updateCity(for: newLocation)
            if moved || todayTimes.isEmpty {
                await fetchTimes(for: newLocation)
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        Task { @MainActor in
            heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            if todayTimes.isEmpty, location == nil {
                errorMessage = "تعذّر تحديد الموقع، تأكد من تفعيل خدمات الموقع."
            }
        }
    }
}

private struct AladhanResponse: Decodable {
    struct DataBlock: Decodable {
        struct Timings: Decodable {
            let Fajr: String
            let Sunrise: String
            let Dhuhr: String
            let Asr: String
            let Maghrib: String
            let Isha: String
        }
        let timings: Timings
    }
    let data: DataBlock
}
