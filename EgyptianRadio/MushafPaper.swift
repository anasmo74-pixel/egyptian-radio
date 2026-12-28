import SwiftUI
import UIKit

// MARK: - المصحف الورقي الواقعي (صفحات مصحف المدينة)
//
// قارئ صفحات كامل: تقليب بالسحب، تكبير بالقرص/النقر المزدوج، فهرس سور وأجزاء،
// قفز لصفحة، علامة محفوظة، استماع لسورة الصفحة، ختمة، وتدبّر (نص آيات الصفحة).
// الصور تُحمَّل عند الحاجة وتُخزَّن في Caches + ذاكرة، مع تحميل مسبق للجارتين
// ومصدر احتياطي عند فشل الأساسي. لا مكتبات خارجية، وكل الروابط HTTPS.

// MARK: - بيانات ثابتة: بدايات السور والأجزاء في مصحف المدينة (604 صفحات)

enum MushafData {
    static let totalPages = 604

    /// صفحة بدء كل سورة، بالترتيب من الفاتحة (1) إلى الناس (114).
    /// محسوبة من بيانات api.alquran.cloud (meta) لمصحف المدينة.
    static let surahStartPages: [Int] = [
        1, 2, 50, 77, 106, 128, 151, 177, 187, 208, 221, 235, 249, 255, 262,
        267, 282, 293, 305, 312, 322, 332, 342, 350, 359, 367, 377, 385, 396,
        404, 411, 415, 418, 428, 434, 440, 446, 453, 458, 467, 477, 483, 489,
        496, 499, 502, 507, 511, 515, 518, 520, 523, 526, 528, 531, 534, 537,
        542, 545, 549, 551, 553, 554, 556, 558, 560, 562, 564, 566, 568, 570,
        572, 574, 575, 577, 578, 580, 582, 583, 585, 586, 587, 587, 589, 590,
        591, 591, 592, 593, 594, 595, 595, 596, 596, 597, 597, 598, 598, 599,
        599, 600, 600, 601, 601, 601, 602, 602, 602, 603, 603, 603, 604, 604, 604
    ]

    /// صفحة بدء كل جزء، من الجزء الأول إلى الثلاثين.
    static let juzStartPages: [Int] = [
        1, 22, 42, 62, 82, 102, 121, 142, 162, 182, 201, 222, 242, 262, 282,
        302, 322, 342, 362, 382, 402, 422, 442, 462, 482, 502, 522, 542, 562, 582
    ]

    /// صفحة بدء كل حزب (60 حزباً)، محسوبة من بيانات api.alquran.cloud
    /// (meta: بدايات أرباع الأحزاب وصفحات المصحف).
    static let hizbStartPages: [Int] = [
        1, 11, 22, 32, 42, 51, 62, 72, 82, 92, 102, 112, 121, 132, 142,
        151, 162, 173, 182, 192, 201, 212, 222, 231, 242, 252, 262, 272,
        282, 292, 302, 312, 322, 332, 342, 352, 362, 371, 382, 392, 402,
        413, 422, 431, 442, 451, 462, 472, 482, 491, 502, 513, 522, 531,
        542, 553, 562, 572, 582, 591
    ]

    /// السور المدنية بحسب بيانات api.alquran.cloud؛ ما عداها مكية.
    static let madaniSurahs: Set<Int> = [
        2, 3, 4, 5, 8, 9, 13, 22, 24, 33, 47, 48, 49, 55, 57, 58, 59, 60,
        61, 62, 63, 64, 65, 66, 76, 98, 99, 110
    ]

    static func revelationType(forSurahNumber number: Int) -> String {
        madaniSurahs.contains(number) ? "مدنية" : "مكية"
    }

    /// رقم الحزب الذي تقع فيه الصفحة (1...60).
    static func hizb(forPage page: Int) -> Int {
        let page = clamped(page)
        var result = 1
        for (index, startPage) in hizbStartPages.enumerated() {
            if startPage <= page {
                result = index + 1
            } else {
                break
            }
        }
        return result
    }

    static func clamped(_ page: Int) -> Int {
        min(max(page, 1), totalPages)
    }

    /// سورة الصفحة: آخر سورة بدأت في هذه الصفحة أو قبلها.
    /// ملحوظة: الصفحات الأخيرة تجمع أكثر من سورة قصيرة، فتُرجع آخر سورة بدأت
    /// فيها (مثال: صفحة 604 تُرجع الناس رغم أن الإخلاص تبدأ فيها أيضاً).
    static func surah(forPage page: Int) -> Surah {
        let page = clamped(page)
        var result = Surah.all[0]
        for (index, startPage) in surahStartPages.enumerated() {
            if startPage <= page, index < Surah.all.count {
                result = Surah.all[index]
            } else if startPage > page {
                break
            }
        }
        return result
    }

    /// رقم الجزء الذي تقع فيه الصفحة (1...30).
    static func juz(forPage page: Int) -> Int {
        let page = clamped(page)
        var result = 1
        for (index, startPage) in juzStartPages.enumerated() {
            if startPage <= page {
                result = index + 1
            } else {
                break
            }
        }
        return result
    }

