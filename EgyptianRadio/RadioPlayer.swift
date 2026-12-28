import AVFoundation
import Combine
import MediaPlayer
import UIKit

extension Notification.Name {
    static let openAdhkarTab = Notification.Name("openAdhkarTab")
}

@MainActor
final class RadioPlayer: ObservableObject {
    static let shared = RadioPlayer()

    enum Mode { case radio, surah }

    @Published private(set) var mode: Mode = .radio
    @Published private(set) var currentStation: Station = Station.all[0]
    @Published private(set) var nowTitle: String = Station.all[0].name
    @Published private(set) var nowSubtitle: String = Station.all[0].subtitle
    @Published private(set) var nowSymbol: String = Station.all[0].symbol
    @Published private(set) var nowArtworkName: String = Station.all[0].artworkName
    @Published private(set) var currentSurahNumber: Int?
    @Published private(set) var currentReciterID: String?
    @Published private(set) var isPlaying = false
    @Published private(set) var isBuffering = false
    @Published private(set) var errorMessage: String?
    @Published var favorites: Set<String> = []
    @Published private(set) var sleepMinutesRemaining: Int?
    @Published private(set) var currentTime: Double = 0
    @Published private(set) var duration: Double = 0

    var isLive: Bool { mode == .radio }

    private var player: AVPlayer?
    private var currentURL: URL = Station.all[0].streamURL
    private var statusObserver: NSKeyValueObservation?
    private var timeControlObserver: NSKeyValueObservation?
    private var timeObserver: Any?
    private var sleepTimer: Timer?
    private var sleepEndDate: Date?
    private var didRetry = false

    private let favoritesKey = "favoriteStationIDs"
    private let lastStationKey = "lastStationID"

    init() {
        if let saved = UserDefaults.standard.array(forKey: favoritesKey) as? [String] {
            favorites = Set(saved)
        }
        if let lastID = UserDefaults.standard.string(forKey: lastStationKey),
           let station = Station.all.first(where: { $0.id == lastID }) {
            currentStation = station
            nowTitle = station.name
            nowSubtitle = station.subtitle
            nowSymbol = station.symbol
            nowArtworkName = station.artworkName
            currentURL = station.streamURL
        }
        configureAudioSession()
        configureRemoteCommands()
    }

    // MARK: - Radio playback

    func play(_ station: Station) {
        if mode == .radio, station.id == currentStation.id, player != nil {
            togglePlayPause()
            return
        }
        mode = .radio
        currentStation = station
        currentSurahNumber = nil
        currentReciterID = nil
        nowTitle = station.name
        nowSubtitle = station.subtitle
        nowSymbol = station.symbol
        nowArtworkName = station.artworkName
        currentURL = station.streamURL
        UserDefaults.standard.set(station.id, forKey: lastStationKey)
        didRetry = false
        startStream()
    }

    /// تشغيل إذاعة القرآن الكريم مباشرة (لأتمتة بلوتوث العربية).
    func playQuranRadio() {
        let quran = Station.all[0]
        if mode == .radio, currentStation.id == quran.id {
            if isPlaying || isBuffering { return }
            if player != nil { resume(); return }
        }
        mode = .radio
        currentStation = quran
        currentSurahNumber = nil
        currentReciterID = nil
        nowTitle = quran.name
        nowSubtitle = quran.subtitle
        nowSymbol = quran.symbol
        nowArtworkName = quran.artworkName
        currentURL = quran.streamURL
        didRetry = false
        startStream()
    }

    /// روابط egyptianradio:// من الاختصارات والويدجتات.
    func handle(url: URL) {
        guard url.scheme == "egyptianradio" else { return }
        switch url.host {
        case "play-quran":
            playQuranRadio()
        case "adhkar":
            NotificationCenter.default.post(name: .openAdhkarTab, object: nil)
        default:
            break
        }
    }

    // MARK: - Surah playback

