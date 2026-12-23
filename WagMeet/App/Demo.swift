import CryptoKit
import DogKit
import SwiftUI

extension AppModel {
    static func launch() -> AppModel {
        #if DEBUG
        if Demo.isReset { try? Vault.standard().erase(); Identity.erase() }
        if let demo = Demo.model() { return demo }
        #endif
        return AppModel()
    }
}

#if DEBUG
/// A made-up pack for screenshots and UI checks. Debug builds only, never saved.
/// `WAG_DEMO=pack|empty|new`, `WAG_TAB=park|pack|finds|me|sniff`, `WAG_HOUR=0...23`, `WAG_MONTH=1...12`, `WAG_DAY=1...31`,
/// `WAG_WEAR=flowerCrown,shades`, `WAG_FIND=golden_ball`, `WAG_QUIET=1`, `WAG_LEFT=3` (stops the paw check there).
enum Demo {
    private static let settings = ProcessInfo.processInfo.environment
    static var tab: RootView.Tab? { settings["WAG_TAB"].flatMap(RootView.Tab.init) }

    /// `WAG_SCREEN` opens one screen on its own.
    @ViewBuilder static func screen(_ model: AppModel) -> some View {
        switch settings["WAG_SCREEN"] {
        case "tag": pushed { TagView(id: model.wag.friends[4].id) {} }
        case "met": MetView(met: .init(id: model.wag.friends[4].id, tag: model.wag.friends[4].tag, isNew: true), mine: model.wag.dog) {}
        case "brought": BroughtView(find: Finds.named(settings["WAG_FIND"] ?? "bell") ?? Finds.all[0])
        case "find": FindCard(find: Finds.named("wishbone") ?? Finds.all[0])
        case "missing": FindCard(find: Finds.named("fallen_star") ?? Finds.all[0])
        case "dressup": DressUpView()
        case "share": ShareDogView()
        case "maker": MakerDemo()
        case "draw": OnboardingView(start: .draw, tag: model.wag.dog)
        case "facts": OnboardingView(start: .facts, tag: model.wag.dog)
        case "promise": OnboardingView(start: .promise, tag: model.wag.dog)
        case "ontag": EditFactsSheet()
        case "report": ReportSheet(friend: model.wag.friends[4]) { _ in }
        case "help": HelpSheet()
        case "rules": pushed { RulesView() }
        case "safety": pushed { SafetyView() }
        case "settings": pushed { SettingsView() }
        case "reminders": pushed { RemindersView() }
        case "audience": AudienceSheet()
        case "parkname": ParkNameSheet()
        case "human": HumanSheet(friend: model.wag.friends[4])
        case "walks": pushed { WalksView() }
        case "paw": pushed { PawCheckView(stoppedAt: settings["WAG_LEFT"].flatMap(Int.init)) }
        case "guide": pushed { FirstHelloView() }
        case "grownup": TabPage(title: "Sniff") { GrownUpGate {} }
        case "remember": RememberSheet()
        case "emptypark": ParkView {}.environment(empty)
        case "emptypack": PackView {}.environment(empty)
        case "emptyfinds": FindsView().environment(empty)
        case "emptywalks": pushed { WalksView() }.environment(empty)
        default: EmptyView()
        }
    }

    /// With a back button, the way it is reached in the app.
    private static func pushed<Screen: View>(@ViewBuilder _ page: @escaping () -> Screen) -> some View {
        NavigationStack(path: .constant([0])) { Color.clear.navigationTitle("Luna").navigationDestination(for: Int.self) { _ in page() } }
    }

    static var isReset: Bool { settings["WAG_RESET"] == "1" }
    /// Freezes the dogs, so tests aren't chasing them.
    static var isStill: Bool { settings["WAG_STILL"] == "1" }
    static var hasScreen: Bool { settings["WAG_SCREEN"] != nil }

    private struct MakerDemo: View {
        @State private var look = Breed.named("shiba").look
        @State private var breed = "shiba"
        var body: some View { MakerView(look: $look, breed: $breed, title: "Redraw Bean", done: "Done") {}.closable {} }
    }

    private static let empty: AppModel = {
        var wag = Wag()
        wag.dog = DogTag(name: "Luna", breed: "husky", look: Breed.named("husky").look, wearing: [.bandana])
        wag.isAdult = true
        return AppModel(demo: wag, key: .init(), now: .now)
    }()