    /// صفحة بدء سورة برقمها (1...114).
    static func page(forSurahNumber number: Int) -> Int {
        guard number >= 1, number <= surahStartPages.count else { return 1 }
        return surahStartPages[number - 1]
    }
}

// MARK: - تحميل صور الصفحات وتخزينها المؤقت

/// مخزن صور الصفحات: ذاكرة (NSCache) + قرص (Caches/MushafPages) + منع تكرار
/// التحميل المتزامن لنفس الصفحة. الأساسي WebP بإطار مصحف المدينة، والاحتياطي
/// PNG عند فشل الأساسي لأي سبب (شبكة/حالة HTTP/فك ترميز).
private actor MushafImageStore {
    static let shared = MushafImageStore()

    private let memoryCache = NSCache<NSNumber, UIImage>()
    private var inFlight: [Int: Task<UIImage?, Never>] = [:]

    init() {
        memoryCache.countLimit = 12
        memoryCache.totalCostLimit = 60 * 1024 * 1024
    }

    func image(forPage page: Int) async -> UIImage? {
        let page = MushafData.clamped(page)
        if let cached = memoryCache.object(forKey: NSNumber(value: page)) {
            return cached
        }
        if let task = inFlight[page] {
            return await task.value
        }
        let task = Task { await Self.download(page: page) }
        inFlight[page] = task
        let image = await task.value
        inFlight[page] = nil
        if let image {
            let pixels = image.size.width * image.scale
                * image.size.height * image.scale
            let cost = Int(pixels * 4)
            memoryCache.setObject(image, forKey: NSNumber(value: page), cost: cost)
        }
        return image
    }

    /// تحميل مسبق هادئ للصفحات المجاورة حتى يبدو التقليب فورياً.
    nonisolated func prefetch(pages: [Int]) {
        for page in pages where page >= 1 && page <= MushafData.totalPages {
            Task(priority: .low) {
                _ = await self.image(forPage: page)
            }
        }
    }

    private static func download(page: Int) async -> UIImage? {
        // 1) القرص أولاً.
        if let fileURL = cacheFileURL(page: page),
           let data = try? Data(contentsOf: fileURL) {
            if let image = UIImage(data: data) {
                return image
            }
            // ملف تالف/غير صورة: احذفه وجرّب الشبكة.
            try? FileManager.default.removeItem(at: fileURL)
        }

        // 2) الشبكة: الأساسي ثم الاحتياطي.
        let padded = String(format: "%03d", page)
        let candidates = [
            "https://motakafi-mushaf.pages.dev/images/hafs/\(padded).webp",
            "https://raw.githubusercontent.com/SakinaDevGroup/mushaf-madani-cdn/main/light/p\(page).png"
        ]
        for candidate in candidates {
            guard let url = URL(string: candidate),
                  let data = await fetch(url: url),
                  let image = UIImage(data: data) else {
                continue
            }
            if let fileURL = cacheFileURL(page: page) {
                try? data.write(to: fileURL, options: .atomic)
            }
            return image
        }
        return nil
    }

    private static func fetch(url: URL) async -> Data? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        // نفس وكيل المستخدم الذي تم التحقق به من المصدرين (آيفون/سفاري).
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1",
            forHTTPHeaderField: "User-Agent"
        )
        request.setValue("image/webp,image/png,*/*", forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  data.count > 10_000 else {
                return nil
            }
            return data
        } catch {
            return nil
        }
    }

    private static func cacheFileURL(page: Int) -> URL? {
        guard let caches = FileManager.default
            .urls(for: .cachesDirectory, in: .userDomainMask).first else {
            return nil
        }
        let directory = caches.appendingPathComponent("MushafPages", isDirectory: true)
        try? FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true
        )
        // الامتداد محايد لأن المحتوى قد يكون WebP أو PNG بحسب المصدر الذي نجح.
        return directory.appendingPathComponent(
            String(format: "page-%03d.img", page)
        )
    }
}

// MARK: - شاشة المصحف الورقي

struct MushafPaperView: View {
    @EnvironmentObject private var player: RadioPlayer

    /// آخر صفحة وصل لها القارئ؛ تُستعاد تلقائياً عند فتح المصحف.
    @AppStorage("mushafLastPage") private var mushafLastPage = 1
    /// علامة محفوظة صراحة من المستخدم (0 = لا علامة بعد).
    @AppStorage("mushafBookmarkPage") private var bookmarkPage = 0
    @AppStorage("lastReciterID") private var lastReciterID = "alafasy"
    /// وقت آخر قراءة (ثوانٍ منذ 1970) لعرضه في بطاقة «آخر صفحة».
    @AppStorage("mushafLastPageAt") private var mushafLastPageAt = 0.0
    /// أدوات القارئ (شريط علوي رفيع وشريط سفلي) تظهر وتختفي بلمسة؛
    /// الورقة نفسها بطول الجوال كله بدون أي شيء حولها.
    @State private var chromeVisible = true
    @State private var chromeHideTask: Task<Void, Never>?

    @State private var currentPage: Int
    /// آخر صفحة محفوظة لحظة الدخول، للرجوع لها بعد التجول في الفهرس.
    @State private var savedPageAtEntry: Int
    @State private var activeSheet: MushafSheet?

