import SwiftUI

extension DateFormatter {
    /// اسم الشهر الهجري والسنة، مثل «رجب 1448 هـ».
    static let hijriMonth: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .islamicUmmAlQura)
        formatter.locale = Locale(identifier: "ar")
        formatter.dateFormat = "MMMM yyyy 'هـ'"
        return formatter
    }()
}

// MARK: - ختمة القرآن بمتابعة يومية

struct KhatmahView: View {
    /// المصحف 604 صفحات.
    private let totalPages = 604

    @AppStorage("khatmahPagesRead") private var pagesRead = 0
    @AppStorage("khatmahDailyGoal") private var dailyGoal = 20
    @AppStorage("khatmahTodayPages") private var todayPages = 0
    @AppStorage("khatmahTodayDate") private var todayDate = ""
    @AppStorage("khatmahCompletedCount") private var completedCount = 0

    @State private var showingResetConfirm = false

    private var progress: Double {
        min(1, Double(pagesRead) / Double(totalPages))
    }

    private var remainingPages: Int { max(0, totalPages - pagesRead) }

    private var daysToFinish: Int {
        dailyGoal > 0 ? Int(ceil(Double(remainingPages) / Double(dailyGoal))) : 0
    }

    private var finishDate: Date {
        Calendar.current.date(byAdding: .day, value: daysToFinish, to: Date()) ?? Date()
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .stroke(Theme.green.opacity(0.15), lineWidth: 14)
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(Theme.green, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 2) {
                            Text("\(Int(progress * 100))٪")
                                .font(.title.bold())
                                .foregroundStyle(Theme.green)
                            Text("\(pagesRead) من \(totalPages) صفحة")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(width: 170, height: 170)

                    Text("المتبقي \(remainingPages) صفحة · تنتهي الختمة بإذن الله خلال \(daysToFinish) يوم")
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                    Text("تاريخ الإتمام المتوقع: \(finishDate.formatted(date: .long, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if completedCount > 0 {
                        Label("أتممت \(completedCount) ختمة بحمد الله", systemImage: "checkmark.seal.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(Theme.gold)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            Section("هدف اليوم") {
                Stepper("هدف الصفحات اليومي: \(dailyGoal) صفحة", value: $dailyGoal, in: 1...100)
                HStack {
                    Text("قرأت اليوم")
                    Spacer()
                    Text("\(todayPages) من \(dailyGoal) صفحة")
                        .bold()
                        .foregroundStyle(todayPages >= dailyGoal ? Theme.green : .primary)
                }
                if todayPages >= dailyGoal {
                    Label("أنجزت هدف اليوم، تقبل الله", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Theme.green)
                }
                HStack(spacing: 12) {
                    Button("+ صفحة") { addPages(1) }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.green)
                    Button("+ 5 صفحات") { addPages(5) }
                        .buttonStyle(.bordered)
                    Button("+ جزء (20)") { addPages(20) }
                        .buttonStyle(.bordered)
                }
                if pagesRead > 0 {
                    Button("تراجع صفحة", role: .destructive) { addPages(-1) }
                }
            }

            Section {
                Button("بدء ختمة جديدة", role: .destructive) {
                    showingResetConfirm = true
                }
            }
        }
        .navigationTitle("ختمة القرآن")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { resetTodayIfNeeded() }
        .confirmationDialog("بدء ختمة جديدة؟", isPresented: $showingResetConfirm, titleVisibility: .visible) {
            Button("نعم، من البداية", role: .destructive) {
                pagesRead = 0
                todayPages = 0
            }
            Button("إلغاء", role: .cancel) {}
        }
    }

    private func todayKey() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: Date())
    }

    private func resetTodayIfNeeded() {
        if todayDate != todayKey() {
            todayDate = todayKey()
            todayPages = 0
        }
    }

    private func addPages(_ count: Int) {
        resetTodayIfNeeded()
        let newTotal = min(totalPages, max(0, pagesRead + count))
        let applied = newTotal - pagesRead
        pagesRead = newTotal
        todayPages = max(0, todayPages + applied)
        if pagesRead >= totalPages, applied > 0 {
            completedCount += 1
        }
    }
}

