import DogKit
import Foundation
import WidgetKit

/// The little the Home Screen needs: your own dog, and how the week is going. No friends, no
/// parks and no times, because anyone standing next to you can read a Home Screen.
nonisolated struct Glance: Codable, Equatable {
    var name: String
    var look: DogLook
    var wearing: [Wear]
    /// Seven days from the start of the week.
    var weekStart: Date
    var walked: [Bool]
    var lastFind: String?
    var hasSeasons: Bool

    private static let group = "group.com.SankrityaT.WagMeet"
    private static var url: URL? { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?.appending(path: "glance.json") }

    init?(_ wag: Wag, now: Date) {
        guard let dog = wag.dog else { return nil }
        let week = wag.week(now)
        name = dog.name
        look = dog.look
        wearing = dog.wearing
        weekStart = week.first?.day ?? now
        walked = week.map(\.walked)
        lastFind = wag.walks.first { !$0.finds.isEmpty }?.finds.last
        hasSeasons = wag.hasSeasons
    }

    static let sample = Glance(name: "Luna", look: Breed.named("husky").look, wearing: [.bandana], weekStart: .now, walked: [true, true, false, true, false, false, false], lastFind: "stick", hasSeasons: true)

    private init(name: String, look: DogLook, wearing: [Wear], weekStart: Date, walked: [Bool], lastFind: String?, hasSeasons: Bool) {
        self.name = name
        self.look = look
        self.wearing = wearing
        self.weekStart = weekStart
        self.walked = walked
        self.lastFind = lastFind
        self.hasSeasons = hasSeasons
    }

    static func load() -> Glance? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Glance.self, from: data)
    }

    func save() {
        guard self != Self.load(), let url = Self.url, let data = try? JSONEncoder().encode(self) else { return }
        try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func erase() {
        guard let url else { return }
        try? FileManager.default.removeItem(at: url)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// How many days had a walk, as long as it is still the same week.
    func walks(_ now: Date) -> [Bool] {
        Calendar.current.isDate(now, equalTo: weekStart, toGranularity: .weekOfYear) ? walked : Array(repeating: false, count: 7)
    }
}