    /// - Parameter initialPage: صفحة فتح اختيارية (رابط من الختمة مثلاً).
    ///   بدونها يُفتح المصحف على آخر صفحة محفوظة.
    init(initialPage: Int? = nil) {
        let saved = UserDefaults.standard.integer(forKey: "mushafLastPage")
        let start = initialPage ?? (saved > 0 ? saved : 1)
        _currentPage = State(initialValue: MushafData.clamped(start))
        _savedPageAtEntry = State(
            initialValue: saved > 0 ? MushafData.clamped(saved) : MushafData.clamped(start)
        )
    }

    private var reciter: Reciter {
        Reciter.all.first(where: { $0.id == lastReciterID }) ?? Reciter.all[0]
    }

    private var currentSurah: Surah {
        MushafData.surah(forPage: currentPage)
    }

    @MainActor
    private var isListeningToCurrentSurah: Bool {
        player.mode == .surah
            && player.currentSurahNumber == currentSurah.number
            && player.isPlaying
    }

    var body: some View {
        ZStack {
            // ورقة المصحف بطول الجوال كله، بدون أي شيء حولها.
            pager
                .ignoresSafeArea(edges: .bottom)
                .simultaneousGesture(
                    TapGesture().onEnded {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            chromeVisible.toggle()
                        }
                        scheduleChromeHide()
                    }
                )
            if chromeVisible {
                VStack(spacing: 0) {
                    header
                        .background(Color(red: 0.98, green: 0.95, blue: 0.89).opacity(0.94))
                    Spacer()
                    bottomBar
                }
                .transition(.opacity)
            }
        }
        // ورق المصحف فاتح دائماً، فنثبّت المظهر الفاتح لهذه الشاشة فقط.
        .environment(\.colorScheme, .light)
        .background(Color(red: 0.97, green: 0.94, blue: 0.87))
        .navigationTitle("المصحف")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .sheet(item: $activeSheet) { sheet in
            sheetContent(sheet)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.colorScheme, .light)
        }
        .onAppear {
            mushafLastPage = currentPage
            mushafLastPageAt = Date().timeIntervalSince1970
            prefetchNeighbors(of: currentPage)
            scheduleChromeHide()
        }
        .task(id: currentPage) {
            mushafLastPage = currentPage
            mushafLastPageAt = Date().timeIntervalSince1970
            prefetchNeighbors(of: currentPage)
        }
        .onDisappear {
            chromeHideTask?.cancel()
        }
    }

    /// إخفاء الأدوات تلقائياً بعد ثوانٍ حتى تبقى الورقة وحدها على الشاشة.
    private func scheduleChromeHide() {
        chromeHideTask?.cancel()
        guard chromeVisible else { return }
        chromeHideTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(3500))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.3)) {
                chromeVisible = false
            }
        }
    }

    // MARK: أجزاء الشاشة

    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text("سورة \(currentSurah.name)")
                    .font(.headline)
                    .foregroundStyle(Theme.green)
                Text("الجزء \(MushafData.juz(forPage: currentPage)) · صفحة \(currentPage) من \(MushafData.totalPages)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            bookmarkMenu
            Button {
                activeSheet = .khatmah
            } label: {
                VStack(spacing: 2) {
                    Image(systemName: "target")
                    Text("ختمة").font(.caption2)
                }
            }
            .foregroundStyle(Theme.green)
            .accessibilityLabel("ختمة القرآن")
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private var bookmarkMenu: some View {
        Menu {
            Button {
                bookmarkPage = currentPage
            } label: {
                Label("حفظ هذه الصفحة كعلامة", systemImage: "bookmark")
            }
            if bookmarkPage > 0, bookmarkPage != currentPage {
                Button {
                    go(to: bookmarkPage)
                } label: {
                    Label("الذهاب للعلامة المحفوظة (صفحة \(bookmarkPage))",
                          systemImage: "bookmark.fill")
                }
            }
            if savedPageAtEntry != currentPage, savedPageAtEntry != bookmarkPage {
                Button {
                    go(to: savedPageAtEntry)
                } label: {
                    Label("آخر صفحة محفوظة (صفحة \(savedPageAtEntry))",
                          systemImage: "clock.arrow.circlepath")
                }
            }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: bookmarkPage == currentPage
                      ? "bookmark.fill" : "bookmark")
                Text("علامة").font(.caption2)
            }
            .foregroundStyle(Theme.green)
        }
        .accessibilityLabel("العلامة المحفوظة")
    }

    private var pager: some View {
        TabView(selection: $currentPage) {
            ForEach(1...MushafData.totalPages, id: \.self) { page in
                Group {
                    // نرسم الصفحة الحالية وجارتيها القريبتين فقط حتى لا تُبنى
                    // 604 صفحات دفعة واحدة؛ الباقي فراغ حتى يقترب منه القارئ.
                    if abs(page - currentPage) <= 2 {
                        MushafPageView(page: page, isCurrent: page == currentPage)
                    } else {
                        Color.clear
                    }
                }
                .tag(page)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        // اتجاه التقليب مضبوط صراحة: السحب لليسار = الصفحة التالية،
        // بغض النظر عن اتجاه RTL العام للتطبيق. محتوى الصفحة صورة فقط.
        .environment(\.layoutDirection, .leftToRight)
    }

    private var bottomBar: some View {
        HStack(spacing: 0) {
            toolbarButton(title: "السور", systemImage: "list.bullet") {
                activeSheet = .surahs
            }
            toolbarButton(title: "الأجزاء", systemImage: "square.grid.2x2") {
                activeSheet = .juzs
            }
            toolbarButton(title: "الأحزاب", systemImage: "square.grid.3x3") {
                activeSheet = .hizbs
            }
            toolbarButton(title: "قفز", systemImage: "textformat.123") {
                activeSheet = .jump
            }
            toolbarButton(
                title: isListeningToCurrentSurah ? "إيقاف" : "استماع",
                systemImage: isListeningToCurrentSurah ? "pause.fill" : "play.fill"
            ) {
                // playSurah يبدّل الإيقاف/التشغيل إن كانت نفس السورة والقارئ.
                player.playSurah(
                    number: currentSurah.number,
                    name: currentSurah.name,
                    reciter: reciter
                )
            }
            toolbarButton(title: "تدبّر", systemImage: "text.book.closed") {
                activeSheet = .tadabbur(page: currentPage)
            }
        }
        .padding(.vertical, 8)
        .background(Color(.systemBackground).opacity(0.95))
    }

    private func toolbarButton(
        title: String,
        systemImage: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: systemImage)
                    .font(.system(size: 19))
                Text(title)
                    .font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .foregroundStyle(Theme.green)
        .accessibilityLabel(title)
    }

    // MARK: التنقل والأوراق

    private func go(to page: Int) {
        currentPage = MushafData.clamped(page)
    }

    private func prefetchNeighbors(of page: Int) {
        MushafImageStore.shared.prefetch(pages: [page - 1, page + 1])
    }

    @ViewBuilder
    private func sheetContent(_ sheet: MushafSheet) -> some View {
        switch sheet {
        case .surahs:
            MushafSurahIndexView(currentPage: currentPage) { page in
                go(to: page)
            }
        case .juzs:
            MushafJuzIndexView(currentPage: currentPage) { page in
                go(to: page)
            }
        case .hizbs:
            MushafHizbIndexView(currentPage: currentPage) { page in
                go(to: page)
            }
        case .jump:
            MushafJumpView(
                currentPage: currentPage,
                savedPage: savedPageAtEntry
            ) { page in
                go(to: page)
            }
        case .tadabbur(let page):
            MushafTadabburView(page: page)
        case .khatmah:
            MushafKhatmahSheet()
        }
    }
}

