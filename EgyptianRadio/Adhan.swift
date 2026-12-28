import AVFoundation
import Combine
import Foundation

/// صوت التكبير عند دخول وقت الصلاة: تكبير قصير «الله أكبر» فقط،
/// لا أذان كامل (قرار أنوس 2026-12-28، للآيفون والأندرويد).
/// التسجيلات تُبث من خدمتين عامتين (PrayTimes وAlAdhan، نفس خدمة
/// مواقيت الصلاة) ولا تُضمَّن أي ملفات صوت داخل التطبيق.
/// كل تسجيل يُوقَف عند نهاية تكبيره الافتتاحي (`takbeerEnd` بالثواني،
/// مقاسة من التسجيل نفسه كما في نسخة الويب) مع تلاشٍ قصير حتى لا
/// يُقطع الصوت في منتصف العبارة. بعض التسجيلات تبدأ بثواني صمت،
/// فيبدأ التشغيل من `start` مباشرة عند التكبير.
/// الروابط فُحصت في 2026-12-28: HTTPS وحالة 206 مع Range ونوع
/// audio/mpeg وبايتات فعلية للثلاثة عشر كلها.
struct AdhanVoice: Identifiable, Hashable {
    let id: String
    let name: String
    let detail: String
    let url: URL
    /// بداية التكبير داخل التسجيل بالثواني (0 إن بدأ فوراً).
    let start: Double
    /// نهاية التكبير الافتتاحي بالثواني؛ يُوقَف التشغيل عندها.
    let takbeerEnd: Double

    static let all: [AdhanVoice] = [
        AdhanVoice(
            id: "makkah",
            name: "الحرم المكي — مكة المكرمة",
            detail: "تكبير من الحرم المكي",
            url: URL(string: "https://praytimes.org/audio/sunni/Adhan-Makkah.mp3")!,
            start: 0, takbeerEnd: 11.8
        ),
        AdhanVoice(
            id: "madinah",
            name: "الحرم النبوي — المدينة المنورة",
            detail: "تكبير من المسجد النبوي",
            url: URL(string: "https://praytimes.org/audio/sunni/Adhan-Madinah.mp3")!,
            start: 0, takbeerEnd: 8.3
        ),
        AdhanVoice(
            id: "aqsa",
            name: "المسجد الأقصى — القدس",
            detail: "تكبير من المسجد الأقصى",
            url: URL(string: "https://praytimes.org/audio/sunni/Adhan-Alaqsa.mp3")!,
            start: 0, takbeerEnd: 6.0
        ),
        AdhanVoice(
            id: "egypt",
            name: "مصر — القاهرة",
            detail: "تكبير مصري من القاهرة",
            url: URL(string: "https://praytimes.org/audio/sunni/Adhan-Egypt.mp3")!,
            start: 0, takbeerEnd: 13.6
        ),
        AdhanVoice(
            id: "halab",
            name: "حلب — سوريا",
            detail: "تكبير من حلب",
            url: URL(string: "https://praytimes.org/audio/sunni/Adhan-Halab.mp3")!,
            start: 0, takbeerEnd: 14.3
        ),
        AdhanVoice(
            id: "abdulbasit",
            name: "الشيخ عبد الباسط عبد الصمد",
            detail: "بصوت الشيخ عبد الباسط عبد الصمد",
            url: URL(string: "https://praytimes.org/audio/sunni/Abdul-Basit.mp3")!,
            start: 0, takbeerEnd: 9.5
        ),
        AdhanVoice(
            id: "abdulghaffar",
            name: "الشيخ عبد الغفار",
            detail: "بصوت الشيخ عبد الغفار",
            url: URL(string: "https://praytimes.org/audio/sunni/Abdul-Ghaffar.mp3")!,
            start: 0, takbeerEnd: 4.0
        ),
        AdhanVoice(
            id: "abdulhakam",
            name: "الشيخ عبد الحكم",
            detail: "بصوت الشيخ عبد الحكم",
            url: URL(string: "https://praytimes.org/audio/sunni/Abdul-Hakam.mp3")!,
            start: 0, takbeerEnd: 9.9
        ),
        AdhanVoice(
            id: "alafasy",
            name: "الشيخ مشاري راشد العفاسي",
            detail: "بصوت الشيخ مشاري راشد العفاسي",
            url: URL(string: "https://cdn.aladhan.com/audio/adhans/a4.mp3")!,
            start: 0, takbeerEnd: 5.3
        ),
        AdhanVoice(
            id: "alafasy2",
            name: "الشيخ مشاري راشد العفاسي — تسجيل آخر",
            detail: "تسجيل آخر بصوت الشيخ العفاسي",
            url: URL(string: "https://cdn.aladhan.com/audio/adhans/a7.mp3")!,
            start: 4.8, takbeerEnd: 21.0
        ),
        AdhanVoice(
            id: "nafees",
            name: "الشيخ أحمد النفيس",
            detail: "بصوت الشيخ أحمد النفيس",
            url: URL(string: "https://cdn.aladhan.com/audio/adhans/a1.mp3")!,
            start: 8.4, takbeerEnd: 25.6
        ),
        AdhanVoice(
            id: "zahrani",
            name: "الشيخ منصور الزهراني",
            detail: "بصوت الشيخ منصور الزهراني",
            url: URL(string: "https://cdn.aladhan.com/audio/adhans/a11-mansour-al-zahrani.mp3")!,
            start: 0, takbeerEnd: 13.1
        ),
        AdhanVoice(
            id: "ozcan",
            name: "حافظ مصطفى أوزجان — تركيا",
            detail: "تكبير تركي بصوت الحافظ مصطفى أوزجان",
            url: URL(string: "https://cdn.aladhan.com/audio/adhans/a2.mp3")!,
            start: 0, takbeerEnd: 4.4
        )
    ]

