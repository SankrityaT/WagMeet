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
/// `WAG_DEMO=pack|empty|new`, `WAG_TAB=park|pack|me|sniff`, `WAG_HOUR=0...23`.
enum Demo {
    private static let settings = ProcessInfo.processInfo.environment
    static var tab: RootView.Tab? { settings["WAG_TAB"].flatMap(RootView.Tab.init) }

    /// `WAG_SCREEN` opens one screen on its own.
    @ViewBuilder static func screen(_ model: AppModel) -> some View {
        switch settings["WAG_SCREEN"] {
        case "tag": NavigationStack { TagView(id: model.wag.friends[4].id) {} }
        case "met": ZStack { Tone.ball.ignoresSafeArea(); ScentRings().ignoresSafeArea(); ScrollView { MetView(met: .init(id: model.wag.friends[4].id, tag: model.wag.friends[4].tag, isNew: true), mine: model.wag.dog, openPack: {}, showMine: {}) } }
        case "maker": MakerDemo()
        case "facts": FactsDemo()
        case "promise": OnboardingView(start: .promise, tag: model.wag.dog)
        case "safety": NavigationStack { SafetyView() }
        case "audience": Color.clear.sheet(isPresented: .constant(true)) { AudienceSheet() }
        case "diary": NavigationStack { DiaryView() }
        case "paw": NavigationStack { PawCheckView() }
        case "hello": NavigationStack { FirstHelloView() }
        case "grownup": ZStack { Tone.paper.ignoresSafeArea(); GrownUpGate {} }
        case "remember": RememberSheet()
        case "emptypark": ParkView {}.environment(empty)
        case "emptypack": PackView {}.environment(empty)
        default: EmptyView()
        }
    }
    static var isReset: Bool { settings["WAG_RESET"] == "1" }
    /// Freezes the dogs, so tests aren't chasing them.
    static var isStill: Bool { settings["WAG_STILL"] == "1" }
    static var hasScreen: Bool { settings["WAG_SCREEN"] != nil }

    private struct MakerDemo: View {
        @State private var look = Breed.named("shiba").look
        @State private var breed = "shiba"
        var body: some View { MakerView(look: $look, breed: $breed) {} }
    }
    private struct FactsDemo: View {
        @State private var tag = DogTag(name: "Luna", look: Breed.named("husky").look, plays: [.chase], space: .needsSpace)
        var body: some View { ScrollView { FactsForm(tag: $tag).padding(20).readable() }.background(Tone.paper) }
    }

    private static let empty: AppModel = {
        var wag = Wag()
        wag.dog = DogTag(name: "Luna", breed: "husky", look: Breed.named("husky").look)
        wag.isAdult = true
        return AppModel(demo: wag, key: .init(), now: .now)
    }()

    static func model() -> AppModel? {
        guard let kind = settings["WAG_DEMO"] else { return nil }
        let hour = settings["WAG_HOUR"].flatMap(Int.init) ?? 14
        let now = Calendar.current.date(bySettingHour: hour, minute: 5, second: 0, of: .now) ?? .now
        var wag = Wag()
        guard kind != "new" else { return AppModel(demo: wag, key: .init(), now: now) }
        wag.dog = DogTag(name: "Luna", breed: "husky", look: Breed.named("husky").look, plays: [.chase, .fetch], space: .easygoing)
        wag.park = "Willow Park"
        wag.isAdult = settings["WAG_ADULT"] != "0"
        guard kind == "pack" else { return AppModel(demo: wag, key: .init(), now: now) }

        let cast: [(String, String, DogTag.Space, Double?)] = [
            ("Biscuit", "corgi", .easygoing, -20), ("Mochi", "samoyed", .easygoing, -50), ("Buddy", "golden", .slowHello, -5), ("Pepper", "dachshund", .needsSpace, 40),
            ("Bean", "shiba", .slowHello, nil), ("Olive", "pug", .easygoing, nil), ("Scout", "beagle", .easygoing, nil),
        ]
        for (name, breed, space, minutes) in cast {
            let tag = DogTag(name: name, breed: breed, look: Breed.named(breed).look, plays: [.chase, .nap], space: space)
            guard case let .new(id) = wag.meet(Sniff(tag: tag, key: Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation), at: "Willow Park", on: now) else { continue }
            guard name != "Scout" else { continue }
            wag.setWalkBuddy(id, true)
            if let minutes { wag.receive(.walk(park: "Willow Park", starts: now.addingTimeInterval(minutes * 60)), from: id) }
        }
        for (name, breed) in [("Ziggy", "dalmatian"), ("Poppy", "poodle")] {
            wag.remember(DogTag(name: name, breed: breed, look: Breed.named(breed).look), at: "Willow Park", on: now)
        }
        for day in 1...3 {
            let then = now.addingTimeInterval(Double(day) * -2 * 86_400)
            wag.startWalk(.walk(park: "Willow Park", starts: then), now: then)
            if let walk = wag.walks.first { wag.toggle(wag.friends[day].id, on: walk.id); wag.toggle(wag.friends[0].id, on: walk.id) }
        }
        wag.endWalk()
        if settings["WAG_WALK"] == "1" { wag.startWalk(.walk(park: "Willow Park", starts: now), now: now) }
        return AppModel(demo: wag, key: .init(), now: now)
    }
}
#endif