private enum MushafSheet: Identifiable {
    case surahs
    case juzs
    case hizbs
    case jump
    case tadabbur(page: Int)
    case khatmah

    var id: String {
        switch self {
        case .surahs: return "surahs"
        case .juzs: return "juzs"
        case .hizbs: return "hizbs"
        case .jump: return "jump"
        case .tadabbur(let page): return "tadabbur-\(page)"
        case .khatmah: return "khatmah"
        }
    }
}

// MARK: - صفحة واحدة قابلة للتكبير

private struct MushafPageView: View {
    let page: Int
    let isCurrent: Bool

    @State private var image: UIImage?
    @State private var failed = false
    @State private var reloadToken = 0

    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    var body: some View {
        ZStack {
            Color(red: 0.97, green: 0.94, blue: 0.87)
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(scale)
                    .offset(offset)
                    .gesture(magnification)
                    .simultaneousGesture(doubleTapZoom)
                    .simultaneousGesture(panWhenZoomed)
                    .accessibilityLabel("صفحة \(page) من المصحف")
            } else if failed {
                VStack(spacing: 10) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                    Text("تعذّر تحميل صفحة \(page)")
                        .font(.headline)
                    Text("تأكد من الإنترنت وحاول مرة أخرى.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("إعادة المحاولة") {
                        failed = false
                        reloadToken += 1
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.green)
                }
                .padding()
            } else {
                VStack(spacing: 10) {
                    ProgressView()
                    Text("جارٍ تحميل صفحة \(page)…")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .clipped()
        .task(id: "\(page)-\(reloadToken)") {
            await load()
        }
        .task(id: isCurrent) {
            if !isCurrent {
                resetZoom()
            }
        }
    }

    private func load() async {
        if image != nil { return }
        failed = false
        let loaded = await MushafImageStore.shared.image(forPage: page)
        if Task.isCancelled { return }
        if let loaded {
            image = loaded
        } else {
            failed = true
        }
    }

    // MARK: التكبير والتحريك

    private var magnification: some Gesture {
        // MagnifyGesture هو البديل الحديث من iOS 17؛
        // MagnificationGesture يبقى لهدف iOS 16 فقط.
        if #available(iOS 17.0, *) {
            return AnyGesture(
                MagnifyGesture()
                    .onChanged { value in
                        scale = min(max(lastScale * value.magnification, 1), 4)
                    }
                    .onEnded { _ in
                        lastScale = scale
                        if scale <= 1.01 {
                            resetZoom()
                        }
                    }
            )
        }
        return AnyGesture(
            MagnificationGesture()
                .onChanged { value in
                    scale = min(max(lastScale * value, 1), 4)
                }
                .onEnded { _ in
                    lastScale = scale
                    if scale <= 1.01 {
                        resetZoom()
                    }
                }
        )
    }

