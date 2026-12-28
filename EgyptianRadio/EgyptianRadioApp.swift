import AppIntents
import SwiftUI

@main
struct EgyptianRadioApp: App {
    @StateObject private var player = RadioPlayer.shared
    @StateObject private var prayer = PrayerService()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(player)
                .environmentObject(prayer)
                .environment(\.layoutDirection, .rightToLeft)
                .onOpenURL { url in
                    player.handle(url: url)
                }
                .onAppear {
                    prayer.start()
                    ReviewPrompt.registerLaunchAndMaybeRequest()
                }
                .task(id: scenePhase) {
                    if scenePhase == .active {
                        prayer.refreshIfNeeded()
                        prayer.updateWidgetSnapshot()
                        prayer.startLiveActivityIfNeeded()
                    }
                }
        }
    }
}

/// إجراء يظهر في تطبيق الاختصارات باسم «تشغيل إذاعة القرآن الكريم».
/// AudioPlaybackIntent يسمح بالتشغيل في الخلفية من غير فتح التطبيق،
/// وهو ما تحتاجه أتمتة الاتصال ببلوتوث العربية.
/// AudioPlaybackIntent متاح من iOS 17، فيُحرس به حتى يبقى الهدف iOS 16.
@available(iOS 17.0, *)
struct PlayQuranIntent: AudioPlaybackIntent {
    static var title: LocalizedStringResource = "تشغيل إذاعة القرآن الكريم"
    static var description = IntentDescription(
        "يشغّل إذاعة القرآن الكريم من القاهرة في تطبيق راديو مصر."
    )

    @MainActor
    func perform() async throws -> some IntentResult {
        RadioPlayer.shared.playQuranRadio()
        return .result()
    }
}

struct EgyptianRadioShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        if #available(iOS 17.0, *) {
            return [
                AppShortcut(
                    intent: PlayQuranIntent(),
                    phrases: [
                        "شغّل إذاعة القرآن الكريم في \(.applicationName)"
                    ],
                    shortTitle: "إذاعة القرآن الكريم",
                    systemImageName: "moon.stars.fill"
                )
            ]
        }
        return []
    }
}