    func playSurah(number: Int, name: String, reciter: Reciter) {
        if mode == .surah, currentSurahNumber == number, currentReciterID == reciter.id, player != nil {
            togglePlayPause()
            return
        }
        mode = .surah
        currentSurahNumber = number
        currentReciterID = reciter.id
        nowTitle = "سورة \(name)"
        nowSubtitle = reciter.name
        nowSymbol = "book.fill"
        nowArtworkName = "ArtworkReciters"
        currentURL = reciter.surahURL(number)
        currentTime = 0
        duration = 0
        UserDefaults.standard.set(number, forKey: "lastSurahNumber")
        UserDefaults.standard.set(reciter.id, forKey: "lastReciterID")
        didRetry = false
        startStream()
    }

    func togglePlayPause() {
        if isPlaying || isBuffering {
            pause()
        } else if player == nil {
            startStream()
        } else {
            resume()
        }
    }

    func retry() {
        didRetry = false
        startStream()
    }

    private func startStream() {
        errorMessage = nil
        isBuffering = true
        currentTime = 0
        if mode == .radio { duration = 0 }

        let item = AVPlayerItem(url: currentURL)
        if player == nil {
            let newPlayer = AVPlayer(playerItem: item)
            player = newPlayer
            observePlayer(newPlayer)
            addTimeObserver(newPlayer)
        } else {
            player?.replaceCurrentItem(with: item)
        }
        observeItem(item)

        player?.play()
        isPlaying = true
        updateNowPlaying()
    }

    private func resume() {
        errorMessage = nil
        player?.play()
        isPlaying = true
        updateNowPlaying()
    }

    func pause() {
        player?.pause()
        isPlaying = false
        isBuffering = false
        updateNowPlaying()
    }

    func next() {
        if mode == .surah, let number = currentSurahNumber,
           let reciter = Reciter.all.first(where: { $0.id == currentReciterID }) {
            let nextNumber = number >= 114 ? 1 : number + 1
            if let surah = Surah.all.first(where: { $0.number == nextNumber }) {
                playSurah(number: nextNumber, name: surah.name, reciter: reciter)
            }
        } else {
            nextStation()
        }
    }

    func previous() {
        if mode == .surah, let number = currentSurahNumber,
           let reciter = Reciter.all.first(where: { $0.id == currentReciterID }) {
            let prevNumber = number <= 1 ? 114 : number - 1
            if let surah = Surah.all.first(where: { $0.number == prevNumber }) {
                playSurah(number: prevNumber, name: surah.name, reciter: reciter)
            }
        } else {
            previousStation()
        }
    }

    func nextStation() {
        guard let index = Station.all.firstIndex(of: currentStation) else { return }
        play(Station.all[(index + 1) % Station.all.count])
    }

    func previousStation() {
        guard let index = Station.all.firstIndex(of: currentStation) else { return }
        play(Station.all[(index - 1 + Station.all.count) % Station.all.count])
    }

    func seek(toFraction fraction: Double) {
        guard mode == .surah, duration > 0, let player else { return }
        let target = CMTime(seconds: duration * min(max(fraction, 0), 1), preferredTimescale: 600)
        player.seek(to: target)
        currentTime = target.seconds
        updateNowPlaying()
    }

    // MARK: - Favorites

    func isFavorite(_ station: Station) -> Bool {
        favorites.contains(station.id)
    }

    func toggleFavorite(_ station: Station) {
        if favorites.contains(station.id) {
            favorites.remove(station.id)
        } else {
            favorites.insert(station.id)
        }
        UserDefaults.standard.set(Array(favorites), forKey: favoritesKey)
    }

    var favoriteStations: [Station] {
        Station.all.filter { favorites.contains($0.id) }
    }

    // MARK: - Sleep timer