    private var doubleTapZoom: some Gesture {
        TapGesture(count: 2)
            .onEnded {
                withAnimation(.easeInOut(duration: 0.25)) {
                    if scale > 1.01 {
                        resetZoom()
                    } else {
                        scale = 2.5
                        lastScale = 2.5
                    }
                }
            }
    }

    /// التحريك يعمل فقط أثناء التكبير؛ بدونه يبقى السحب لتقليب الصفحات.
    /// ملحوظة: أثناء التكبير قد ينافس سحبُ التقليب التحريكَ أحياناً،
    /// وهو قيد معروف لدمج التكبير داخل TabView بصفحات.
    private var panWhenZoomed: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                guard scale > 1.01 else { return }
                let limit = 220 * (scale - 1)
                offset = CGSize(
                    width: min(max(lastOffset.width + value.translation.width, -limit), limit),
                    height: min(max(lastOffset.height + value.translation.height, -limit), limit)
                )
            }
            .onEnded { _ in
                lastOffset = offset
            }
    }

    private func resetZoom() {
        scale = 1
        lastScale = 1
        offset = .zero
        lastOffset = .zero
    }
}

// MARK: - فهرس السور

private struct MushafSurahIndexView: View {
    let currentPage: Int
    let onSelect: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private var filtered: [Surah] {
        if searchText.isEmpty { return Surah.all }
        return Surah.all.filter {
            $0.name.contains(searchText) || String($0.number) == searchText
        }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { surah in
                Button {
                    onSelect(MushafData.page(forSurahNumber: surah.number))
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        Text("\(surah.number)")
                            .font(.caption.bold())
                            .frame(width: 34, height: 34)
                            .background(Theme.green.opacity(0.12), in: Circle())
                            .foregroundStyle(Theme.green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("سورة \(surah.name)")
                                .foregroundStyle(.primary)
                            Text("\(MushafData.revelationType(forSurahNumber: surah.number)) · \(surah.ayahs) آية")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if MushafData.surah(forPage: currentPage).number == surah.number {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.gold)
                        }
                        Text("صفحة \(MushafData.page(forSurahNumber: surah.number))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("فهرس السور")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "ابحث عن سورة")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إغلاق") { dismiss() }
                }
            }
        }
    }
}

// MARK: - فهرس الأجزاء

private struct MushafJuzIndexView: View {
    let currentPage: Int
    let onSelect: (Int) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(1...30, id: \.self) { juz in
                let startPage = MushafData.juzStartPages[juz - 1]
                Button {
                    onSelect(startPage)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        Text("\(juz)")
                            .font(.caption.bold())
                            .frame(width: 34, height: 34)
                            .background(Theme.green.opacity(0.12), in: Circle())
                            .foregroundStyle(Theme.green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("الجزء \(juz)")
                                .foregroundStyle(.primary)
                            Text("يبدأ في سورة \(MushafData.surah(forPage: startPage).name)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if MushafData.juz(forPage: currentPage) == juz {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.gold)
                        }
                        Text("صفحة \(startPage)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("فهرس الأجزاء")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إغلاق") { dismiss() }
                }
            }
        }
    }
}

// MARK: - القفز لصفحة برقم

private struct MushafJumpView: View {
    let currentPage: Int
    let savedPage: Int
    let onSelect: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text: String
    @FocusState private var fieldFocused: Bool

    init(currentPage: Int, savedPage: Int, onSelect: @escaping (Int) -> Void) {
        self.currentPage = currentPage
        self.savedPage = savedPage
        self.onSelect = onSelect
        _text = State(initialValue: "\(currentPage)")
    }

    private var targetPage: Int? {
        // يقبل الأرقام العربية المشرقية أيضاً (١٢٣) بتحويلها قبل التحقق.
        let western = text.unicodeScalars.map { scalar -> Character in
            if scalar.value >= 0x660, scalar.value <= 0x669 {
                return Character(String(scalar.value - 0x660))
            }
            return Character(scalar)
        }
        guard let value = Int(String(western).trimmingCharacters(in: .whitespaces)),
              value >= 1, value <= MushafData.totalPages else {
            return nil
        }
        return value
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Text("أدخل رقم الصفحة من 1 إلى \(MushafData.totalPages)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                TextField("رقم الصفحة", text: $text)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Theme.green)
                    .padding(.vertical, 10)
                    .background(
                        Theme.green.opacity(0.08),
                        in: RoundedRectangle(cornerRadius: 14)
                    )
                    .focused($fieldFocused)

                Button {
                    if let targetPage {
                        onSelect(targetPage)
                        dismiss()
                    }
                } label: {
                    Text("الذهاب للصفحة")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.green)
                .disabled(targetPage == nil)

                HStack(spacing: 12) {
                    quickButton(title: "أول المصحف", page: 1)
                    if savedPage != currentPage {
                        quickButton(title: "آخر محفوظة (\(savedPage))", page: savedPage)
                    }
                    quickButton(title: "آخر المصحف", page: MushafData.totalPages)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("القفز لصفحة")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إغلاق") { dismiss() }
                }
            }
            .onAppear { fieldFocused = true }
        }
        .presentationDetents([.medium, .large])
    }

    private func quickButton(title: String, page: Int) -> some View {
        Button(title) {
            onSelect(page)
            dismiss()
        }
        .buttonStyle(.bordered)
        .tint(Theme.green)
    }
}

