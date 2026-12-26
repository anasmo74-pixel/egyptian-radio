import AVFoundation
import Combine
import Foundation

/// صوت أذان يُبث من خدمة Aladhan العامة (نفس خدمة مواقيت الصلاة).
/// الروابط مأخوذة من صفحة https://aladhan.com/download-adhans
/// وتم فحصها: HTTPS وحالة 200 ونوع audio/mpeg.
/// لا تُضمَّن أي ملفات صوت داخل التطبيق؛ التشغيل بث مباشر فقط.
struct AdhanVoice: Identifiable, Hashable {
    let id: String
    let name: String
    let detail: String
    let url: URL

    static let all: [AdhanVoice] = [
        AdhanVoice(
            id: "alafasy",
            name: "مشاري راشد العفاسي",
            detail: "الأذان الأشهر للشيخ العفاسي",
            url: URL(string: "https://cdn.aladhan.com/audio/adhans/a9.mp3")!
        ),
        AdhanVoice(
            id: "alafasy-dubai",
            name: "مشاري راشد العفاسي · دبي",
            detail: "أذان العفاسي من تلفزيون دبي One TV",
            url: URL(string: "https://cdn.aladhan.com/audio/adhans/a4.mp3")!
        ),
        AdhanVoice(
            id: "alafasy-alt",
            name: "مشاري راشد العفاسي · تسجيل آخر",
            detail: "تسجيل بديل بصوت الشيخ العفاسي",
            url: URL(string: "https://cdn.aladhan.com/audio/adhans/a7.mp3")!
        ),
        AdhanVoice(
            id: "ahmad-nafees",
            name: "أحمد النفيس",
            detail: "بصوت الشيخ أحمد النفيس",
            url: URL(string: "https://cdn.aladhan.com/audio/adhans/a1.mp3")!
        ),
        AdhanVoice(
            id: "mansour-zahrani",
            name: "منصور الزهراني",
            detail: "بصوت الشيخ منصور الزهراني",
            url: URL(string: "https://cdn.aladhan.com/audio/adhans/a11-mansour-al-zahrani.mp3")!
        ),
        AdhanVoice(
            id: "mustafa-ozcan",
            name: "مصطفى أوزجان",
            detail: "أذان تركي بصوت الحافظ مصطفى أوزجان",
            url: URL(string: "https://cdn.aladhan.com/audio/adhans/a2.mp3")!
        )
    ]

    static func voice(id: String) -> AdhanVoice {
        all.first(where: { $0.id == id }) ?? all[0]
    }
}

/// مشغّل الأذان داخل التطبيق (معاينة + تشغيل عند دخول الوقت والتطبيق مفتوح).
@MainActor
final class AdhanPlayer: ObservableObject {
    static let shared = AdhanPlayer()

    @Published private(set) var playingVoiceID: String?
    @Published private(set) var isPlaying = false

    private var player: AVPlayer?
    private var endObserver: NSObjectProtocol?

    func play(_ voice: AdhanVoice) {
        // أوقف الراديو/التلاوة أولًا حتى لا يتداخل الصوتان.
        RadioPlayer.shared.pause()

        let item = AVPlayerItem(url: voice.url)
        if let player {
            player.replaceCurrentItem(with: item)
        } else {
            player = AVPlayer(playerItem: item)
        }

        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.stop() }
        }

        player?.play()
        playingVoiceID = voice.id
        isPlaying = true
    }

    func togglePreview(_ voice: AdhanVoice) {
        if isPlaying, playingVoiceID == voice.id {
            stop()
        } else {
            play(voice)
        }
    }

    func stop() {
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        playingVoiceID = nil
        isPlaying = false
    }
}
