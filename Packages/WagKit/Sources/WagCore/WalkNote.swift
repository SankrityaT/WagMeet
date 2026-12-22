import Foundation

/// The only thing friends can send each other: "we're off to the park", or one of a few ready
/// hellos. There is no typing, so there is nothing to harass anyone with.
public struct WalkNote: Codable, Hashable, Sendable {
    public enum Hello: String, Codable, CaseIterable, Sendable { case hi, missYou, seeYouThere, goodWalk }

    /// The park's name as the sender calls it. Never coordinates.
    public var park: String?
    public var starts: Date?
    public var ends: Date
    public var hello: Hello?

    public static let maxPark = 28
    /// Nothing outlives this, whatever the sender says.
    public static let longest: TimeInterval = 4 * 3600
    static let step: TimeInterval = 15 * 60

    /// Times are rounded to a quarter hour. "Around 6" is all a friend needs. Leaving now rounds
    /// back, never forward, or the app would say you haven't left yet.
    public static func walk(park: String, starts: Date, leavingNow: Bool = false, lasting: TimeInterval = 90 * 60) -> WalkNote {
        let quarters = starts.timeIntervalSince1970 / step
        let start = Date(timeIntervalSince1970: quarters.rounded(leavingNow ? .down : .toNearestOrAwayFromZero) * step)
        return WalkNote(park: NameFilter.tidy(park), starts: start, ends: start.addingTimeInterval(min(lasting, longest)), hello: nil)
    }

    public static func hello(_ hello: Hello, now: Date) -> WalkNote {
        WalkNote(park: nil, starts: nil, ends: now.addingTimeInterval(longest), hello: hello)
    }

    public init(park: String?, starts: Date?, ends: Date, hello: Hello?) {
        self.park = park
        self.starts = starts
        self.ends = ends
        self.hello = hello
    }

    func cleaned(now: Date) -> WalkNote? {
        var note = self
        if let park {
            guard NameFilter.check(park, max: Self.maxPark) == .ok, let starts, starts <= ends,
                  ends.timeIntervalSince(starts) <= Self.longest else { return nil }
            note.park = NameFilter.tidy(park)
        } else if hello == nil { return nil }
        guard ends > now else { return nil }
        // A sender cannot park themselves in the app for a week, or announce next month.
        guard ends <= now.addingTimeInterval(12 * 3600 + Self.longest) else { return nil }
        return note
    }

    public func hasStarted(_ now: Date) -> Bool { (starts ?? .distantFuture) <= now }
    public func isLive(_ now: Date) -> Bool { ends > now }
}