// MARK: - تدبّر: نص آيات الصفحة

private struct MushafTadabburView: View {
    let page: Int

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var player: RadioPlayer
    @AppStorage("lastReciterID") private var lastReciterID = "alafasy"
    @AppStorage("quranFontSize") private var fontSize = 24.0
    /// آخر سورة/آية تقريبية من بيانات الصفحة، تُحدَّث عند جلب نصها.
    @AppStorage("mushafLastSurahNumber") private var mushafLastSurahNumber = 0
    @AppStorage("mushafLastAyahNumber") private var mushafLastAyahNumber = 0

    @State private var blocks: [MushafTadabburBlock] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    private var reciter: Reciter {
        Reciter.all.first(where: { $0.id == lastReciterID }) ?? Reciter.all[0]
    }

    private var surah: Surah {
        MushafData.surah(forPage: page)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 4) {
                        Text("سورة \(surah.name)")
                            .font(.title3.bold())
                            .foregroundStyle(Theme.green)
                        Text("صفحة \(page) · الجزء \(MushafData.juz(forPage: page))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 12) {
                        Button {
                            player.playSurah(
                                number: surah.number,
                                name: surah.name,
                                reciter: reciter
                            )
                        } label: {
                            Label("استماع للسورة", systemImage: "play.fill")
                        }
                        .buttonStyle(.bordered)
                        .tint(Theme.green)

                        Spacer()

                        Button {
                            fontSize = max(18, fontSize - 2)
                        } label: {
                            Image(systemName: "textformat.size.smaller")
                        }
                        .accessibilityLabel("تصغير الخط")
                        Button {
                            fontSize = min(36, fontSize + 2)
                        } label: {
                            Image(systemName: "textformat.size.larger")
                        }
                        .accessibilityLabel("تكبير الخط")
                    }
                    .foregroundStyle(Theme.green)

                    if isLoading {
                        ProgressView("جارٍ تحميل آيات الصفحة…")
                            .padding(.top, 24)
                    } else if let errorMessage {
                        VStack(spacing: 8) {
                            Text(errorMessage)
                                .foregroundStyle(.red)
                                .multilineTextAlignment(.center)
                            Button("إعادة المحاولة") {
                                Task { await load() }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(Theme.green)
                        }
                        .padding(.top, 24)
                    } else {
                        ForEach(blocks) { block in
                            VStack(spacing: 10) {
                                if blocks.count > 1 {
                                    Text("سورة \(block.surahName)")
                                        .font(.headline)
                                        .foregroundStyle(Theme.gold)
                                }
                                Text(block.text)
                                    .font(.system(size: fontSize))
                                    .lineSpacing(10)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .textSelection(.enabled)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("تدبّر · صفحة \(page)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إغلاق") { dismiss() }
                }
            }
            .task { await load() }
        }
    }

    private func load() async {
        if !blocks.isEmpty { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let cacheURL = FileManager.default
            .urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("mushaf-page-text-\(page).json")

        if let data = try? Data(contentsOf: cacheURL),
           let decoded = try? JSONDecoder().decode(
               MushafPageTextResponse.self, from: data
           ) {
            apply(decoded.data.ayahs)
            return
        }

        guard let url = URL(
            string: "https://api.alquran.cloud/v1/page/\(page)"
        ) else { return }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                errorMessage = "تعذّر تحميل آيات الصفحة، حاول مرة أخرى."
                return
            }
            let decoded = try JSONDecoder().decode(
                MushafPageTextResponse.self, from: data
            )
            apply(decoded.data.ayahs)
            try? data.write(to: cacheURL, options: .atomic)
        } catch {
            errorMessage = "تعذّر تحميل آيات الصفحة، تأكد من الإنترنت وحاول مرة أخرى."
        }
    }

    /// تجميع الآيات في كتل بحسب السورة (الصفحة قد تجمع أكثر من سورة)،
    /// مع حفظ أول سورة/آية في الصفحة كموضع تقريبي أخير.
    private func apply(_ ayahs: [MushafPageTextResponse.Ayah]) {
        if let first = ayahs.first {
            mushafLastSurahNumber = first.surah.number
            mushafLastAyahNumber = first.numberInSurah
        }
        var result: [MushafTadabburBlock] = []
        for ayah in ayahs {
            let piece = "\(ayah.text) ﴿\(ayah.numberInSurah)﴾"
            if var last = result.last, last.surahNumber == ayah.surah.number {
                last.text += " " + piece
                result[result.count - 1] = last
            } else {
                let name = Surah.all.first(where: { $0.number == ayah.surah.number })?.name
                    ?? ayah.surah.name
                result.append(MushafTadabburBlock(
                    id: result.count,
                    surahNumber: ayah.surah.number,
                    surahName: name,
                    text: piece
                ))
            }
        }
        blocks = result
    }
}

