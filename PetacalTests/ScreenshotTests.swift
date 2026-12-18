import Foundation
import PetaCore
import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Petacal

/// Draws the calendar with fictional events and saves PNGs, so the layout can be looked at after every CI run.
/// The files go to the folder in PETACAL_SHOTS (default /tmp/petacal-shots).
@Suite(.serialized) struct ScreenshotTests {
    /// English sample data when the tests run in English (CI: xcodebuild -testLanguage en -testRegion US).
    /// The amounts stay the same numbers: in dollars they are cents ($33.00 for 3300).
    static var english: Bool { Locale.current.language.languageCode?.identifier != "ja" }
    static func T(_ ja: String, _ en: String) -> String { english ? en : ja }

    private static let folder = URL(fileURLWithPath:
        ProcessInfo.processInfo.environment["PETACAL_SHOTS"] ?? "/tmp/petacal-shots")

    /// Fictional events around today: long titles, several-day spans, a crowded day and overlapping times.
    private static func sample() -> [EventItem] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let weekStart = DayKey(date: today, calendar: calendar).startOfWeek(calendar: calendar).date(calendar: calendar)!
        let blue = RGB(red: 0, green: 0.53, blue: 1)
        let green = RGB(red: 0.2, green: 0.78, blue: 0.35)
        let orange = RGB(red: 1, green: 0.58, blue: 0)
        var items: [EventItem] = []
        func add(_ title: String, day: Int, hour: Double? = nil, length: Double = 1, days: Int = 1,
                 calendarName: String, color: RGB) {
            let base = calendar.date(byAdding: .day, value: day, to: weekStart)!
            let start = hour.map { base.addingTimeInterval($0 * 3600) } ?? base
            let end = hour == nil
                ? calendar.date(byAdding: .day, value: days, to: base)!.addingTimeInterval(-1)
                : start.addingTimeInterval(length * 3600)
            items.append(EventItem(id: "s\(items.count)|\(start.timeIntervalSince1970)", eventIdentifier: "s\(items.count)",
                                   title: title, start: start, end: end, isAllDay: hour == nil,
                                   calendarID: calendarName, calendarTitle: calendarName, calendarColor: color,
                                   location: hour == nil ? nil : T("みどり台ビル 3階", "Greenhill Bldg, 3F")))
        }
        add(T("展示会の設営と本番（そらまめホール）とても長い題名の予定", "Expo setup and show day (Soramame Hall), a very long event title"), day: 1, days: 3, calendarName: T("仕事", "Work"), color: blue)
        add(T("出張（みなと市）", "Business trip (Harbor City)"), day: 3, days: 2, calendarName: T("仕事", "Work"), color: blue)
        add(T("ソラマメーズ遠征とライブ鑑賞の旅", "Soramames tour and concert trip"), day: 5, days: 4, calendarName: T("プライベート", "Personal"), color: green)
        add(T("架空の記念日", "Fictional anniversary"), day: 0, calendarName: T("家族", "Family"), color: orange)
        add(T("家族で買い出しと大掃除の相談", "Family shopping and cleaning plan"), day: 6, calendarName: T("家族", "Family"), color: orange)
        for index in 0..<6 {
            add(T("同じ日の予定その\(index + 1) 題名が長い場合", "Same-day event \(index + 1) with a long title"), day: 2, calendarName: index % 2 == 0 ? T("仕事", "Work") : T("家族", "Family"),
                color: index % 2 == 0 ? blue : orange)
        }
        add(T("週次ミーティング", "Weekly meeting"), day: 3, hour: 10, calendarName: T("仕事", "Work"), color: blue)
        add(T("そらまめ商店 打ち合わせ", "Meeting at Soramame Store"), day: 3, hour: 10.5, length: 1.5, calendarName: T("仕事", "Work"), color: blue)
        add(T("資料の確認", "Review the slides"), day: 3, hour: 11, length: 0.5, calendarName: T("仕事", "Work"), color: blue)
        add(T("歯医者", "Dentist"), day: 4, hour: 9, length: 0.25, calendarName: T("プライベート", "Personal"), color: green)
        add(T("懇親会", "Team dinner"), day: 4, hour: 12, length: 2, calendarName: T("プライベート", "Personal"), color: green)
        add(T("企画レビュー", "Plan review"), day: 1, hour: 13, length: 1, calendarName: T("仕事", "Work"), color: blue)
        add(T("来月の計画", "Next month's plan"), day: 10, hour: 9, calendarName: T("仕事", "Work"), color: blue)
        add(T("実家へ帰省", "Visit my parents"), day: -5, days: 3, calendarName: T("家族", "Family"), color: orange)
        return items
    }

    /// Fictional records in the current month and the two before it.
    private static func sampleContainer() throws -> ModelContainer {
        let container = try ModelContainer(for: Record.self, RecordPhoto.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let first = calendar.date(from: calendar.dateComponents([.year, .month], from: today))!
        func day(_ offset: Int, monthsBack: Int = 0) -> Date {
            let base = calendar.date(byAdding: .month, value: -monthsBack, to: first)!
            return calendar.date(byAdding: .day, value: offset, to: base)!
        }
        let samples: [Record] = [
            Record(day: day(2), kind: .oshi, title: T("ソラマメーズ 新譜を購入", "Soramames new album"), category: T("ライブ・音楽", "Concerts"), amount: -3300),
            Record(day: day(6), kind: .balance, title: T("フリマの売り上げ", "Flea market sales"), category: T("副収入", "Side income"), amount: 3200),
            Record(day: day(7), kind: .balance, title: T("まとめ買い", "Bulk shopping"), category: T("食費", "Food"), amount: -2000),
            Record(day: day(calendar.component(.day, from: today) - 1), kind: .balance, title: T("ポイント還元", "Points cashback"),
                   category: T("副収入", "Side income"), amount: 5400),
            Record(day: day(calendar.component(.day, from: today) - 1), kind: .free, title: T("公園を散歩", "Walk in the park"), memo: T("紅葉がきれいだった", "The autumn leaves were lovely")),
            Record(day: day(13), kind: .balance, title: T("家電の買い替え", "New kitchen appliance"), category: T("日用品", "Household"), amount: -8800),
            Record(day: day(18), kind: .oshi, title: T("遠征の交通費", "Travel for the tour"), category: T("ライブ・音楽", "Concerts"), amount: -8800),
            Record(day: day(4, monthsBack: 1), kind: .balance, title: T("副業の入金", "Side job payment"), category: T("副収入", "Side income"), amount: 12000),
            Record(day: day(9, monthsBack: 1), kind: .balance, title: T("食材", "Groceries"), category: T("食費", "Food"), amount: -4300),
            Record(day: day(3, monthsBack: 2), kind: .balance, title: T("修理代", "Repair"), category: T("日用品", "Household"), amount: -6500),
        ]
        // A plain coloured square stands in for a photo.
        let square = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 200)).image { context in
            UIColor.systemTeal.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
            UIColor.systemYellow.setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 50, y: 50, width: 100, height: 100))
        }
        samples[0].photos = [RecordPhoto(data: square.jpegData(compressionQuality: 0.8) ?? Data(), order: 0)]
        for record in samples { container.mainContext.insert(record) }
        try container.mainContext.save()
        return container
    }

    private func shoot(_ name: String, mode: CalendarMode, pattern: MonthPattern = .bars,
                       style: UIUserInterfaceStyle = .dark) async throws {
        UserDefaults.standard.set(mode.rawValue, forKey: "calendar.mode")
        UserDefaults.standard.set(pattern.rawValue, forKey: "calendar.pattern")
        try await render(name, style: style, view: AnyView(NavigationStack { CalendarScreen() }))
    }

    private static let phone = CGSize(width: 402, height: 874)

    /// `wide` draws the view the way a wide screen would (regular width), at the given size.
    /// The bars around it are not the real ones there: see `deviceRoot` for those.
    private func render(_ name: String, style: UIUserInterfaceStyle, size: CGSize = ScreenshotTests.phone,
                        wide: Bool = false, largest: Bool = false, freePlan: Bool = false,
                        section: AppRouter.Section = .calendar, view: AnyView) async throws {
        let defaults = UserDefaults(suiteName: "petacal-tests-shots")!
        defaults.removePersistentDomain(forName: "petacal-tests-shots")
        let container = try ScreenshotTests.sampleContainer()
        let root = view
            .dynamicTypeSize(largest ? .accessibility5 : .large)
            .environment(CalendarStore(sample: ScreenshotTests.sample()))
            .environment(ColorStore(defaults: defaults))
            .environment(LockGate(defaults: defaults))
            .environment(UndoCenter())
            .environment(EntitlementStore(forced: !freePlan))
            .environment({ let router = AppRouter(); router.section = section; return router }())
            .modelContainer(container)
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        // A zero size means: whatever the device's own scene gives (real bars, real size classes).
        let frame = size == .zero ? (scene?.coordinateSpace.bounds ?? CGRect(origin: .zero, size: ScreenshotTests.phone))
            : CGRect(origin: .zero, size: size)
        let window = scene.map { UIWindow(windowScene: $0) } ?? UIWindow(frame: frame)
        window.frame = frame
        if wide {
            window.traitOverrides.horizontalSizeClass = .regular
            window.traitOverrides.verticalSizeClass = .regular
        }
        window.overrideUserInterfaceStyle = style
        window.rootViewController = UIHostingController(rootView: root)
        window.makeKeyAndVisible()
        try await Task.sleep(for: .milliseconds(1200))
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        try FileManager.default.createDirectory(at: ScreenshotTests.folder, withIntermediateDirectories: true)
        let data = try #require(image.pngData())
        try data.write(to: ScreenshotTests.folder.appendingPathComponent((ScreenshotTests.english ? "en-" : "") + "\(name).png"))
        window.isHidden = true
        #expect(data.count > 10_000)
    }

    /// iPad and the inner display of iPhone Duo: the month with the day's list beside it, records and stats in columns.
    @Test func wideScreens() async throws {
        UserDefaults.standard.set(CalendarMode.month.rawValue, forKey: "calendar.mode")
        UserDefaults.standard.set(MonthPattern.bars.rawValue, forKey: "calendar.pattern")
        let calendar = AnyView(NavigationStack { CalendarScreen() })
        try await render("wide-1194-month-light", style: .light, size: CGSize(width: 1194, height: 834), wide: true, view: calendar)
        try await render("wide-834-month-dark", style: .dark, size: CGSize(width: 834, height: 1194), wide: true, view: calendar)
        try await render("wide-867-month-light", style: .light, size: CGSize(width: 867, height: 669), wide: true, view: calendar)
        try await render("wide-1194-records-light", style: .light, size: CGSize(width: 1194, height: 834), wide: true,
                         view: AnyView(NavigationStack { RecordsScreen() }))
        try await render("wide-1194-stats-dark", style: .dark, size: CGSize(width: 1194, height: 834), wide: true,
                         view: AnyView(NavigationStack { StatsScreen() }))
    }

    /// The whole app at the size of the device the tests run on, with its real bars
    /// (run again on an iPad and on the iPhone Duo simulator in CI).
    @Test func deviceRoot() async throws {
        UserDefaults.standard.set(CalendarMode.month.rawValue, forKey: "calendar.mode")
        UserDefaults.standard.set(MonthPattern.bars.rawValue, forKey: "calendar.pattern")
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let bounds = scene?.coordinateSpace.bounds ?? .zero
        let traits = scene?.traitCollection
        // On iPhone Duo, CI runs this again open ("flat") and half folded ("half").
        let posture = ProcessInfo.processInfo.environment["PETACAL_POSTURE"].map { "-\($0)" } ?? ""
        let name = "device-\(Int(bounds.width))x\(Int(bounds.height))"
            + (traits?.horizontalSizeClass == .regular ? "-regular" : "-compact") + posture
        try await render("\(name)-root-light", style: .light, size: .zero, view: AnyView(RootView()))
        try await render("\(name)-root-dark", style: .dark, size: .zero, view: AnyView(RootView()))
    }

    /// App Store screenshots: the whole app at the device's own size (CI runs this on each store size;
    /// tools/store_screenshots.py keeps only the sizes App Store Connect accepts and removes the alpha).
    @Test func storeShots() async throws {
        UserDefaults.standard.set(CalendarMode.month.rawValue, forKey: "calendar.mode")
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let bounds = scene?.coordinateSpace.bounds ?? .zero
        let posture = ProcessInfo.processInfo.environment["PETACAL_POSTURE"].map { "-\($0)" } ?? ""
        let name = "store-\(Int(bounds.width))x\(Int(bounds.height))\(posture)"
        UserDefaults.standard.set(MonthPattern.bars.rawValue, forKey: "calendar.pattern")
        try await render("\(name)-1-month", style: .light, size: .zero, view: AnyView(RootView()))
        try await render("\(name)-2-records", style: .light, size: .zero, section: .records, view: AnyView(RootView()))
        try await render("\(name)-3-stats", style: .light, size: .zero, section: .stats, view: AnyView(RootView()))
        UserDefaults.standard.set(MonthPattern.photo.rawValue, forKey: "calendar.pattern")
        try await render("\(name)-4-photos", style: .dark, size: .zero, view: AnyView(RootView()))
        UserDefaults.standard.set(MonthPattern.bars.rawValue, forKey: "calendar.pattern")
    }

    /// The free plan: the Pro screen and where the paid features are.
    @Test func freePlan() async throws {
        try await render("paywall-light", style: .light, freePlan: true, view: AnyView(PaywallSheet(reason: String(localized: "候補日をつくるのは Pro の機能です"))))
        try await render("paywall-dark", style: .dark, freePlan: true, view: AnyView(PaywallSheet(reason: nil)))
        try await render("stats-free-light", style: .light, freePlan: true, view: AnyView(NavigationStack { StatsScreen() }))
        try await render("settings-free-dark", style: .dark, freePlan: true, view: AnyView(NavigationStack { SettingsScreen() }))
    }

    @Test func largestText() async throws {
        UserDefaults.standard.set(CalendarMode.month.rawValue, forKey: "calendar.mode")
        UserDefaults.standard.set(MonthPattern.bars.rawValue, forKey: "calendar.pattern")
        try await render("ax5-month-light", style: .light, largest: true, view: AnyView(NavigationStack { CalendarScreen() }))
        try await render("ax5-records-dark", style: .dark, largest: true, view: AnyView(NavigationStack { RecordsScreen() }))
    }

    @Test func monthBarsDark() async throws { try await shoot("month-bars-dark", mode: .month) }
    @Test func monthBarsLight() async throws { try await shoot("month-bars-light", mode: .month, style: .light) }
    @Test func monthDots() async throws { try await shoot("month-dots-dark", mode: .month, pattern: .dots) }
    @Test func monthAmount() async throws { try await shoot("month-amount-light", mode: .month, pattern: .amount, style: .light) }
    @Test func monthPhoto() async throws { try await shoot("month-photo-dark", mode: .month, pattern: .photo) }

    @Test func searchAndColors() async throws {
        try await render("search-light", style: .light, view: AnyView(NavigationStack { SearchScreen(query: "会") }))
        try await render("colors-dark", style: .dark, view: AnyView(NavigationStack { ColorSettingsScreen() }))
    }
    @Test func week() async throws { try await shoot("week-dark", mode: .week) }
    @Test func day() async throws { try await shoot("day-light", mode: .day, style: .light) }

    @Test func extras() async throws {
        UserDefaults.standard.set(15000, forKey: "budget.oshi")
        try await render("stats-budget-light", style: .light, view: AnyView(NavigationStack { StatsScreen() }))
        UserDefaults.standard.removeObject(forKey: "budget.oshi")
        try await render("slots-light", style: .light, view: AnyView(SlotsSheet()))
        try await render("bulk-dark", style: .dark, view: AnyView(BulkPhotosSheet()))
        let stats = StatsCalculator.monthStats([
            RecordAmount(kind: .balance, category: "副収入", amount: 8600), RecordAmount(kind: .balance, category: "食費", amount: -2000),
            RecordAmount(kind: .balance, category: "日用品", amount: -8800), RecordAmount(kind: .oshi, category: "ライブ・音楽", amount: -12100),
        ])
        try await render("summary-light", style: .light, view: AnyView(SummarySheet(year: 2026, month: 11, stats: stats)))
    }

    @Test func recordsAndStats() async throws {
        try await render("records-light", style: .light, view: AnyView(NavigationStack { RecordsScreen() }))
        try await render("stats-dark", style: .dark, view: AnyView(NavigationStack { StatsScreen() }))
        try await render("stats-light", style: .light, view: AnyView(NavigationStack { StatsScreen() }))
        try await render("record-editor-dark", style: .dark, view: AnyView(
            RecordEditor(target: .new(Calendar.current.startOfDay(for: Date())))))
        try await render("settings-calendars-light", style: .light, view: AnyView(NavigationStack { VisibleCalendarsScreen() }))
    }

    @Test func importText() async throws {
        let text = ScreenshotTests.T("来週の打ち合わせ、18日(水)15時からでお願いします。場所は会議室Bです。25日の懇親会は19時スタートです！",
                                     "Next week's meeting is on the 18th at 3pm, in Room B. The team dinner on the 25th starts at 7pm!")
        try await render("import-text-light", style: .light, view: AnyView(
            ImportTextSheet(sheet: .constant(nil), text: text, searchNow: true)))
        try await render("import-text-empty-dark", style: .dark, view: AnyView(ImportTextSheet(sheet: .constant(nil))))
    }

    @Test func quickAdd() async throws {
        let start = Calendar.current.startOfDay(for: Date())
        for (name, style) in [("quick-add-dark", UIUserInterfaceStyle.dark), ("quick-add-light", .light)] {
            try await render(name, style: style, view: AnyView(
                QuickAddSheet(start: start, allDay: true, sheet: .constant(nil), text: ScreenshotTests.T("明日15時 打ち合わせ", "Meeting tomorrow 3pm"))))
        }
    }
}