// MARK: - التقويم الهجري والمناسبات وعدّاد رمضان

struct IslamicOccasion: Identifiable {
    let name: String
    let hijriMonth: Int
    let hijriDay: Int
    let note: String
    var id: String { name }

    static let all: [IslamicOccasion] = [
        IslamicOccasion(name: "رأس السنة الهجرية", hijriMonth: 1, hijriDay: 1, note: "أول محرم"),
        IslamicOccasion(name: "يوم عاشوراء", hijriMonth: 1, hijriDay: 10, note: "صيام يكفر سنة ماضية"),
        IslamicOccasion(name: "المولد النبوي", hijriMonth: 3, hijriDay: 12, note: "12 ربيع الأول"),
        IslamicOccasion(name: "الإسراء والمعراج", hijriMonth: 7, hijriDay: 27, note: "27 رجب"),
        IslamicOccasion(name: "ليلة النصف من شعبان", hijriMonth: 8, hijriDay: 15, note: "15 شعبان"),
        IslamicOccasion(name: "أول رمضان", hijriMonth: 9, hijriDay: 1, note: "بداية شهر الصيام والتراويح"),
        IslamicOccasion(name: "ليلة القدر (المرجوة)", hijriMonth: 9, hijriDay: 27, note: "التمسوها في العشر الأواخر"),
        IslamicOccasion(name: "عيد الفطر", hijriMonth: 10, hijriDay: 1, note: "أول شوال"),
        IslamicOccasion(name: "يوم عرفة", hijriMonth: 12, hijriDay: 9, note: "صيام يكفر سنتين لغير الحاج"),
        IslamicOccasion(name: "عيد الأضحى", hijriMonth: 12, hijriDay: 10, note: "10 ذي الحجة")
    ]

    /// أقرب تاريخ ميلادي قادم لهذه المناسبة.
    func nextDate(from now: Date = Date()) -> Date? {
        let calendar = Calendar(identifier: .islamicUmmAlQura)
        let currentYear = calendar.component(.year, from: now)
        for year in [currentYear, currentYear + 1] {
            var components = DateComponents()
            components.year = year
            components.month = hijriMonth
            components.day = hijriDay
            if let date = calendar.date(from: components),
               Calendar.current.startOfDay(for: date) >= Calendar.current.startOfDay(for: now) {
                return date
            }
        }
        return nil
    }

    func daysRemaining(from now: Date = Date()) -> Int? {
        guard let date = nextDate(from: now) else { return nil }
        let start = Calendar.current.startOfDay(for: now)
        let end = Calendar.current.startOfDay(for: date)
        return Calendar.current.dateComponents([.day], from: start, to: end).day
    }
}

struct HijriCalendarView: View {
    private var sortedOccasions: [IslamicOccasion] {
        IslamicOccasion.all.sorted {
            ($0.daysRemaining() ?? Int.max) < ($1.daysRemaining() ?? Int.max)
        }
    }

    private var ramadan: IslamicOccasion {
        IslamicOccasion.all.first(where: { $0.name == "أول رمضان" }) ?? IslamicOccasion.all[5]
    }

    /// نسبة اقتراب رمضان خلال السنة الهجرية (للحلقة البصرية).
    private func ramadanProgress(daysLeft: Int) -> Double {
        min(1, max(0.02, 1 - Double(daysLeft) / 354))
    }