    static func model() -> AppModel? {
        guard let kind = settings["WAG_DEMO"] else { return nil }
        let calendar = Calendar.current
        var today = Date.now
        if let month = settings["WAG_MONTH"].flatMap(Int.init), let there = calendar.date(from: DateComponents(year: calendar.component(.year, from: today), month: month, day: settings["WAG_DAY"].flatMap(Int.init) ?? 22)) { today = there }
        let now = calendar.date(bySettingHour: settings["WAG_HOUR"].flatMap(Int.init) ?? 14, minute: 5, second: 0, of: today) ?? today
        var wag = Wag()
        guard kind != "new" else { return AppModel(demo: wag, key: .init(), now: now) }
        wag.dog = DogTag(name: "Luna", breed: "husky", look: Breed.named("husky").look, plays: [.chase, .fetch], space: .easygoing, shots: Shots(until: now.addingTimeInterval(95 * 86_400)))
        wag.park = "Willow Park"
        wag.isAdult = settings["WAG_ADULT"] != "0"
        guard kind == "pack" else { return AppModel(demo: wag, key: .init(), now: now) }

        let cast: [(name: String, breed: String, space: DogTag.Space, minutes: Double?, wearing: [Wear])] = [
            ("Biscuit", "corgi", .easygoing, -20, [.bandana]), ("Mochi", "samoyed", .easygoing, -50, [.flowerCrown]), ("Buddy", "golden", .slowHello, -5, []),
            ("Pepper", "dachshund", .needsSpace, 40, [.beanie]), ("Bean", "shiba", .slowHello, nil, []), ("Olive", "pug", .easygoing, nil, [.shades]), ("Scout", "beagle", .easygoing, nil, []),
        ]
        for dog in cast {
            let tag = DogTag(name: dog.name, breed: dog.breed, look: Breed.named(dog.breed).look, plays: [.chase, .nap], space: dog.space, wearing: dog.wearing,
                             shots: dog.name == "Bean" ? Shots(until: now.addingTimeInterval(120 * 86_400)) : nil)
            guard case let .new(id) = wag.meet(Sniff(tag: tag, key: Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation), at: "Willow Park", on: now.addingTimeInterval(-9 * 86_400)) else { continue }
            guard dog.name != "Scout" else { continue }
            wag.setWalkBuddy(id, true)
            if let minutes = dog.minutes { wag.receive(.walk(park: "Willow Park", starts: now.addingTimeInterval(minutes * 60)), from: id) }
        }
        for (name, breed) in [("Ziggy", "dalmatian"), ("Poppy", "poodle")] {
            wag.remember(DogTag(name: name, breed: breed, look: Breed.named(breed).look), at: "Willow Park", on: now)
        }
        wag.setHuman("Priya", of: wag.friends[4].id)

        // Six weeks of walks, some short, some with company.
        for day in stride(from: 40, through: 1, by: -1) where day % 7 != 3 && day % 5 != 4 {
            guard let start = calendar.date(byAdding: .day, value: -day, to: now) else { continue }
            wag.startWalk(.walk(park: day % 6 == 0 ? "The canal" : "Willow Park", starts: start, leavingNow: true), now: start)
            wag.endWalk(now: start.addingTimeInterval(day % 4 == 0 ? 300 : 2400))
            guard let walk = wag.walks.first else { continue }
            if day % 3 != 0 { wag.toggle(wag.friends[0].id, on: walk.id) }
            if day % 4 == 1 { wag.toggle(wag.friends[4].id, on: walk.id) }
        }
        // One more, this morning, that came home with the thing in the picture.
        if let wanted = settings["WAG_FIND"] {
            let out = now.addingTimeInterval(-3600)
            for _ in 0..<4000 {
                var morning = wag
                morning.startWalk(.walk(park: "Willow Park", starts: out, leavingNow: true), now: out)
                morning.endWalk(now: out.addingTimeInterval(1800))
                guard let walk = morning.walks.first, walk.finds.contains(wanted) else { continue }
                for friend in morning.friends.prefix(3) where friend.tag.name != "Mochi" { morning.toggle(friend.id, on: walk.id) }
                wag = morning
                break
            }
        }
        for find in wag.atTheDoor { wag.pickUp(find) }
        let clothes = settings["WAG_WEAR"]?.split(separator: ",").compactMap { Wear(rawValue: String($0)) }
        wag.wear(clothes ?? (Season(now) == .winter ? [.beanie, .bandana] : [.bandana]))
        wag.setQuiet(settings["WAG_QUIET"] == "1")
        wag.reminders = Reminders(morning: 480, evening: 1080, days: Set(2...6))
        if settings["WAG_WALK"] == "1" { wag.startWalk(.walk(park: "Willow Park", starts: now, leavingNow: true), now: now.addingTimeInterval(-240)) }
        // Long enough out that something is on its way home.
        if settings["WAG_WALK"] == "long" { wag.startWalk(.walk(park: "Willow Park", starts: now.addingTimeInterval(-2400), leavingNow: true), now: now.addingTimeInterval(-2400)) }
        return AppModel(demo: wag, key: .init(), now: now, sharing: settings["WAG_SHARING"] == "off" ? .notSetUp : .ready)
    }
}
#endif
