import ActivityKit
import AppIntents
import WagCore

/// What the lock screen shows during a walk. It can be read by anyone who picks the phone up,
/// so it has your dog, a time and a number. No park, and nobody's name.
nonisolated struct WalkAttributes: ActivityAttributes {
    nonisolated struct ContentState: Codable, Hashable {
        var starts: Date
        var ends: Date
        var watching: Int
        /// When the walk really began, and when your dog will have found something.
        var scent: ClosedRange<Date>?
    }

    var name: String
    var look: DogLook
    var wearing: [Wear]
}

/// The "We're home" button on the lock screen. Runs inside the app.
struct EndWalkIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "End walk"
    static let isDiscoverable = false

    @MainActor static var end: (@MainActor @Sendable () async -> Void)?

    func perform() async throws -> some IntentResult {
        await Self.end?()
        return .result()
    }
}
