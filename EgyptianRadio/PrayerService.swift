import Combine
import CoreLocation
import Foundation
import UserNotifications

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
    @Published var adhkarAlertsEnabled: Bool {
        didSet { UserDefaults.standard.set(adhkarAlertsEnabled, forKey: "adhkarAlerts"); reschedule() }
    }
    @Published var afterPrayerAlertsEnabled: Bool {
        didSet { UserDefaults.standard.set(afterPrayerAlertsEnabled, forKey: "afterPrayerAlerts"); reschedule() }
    }

    private let manager = CLLocationManager()
    private var upcomingDays: [[PrayerTime]] = []
    private var lastFetchDay: Date?

    override init() {
        authorizationStatus = manager.authorizationStatus
        methodID = UserDefaults.standard.object(forKey: "prayerMethodID") as? Int ?? 4
        prayerAlertsEnabled = UserDefaults.standard.object(forKey: "prayerAlerts") as? Bool ?? true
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
        var days: [[PrayerTime]] = []
        for offset in 0..<7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: Date()) else { continue }
            if let times = await fetchDay(day, location: location) {
                days.append(times)
            }
        }
        guard let today = days.first else {
            errorMessage = "تعذّر جلب مواقيت الصلاة، تأكد من الإنترنت وحاول مرة أخرى."
            return
        }
        todayTimes = today
        upcomingDays = days
        tomorrowFajr = days.count > 1 ? days[1].first(where: { $0.name == "الفجر" })?.date : nil
        lastFetchDay = Date()
        reschedule()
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

            let now = Date()
            var scheduled = 0
            let limit = 60 // iOS allows 64 pending local notifications.

            for dayTimes in upcomingDays {
                for prayer in dayTimes where prayer.isPrayer {
                    if prayerAlertsEnabled, prayer.date > now, scheduled < limit {
                        addNotification(
                            id: "radio-prayer-\(Int(prayer.date.timeIntervalSince1970))",
                            title: "حان الآن وقت صلاة \(prayer.name)",
                            body: "حيّ على الصلاة، حيّ على الفلاح.",
                            date: prayer.date
                        )
                        scheduled += 1
                    }
                    if afterPrayerAlertsEnabled {
                        let afterDate = prayer.date.addingTimeInterval(15 * 60)
                        if afterDate > now, scheduled < limit {
                            addNotification(
                                id: "radio-after-\(Int(prayer.date.timeIntervalSince1970))",
                                title: "أذكار ما بعد صلاة \(prayer.name)",
                                body: "استغفر الله ثلاثًا، وسبّح الله ثلاثًا وثلاثين.",
                                date: afterDate
                            )
                            scheduled += 1
                        }
                    }
                }
                if adhkarAlertsEnabled {
                    if let fajr = dayTimes.first(where: { $0.name == "الفجر" }) {
                        let morning = fajr.date.addingTimeInterval(30 * 60)
                        if morning > now, scheduled < limit {
                            addNotification(
                                id: "radio-adhkar-morning-\(Int(morning.timeIntervalSince1970))",
                                title: "أذكار الصباح",
                                body: "ابدأ يومك بذكر الله، افتح التطبيق لقراءة أذكار الصباح.",
                                date: morning
                            )
                            scheduled += 1
                        }
                    }
                    if let asr = dayTimes.first(where: { $0.name == "العصر" }) {
                        let evening = asr.date.addingTimeInterval(30 * 60)
                        if evening > now, scheduled < limit {
                            addNotification(
                                id: "radio-adhkar-evening-\(Int(evening.timeIntervalSince1970))",
                                title: "أذكار المساء",
                                body: "اختم يومك بذكر الله، افتح التطبيق لقراءة أذكار المساء.",
                                date: evening
                            )
                            scheduled += 1
                        }
                    }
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