private struct MushafTadabburBlock: Identifiable {
    let id: Int
    let surahNumber: Int
    let surahName: String
    var text: String
}

private struct MushafPageTextResponse: Decodable {
    struct DataBlock: Decodable {
        let ayahs: [Ayah]
    }
    struct Ayah: Decodable {
        let text: String
        let numberInSurah: Int
        let surah: SurahRef
    }
    struct SurahRef: Decodable {
        let number: Int
        let name: String
    }
    let data: DataBlock
}

// MARK: - ورقة الختمة

/// الختمة تُفتح كورقة مستقلة حتى تعمل سواء وُضعت الشاشة داخل NavigationStack
/// أو كتبويب مستقل، دون الاعتماد على مكدس تنقل خارجي.
private struct MushafKhatmahSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            KhatmahView()
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("إغلاق") { dismiss() }
                    }
                }
        }
    }
}

// MARK: - فهرس الأحزاب

private struct MushafHizbIndexView: View {
    let currentPage: Int
    let onSelect: (Int) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(1...60, id: \.self) { hizb in
                let startPage = MushafData.hizbStartPages[hizb - 1]
                Button {
                    onSelect(startPage)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        Text("\(hizb)")
                            .font(.caption.bold())
                            .frame(width: 34, height: 34)
                            .background(Theme.green.opacity(0.12), in: Circle())
                            .foregroundStyle(Theme.green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("الحزب \(hizb)")
                                .foregroundStyle(.primary)
                            Text("يبدأ في سورة \(MushafData.surah(forPage: startPage).name)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if MushafData.hizb(forPage: currentPage) == hizb {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.gold)
                        }
                        Text("صفحة \(startPage)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("فهرس الأحزاب")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إغلاق") { dismiss() }
                }
            }
        }
    }
}

// MARK: - شاشة المصحف الرئيسية (كتطبيق مصحف متخصص)

/// شاشة كريمي هادئة مثل تطبيقات المصحف المتخصصة: آخر صفحة وآخر آية
/// بوقتهما، ختمة، استمع وتدبّر، وتبويبات السور والأجزاء والأحزاب
/// والصفحات، وبطاقات سور (مكية/مدنية، آيات، صفحة، زر استماع).
/// الضغط على أي سورة/جزء/حزب/صفحة يفتح القارئ الورقي بطول الجوال.
struct MushafHomeView: View {
    @EnvironmentObject private var player: RadioPlayer
    @AppStorage("mushafLastPage") private var mushafLastPage = 1
    @AppStorage("mushafLastPageAt") private var mushafLastPageAt = 0.0
    @AppStorage("lastSurahNumber") private var lastSurahNumber = 0
    @AppStorage("lastReciterID") private var lastReciterID = "alafasy"

    @State private var tab = 0
    @State private var searchText = ""
    @State private var showingTadabbur = false

    private var reciter: Reciter {
        Reciter.all.first(where: { $0.id == lastReciterID }) ?? Reciter.all[0]
    }

    private var lastPage: Int {
        MushafData.clamped(mushafLastPage > 0 ? mushafLastPage : 1)
    }

    private var lastSurah: Surah {
        if lastSurahNumber > 0,
           let surah = Surah.all.first(where: { $0.number == lastSurahNumber }) {
            return surah
        }
        return MushafData.surah(forPage: lastPage)
    }

    private var filteredSurahs: [Surah] {
        if searchText.isEmpty { return Surah.all }
        return Surah.all.filter {
            $0.name.contains(searchText) || String($0.number) == searchText
        }
    }

    private var lastReadText: String {
        guard mushafLastPageAt > 0 else { return "ابدأ القراءة من هنا" }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "ar")
        formatter.unitsStyle = .full
        return formatter.localizedString(
            for: Date(timeIntervalSince1970: mushafLastPageAt),
            relativeTo: Date()
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerCards
                    actionCards
                    Picker("القارئ", selection: $lastReciterID) {
                        ForEach(Reciter.all) { item in
                            Text(item.name).tag(item.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Picker("تبويبات المصحف", selection: $tab) {
                        Text("السور").tag(0)
                        Text("الأجزاء").tag(1)
                        Text("الأحزاب").tag(2)
                        Text("الصفحات").tag(3)
                    }
                    .pickerStyle(.segmented)

                    tabContent
                }
                .padding()
            }
            .background(Color(red: 0.98, green: 0.95, blue: 0.89))
            .environment(\.colorScheme, .light)
            .navigationTitle("المصحف")
            .searchable(text: $searchText, prompt: "ابحث عن سورة")
            .sheet(isPresented: $showingTadabbur) {
                MushafTadabburView(page: lastPage)
                    .environment(\.layoutDirection, .rightToLeft)
                    .environment(\.colorScheme, .light)
            }
        }
    }

    // MARK: بطاقات الرأس