    static func voice(id: String) -> AdhanVoice {
        // معرّفات النسخة الأولى تُحوَّل لأقرب صوت حتى لا يضيع اختيار المستخدم.
        let aliases = [
            "alafasy-dubai": "alafasy",
            "alafasy-alt": "alafasy2",
            "ahmad-nafees": "nafees",
            "mansour-zahrani": "zahrani",
            "mustafa-ozcan": "ozcan"
        ]
        let resolved = aliases[id] ?? id
        return all.first(where: { $0.id == resolved }) ?? all[0]
    }
}

/// مشغّل التكبير داخل التطبيق (معاينة + تشغيل عند دخول الوقت والتطبيق مفتوح).
/// يشغّل التكبير الافتتاحي فقط ثم يقف بتلاشٍ قصير؛ لا أذان كامل أبداً.
@MainActor
final class AdhanPlayer: ObservableObject {
    static let shared = AdhanPlayer()

    @Published private(set) var playingVoiceID: String?
    @Published private(set) var isPlaying = false

    private var player: AVPlayer?
    private var endObserver: NSObjectProtocol?
    private var timeObserver: Any?
    private var stopTask: Task<Void, Never>?

    func play(_ voice: AdhanVoice) {
        // أوقف الراديو/التلاوة أولًا حتى لا يتداخل الصوتان.
        RadioPlayer.shared.pause()
        stopObservers()

        let item = AVPlayerItem(url: voice.url)
        let player: AVPlayer
        if let existing = self.player {
            existing.replaceCurrentItem(with: item)
            player = existing
        } else {
            player = AVPlayer(playerItem: item)
            self.player = player
        }
        player.volume = 1

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.stop() }
        }

        // تلاشٍ في آخر نصف ثانية ثم إيقاف عند نهاية التكبير.
        let fadeStart = max(voice.start, voice.takbeerEnd - 0.55)
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.1, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            let seconds = CMTimeGetSeconds(time)
            guard seconds.isFinite else { return }
            Task { @MainActor in
                guard let self, self.isPlaying else { return }
                if seconds >= voice.takbeerEnd {
                    self.stop()
                } else if seconds > fadeStart {
                    let left = voice.takbeerEnd - seconds
                    self.player?.volume = Float(max(0, min(1, left / 0.55)))
                }
            }
        }

        playingVoiceID = voice.id
        isPlaying = true

        if voice.start > 0 {
            // تخطَّ صمت بداية التسجيل حتى يُسمَع التكبير فوراً.
            let target = CMTime(seconds: voice.start, preferredTimescale: 600)
            player.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
                Task { @MainActor in
                    guard let self, self.isPlaying, self.playingVoiceID == voice.id else { return }
                    self.player?.play()
                }
            }
        } else {
            player.play()
        }

        // شبكة أمان: إيقاف حتمي بعد مدة التكبير + هامش تحميل، حتى لو
        // تعثر مراقب الوقت أو تأخر البث.
        let budget = (voice.takbeerEnd - voice.start) + 6
        stopTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(budget * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.stop()
        }
    }

    func togglePreview(_ voice: AdhanVoice) {
        if isPlaying, playingVoiceID == voice.id {
            stop()
        } else {
            play(voice)
        }
    }

    func stop() {
        stopObservers()
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        player?.volume = 1
        playingVoiceID = nil
        isPlaying = false
    }

    private func stopObservers() {
        stopTask?.cancel()
        stopTask = nil
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
        if let timeObserver, let player {
            player.removeTimeObserver(timeObserver)
            self.timeObserver = nil
        }
    }
}