    func setSleepTimer(minutes: Int?) {
        sleepTimer?.invalidate()
        sleepTimer = nil
        sleepEndDate = nil
        sleepMinutesRemaining = nil

        guard let minutes, minutes > 0 else { return }
        sleepEndDate = Date().addingTimeInterval(TimeInterval(minutes * 60))
        sleepMinutesRemaining = minutes

        sleepTimer = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let end = self.sleepEndDate else { return }
                let remaining = end.timeIntervalSinceNow
                if remaining <= 0 {
                    self.pause()
                    self.setSleepTimer(minutes: nil)
                } else {
                    self.sleepMinutesRemaining = Int(ceil(remaining / 60))
                }
            }
        }
    }

    // MARK: - Audio session & observers

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
        } catch {
            errorMessage = "تعذّر تجهيز الصوت، حاول مرة أخرى."
        }

        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let info = notification.userInfo,
                  let typeValue = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeValue) else { return }
            Task { @MainActor in
                guard let self else { return }
                if type == .ended {
                    let optionsValue = info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
                    if AVAudioSession.InterruptionOptions(rawValue: optionsValue).contains(.shouldResume),
                       self.isPlaying {
                        self.player?.play()
                    }
                }
            }
        }
    }

    private func observePlayer(_ player: AVPlayer) {
        timeControlObserver = player.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
            Task { @MainActor in
                guard let self else { return }
                switch player.timeControlStatus {
                case .waitingToPlayAtSpecifiedRate:
                    if self.isPlaying { self.isBuffering = true }
                case .playing:
                    self.isBuffering = false
                    self.errorMessage = nil
                case .paused:
                    self.isBuffering = false
                @unknown default:
                    break
                }
                self.updateNowPlaying()
            }
        }
    }

    private func addTimeObserver(_ player: AVPlayer) {
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 1, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            Task { @MainActor in
                guard let self, self.mode == .surah else { return }
                self.currentTime = time.seconds.isFinite ? time.seconds : 0
                if let itemDuration = self.player?.currentItem?.duration.seconds,
                   itemDuration.isFinite, itemDuration > 0 {
                    self.duration = itemDuration
                }
            }
        }
    }

    private func observeItem(_ item: AVPlayerItem) {
        statusObserver?.invalidate()
        statusObserver = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            Task { @MainActor in
                guard let self else { return }
                if item.status == .failed {
                    self.handleFailure()
                } else if item.status == .readyToPlay {
                    self.isBuffering = false
                    if self.mode == .surah {
                        let seconds = item.duration.seconds
                        if seconds.isFinite, seconds > 0 { self.duration = seconds }
                    }
                    self.updateNowPlaying()
                }
            }
        }

        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemFailedToPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.handleFailure() }
        }

        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.mode == .surah else { return }
                self.next()
            }
        }
    }

    private func handleFailure() {
        if !didRetry {
            didRetry = true
            startStream()
            return
        }
        isPlaying = false
        isBuffering = false
        errorMessage = "تعذّر تشغيل «\(nowTitle)»، تأكد من الإنترنت وحاول مرة أخرى."
        updateNowPlaying()
    }

    // MARK: - Lock screen / remote controls

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.player == nil { self.startStream() } else { self.resume() }
            }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.pause() }
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.next() }
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.previous() }
            return .success
        }
    }

    private static var artworkCache: [String: UIImage] = [:]

    private static func artworkImage(named name: String) -> UIImage? {
        if let cached = artworkCache[name] { return cached }
        guard let image = UIImage(named: name) else { return nil }
        artworkCache[name] = image
        return image
    }

    private func updateNowPlaying() {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: nowTitle,
            MPMediaItemPropertyArtist: nowSubtitle,
            MPMediaItemPropertyAlbumTitle: "راديو مصر",
            MPNowPlayingInfoPropertyIsLiveStream: isLive,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        if !isLive, duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = duration
            info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTime
        }
        // صورة 1200×1200 من أصول التطبيق؛ لا نستخدم أيقونة SF صغيرة
        // لأنها تظهر مكبّرة ومبكسلة على شاشة القفل.
        if let image = Self.artworkImage(named: nowArtworkName) {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = isPlaying ? .playing : .paused
    }
}