    private var headerCards: some View {
        HStack(spacing: 12) {
            NavigationLink {
                MushafPaperView(initialPage: lastPage)
            } label: {
                homeCard(
                    title: "آخر صفحة",
                    value: "صفحة \(lastPage)",
                    detail: "سورة \(MushafData.surah(forPage: lastPage).name) · \(lastReadText)",
                    systemImage: "book.pages.fill"
                )
            }
            NavigationLink {
                SurahDetailView(surah: lastSurah, reciter: reciter)
            } label: {
                homeCard(
                    title: "آخر آية",
                    value: "سورة \(lastSurah.name)",
                    detail: "\(lastSurah.ayahs) آية · \(lastReadText)",
                    systemImage: "bookmark.fill"
                )
            }
        }
    }

    private var actionCards: some View {
        VStack(spacing: 12) {
            NavigationLink {
                KhatmahView()
            } label: {
                homeCard(
                    title: "ختمة",
                    value: "متابعة يومية وهدف صفحات",
                    detail: "أكمل ختمتك صفحة بعد صفحة",
                    systemImage: "target"
                )
            }
            HStack(spacing: 12) {
                Button {
                    player.playSurah(
                        number: lastSurah.number,
                        name: lastSurah.name,
                        reciter: reciter
                    )
                } label: {
                    homeCard(
                        title: "استمع",
                        value: "سورة \(lastSurah.name)",
                        detail: "بصوت \(reciter.name)",
                        systemImage: "play.circle.fill"
                    )
                }
                Button {
                    showingTadabbur = true
                } label: {
                    homeCard(
                        title: "تدبّر",
                        value: "آية مع تفسيرها",
                        detail: "من صفحة \(lastPage)",
                        systemImage: "text.book.closed"
                    )
                }
            }
        }
    }

    private func homeCard(
        title: String,
        value: String,
        detail: String,
        systemImage: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.caption.bold())
                .foregroundStyle(Theme.gold)
            Text(value)
                .font(.headline)
                .foregroundStyle(Theme.green)
                .multilineTextAlignment(.leading)
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.white.opacity(0.75),
                    in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Theme.gold.opacity(0.35), lineWidth: 1)
        )
        .contentShape(Rectangle())
    }

    // MARK: التبويبات

    @ViewBuilder
    private var tabContent: some View {
        switch tab {
        case 1:
            indexList(
                count: 30,
                title: { "الجزء \($0)" },
                startPage: { MushafData.juzStartPages[$0 - 1] }
            )
        case 2:
            indexList(
                count: 60,
                title: { "الحزب \($0)" },
                startPage: { MushafData.hizbStartPages[$0 - 1] }
            )
        case 3:
            pageGrid
        default:
            surahCards
        }
    }

    private var surahCards: some View {
        LazyVStack(spacing: 10) {
            ForEach(filteredSurahs) { surah in
                HStack(spacing: 12) {
                    NavigationLink {
                        MushafPaperView(
                            initialPage: MushafData.page(forSurahNumber: surah.number)
                        )
                    } label: {
                        HStack(spacing: 12) {
                            Text("\(surah.number)")
                                .font(.caption.bold())
                                .frame(width: 36, height: 36)
                                .background(Theme.green.opacity(0.12), in: Circle())
                                .foregroundStyle(Theme.green)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("سورة \(surah.name)")
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text("\(MushafData.revelationType(forSurahNumber: surah.number)) · \(surah.ayahs) آية · صفحة \(MushafData.page(forSurahNumber: surah.number))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        player.playSurah(
                            number: surah.number,
                            name: surah.name,
                            reciter: reciter
                        )
                    } label: {
                        Image(systemName: player.mode == .surah
                              && player.currentSurahNumber == surah.number
                              && player.isPlaying
                              ? "pause.circle.fill" : "play.circle.fill")
                            .font(.title2)
                            .foregroundStyle(Theme.gold)
                    }
                    .accessibilityLabel("استمع إلى سورة \(surah.name)")
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.75),
                            in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    private func indexList(
        count: Int,
        title: @escaping (Int) -> String,
        startPage: @escaping (Int) -> Int
    ) -> some View {
        LazyVStack(spacing: 10) {
            ForEach(1...count, id: \.self) { item in
                let page = startPage(item)
                NavigationLink {
                    MushafPaperView(initialPage: page)
                } label: {
                    HStack(spacing: 12) {
                        Text("\(item)")
                            .font(.caption.bold())
                            .frame(width: 36, height: 36)
                            .background(Theme.green.opacity(0.12), in: Circle())
                            .foregroundStyle(Theme.green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(title(item))
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Text("يبدأ في سورة \(MushafData.surah(forPage: page).name) · صفحة \(page)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.left")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.75),
                                in: RoundedRectangle(cornerRadius: 14))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var pageGrid: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 52), spacing: 10)],
            spacing: 10
        ) {
            ForEach(1...MushafData.totalPages, id: \.self) { page in
                NavigationLink {
                    MushafPaperView(initialPage: page)
                } label: {
                    Text("\(page)")
                        .font(.subheadline.bold())
                        .foregroundStyle(page == lastPage ? .white : Theme.green)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            page == lastPage ? Theme.green : Color.white.opacity(0.75),
                            in: RoundedRectangle(cornerRadius: 10)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("صفحة \(page)")
            }
        }
    }
}