    /// شبكة الشهر الهجري الحالي مع تمييز اليوم.
    private var hijriMonthGrid: some View {
        let calendar = Calendar(identifier: .islamicUmmAlQura)
        let now = Date()
        let today = calendar.component(.day, from: now)
        let daysInMonth = calendar.range(of: .day, in: .month, for: now)?.count ?? 30
        let monthName = DateFormatter.hijriMonth.string(from: now)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
        return VStack(spacing: 8) {
            Text(monthName)
                .font(.subheadline.bold())
                .foregroundStyle(Theme.gold)
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(1...daysInMonth, id: \.self) { day in
                    Text("\(day)")
                        .font(.caption.bold())
                        .frame(width: 34, height: 34)
                        .foregroundStyle(day == today ? .white : .primary)
                        .background(day == today ? Theme.green : Theme.green.opacity(0.08),
                                    in: Circle())
                }
            }
        }
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 14) {
                    Text(hijriDateString())
                        .font(.headline)
                        .foregroundStyle(Theme.green)

                    hijriMonthGrid

                    if let days = ramadan.daysRemaining(), let date = ramadan.nextDate() {
                        ZStack {
                            Circle()
                                .stroke(Theme.gold.opacity(0.2), lineWidth: 12)
                            Circle()
                                .trim(from: 0, to: ramadanProgress(daysLeft: days))
                                .stroke(Theme.gold,
                                        style: StrokeStyle(lineWidth: 12, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            VStack(spacing: 2) {
                                Image(systemName: "moon.stars.fill")
                                    .foregroundStyle(Theme.gold)
                                if days == 0 {
                                    Text("رمضان اليوم")
                                        .font(.headline.bold())
                                        .foregroundStyle(Theme.green)
                                } else {
                                    Text("\(days)")
                                        .font(.system(size: 40, weight: .bold))
                                        .foregroundStyle(Theme.green)
                                    Text("يوم على رمضان")
                                        .font(.caption.bold())
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .frame(width: 150, height: 150)
                        if days > 0 {
                            Text("الموافق تقريبًا \(date.formatted(date: .long, time: .omitted))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text("اللهم بلغنا رمضان")
                            .font(.subheadline.bold())
                            .foregroundStyle(Theme.gold)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            Section("المناسبات الإسلامية القادمة") {
                ForEach(sortedOccasions) { occasion in
                    HStack(spacing: 12) {
                        Image(systemName: "moon.stars.fill")
                            .foregroundStyle(Theme.gold)
                            .frame(width: 32, height: 32)
                            .background(Theme.gold.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(occasion.name)
                                .font(.body.weight(.semibold))
                            Text(occasion.note)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let date = occasion.nextDate() {
                                Text(date.formatted(date: .long, time: .omitted))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        if let days = occasion.daysRemaining() {
                            Text(days == 0 ? "اليوم" : "بعد \(days) يوم")
                                .font(.caption.bold())
                                .foregroundStyle(Theme.green)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            Section {
                Text("التواريخ تقريبية بحسب تقويم أم القرى، وقد تختلف يومًا بحسب رؤية الهلال في بلدك.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("التقويم الهجري")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - أسماء الله الحسنى

struct AsmaView: View {
    @State private var searchText = ""

    private var filtered: [(name: String, meaning: String)] {
        if searchText.isEmpty { return AsmaData.all }
        return AsmaData.all.filter {
            $0.name.contains(searchText) || $0.meaning.contains(searchText)
        }
    }

    var body: some View {
        List {
            Section {
                Text("«ولله الأسماء الحسنى فادعوه بها» — تسعة وتسعون اسمًا، من أحصاها دخل الجنة.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.green)
            }
            ForEach(Array(filtered.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(index + 1)")
                        .font(.caption.bold())
                        .frame(width: 32, height: 32)
                        .background(Theme.green.opacity(0.12), in: Circle())
                        .foregroundStyle(Theme.green)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.name)
                            .font(.title3.bold())
                            .foregroundStyle(Theme.green)
                        Text(item.meaning)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineSpacing(4)
                    }
                }
                .padding(.vertical, 3)
            }
        }
        .navigationTitle("أسماء الله الحسنى")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "ابحث عن اسم أو معنى")
    }
}
