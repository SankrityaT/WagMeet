import Foundation

/// A dog in your pack.
public struct Friend: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public var tag: DogTag
    /// Set by sniffing in person. Without one, this is a dog you remember, kept on this phone
    /// only: their human never agreed to anything, so nothing about them ever leaves it.
    public internal(set) var key: Data?
    public var metOn: Date
    public var metAt: String?
    /// You see each other's walks. Off until you turn it on, dog by dog.
    public internal(set) var isWalkBuddy: Bool
    public internal(set) var incoming: WalkNote?

    public var hasSniffed: Bool { key != nil }
}

/// One line in the walk diary. It lives on this phone and nowhere else.
public struct Walk: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public let day: Date
    public let park: String
    public var friends: [UUID]
}

/// Everything the app knows, and every rule about who may see what. The rules are here, away
/// from the screens, so each one can be tested.
public struct Wag: Codable, Hashable, Sendable {
    public var dog: DogTag?
    public var park: String?
    public var isAdult = false
    public private(set) var isQuiet = false
    public private(set) var friends: [Friend] = []
    public private(set) var walks: [Walk] = []
    public private(set) var blocked: Set<Data> = []
    public private(set) var myWalk: WalkNote?
    /// Boxes that should be empty but might not be yet, with when they run out by themselves.
    /// Kept here so that blocking someone with no signal still takes the walk back later.
    public private(set) var owed: [String: Date] = [:]
    /// True from the moment something is left for a friend until we know it has been taken back.
    public private(set) var isOut = false
    private var hellos: [UUID: WalkNote] = [:]
    private var myKey: Data?

    public init() {}

    // MARK: Meeting

    public enum Meeting: Equatable, Sendable { case new(UUID), again(UUID), blocked }

    /// Add a dog you sniffed. Walks stay private until you say otherwise.
    @discardableResult
    public mutating func meet(_ sniff: Sniff, at place: String?, on date: Date, insteadOf remembered: UUID? = nil) -> Meeting {
        if blocked.contains(sniff.key) { return .blocked }
        if let index = friends.firstIndex(where: { $0.key == sniff.key }) {
            friends[index].tag = sniff.tag
            return .again(friends[index].id)
        }
        if let index = friends.firstIndex(where: { $0.id == remembered && $0.key == nil }) {
            friends[index].tag = sniff.tag
            friends[index].key = sniff.key
            return .new(friends[index].id)
        }
        let friend = Friend(id: UUID(), tag: sniff.tag, key: sniff.key, metOn: Self.dayOnly(date), metAt: place, isWalkBuddy: false)
        friends.append(friend)
        return .new(friend.id)
    }

    /// Add a dog from memory.
    @discardableResult
    public mutating func remember(_ tag: DogTag, at place: String?, on date: Date) -> UUID? {
        guard let clean = tag.cleaned() else { return nil }
        let friend = Friend(id: UUID(), tag: clean, key: nil, metOn: Self.dayOnly(date), metAt: place, isWalkBuddy: false)
        friends.append(friend)
        return friend.id
    }

    /// Remembered dogs this sniff might be, so Bean does not end up in the pack twice.
    public func remembered(like tag: DogTag) -> [Friend] {
        friends.filter { $0.key == nil && $0.tag.name.compare(tag.name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
    }

    // MARK: Who sees what

    public mutating func setWalkBuddy(_ id: UUID, _ on: Bool) {
        guard isAdult || !on, let index = friends.firstIndex(where: { $0.id == id && $0.key != nil }) else { return }
        friends[index].isWalkBuddy = on
        if !on { friends[index].incoming = nil; hellos[id] = nil }
    }

    /// Quiet hides you, and hides others from you. Nobody gets to watch without being seen.
    public mutating func setQuiet(_ on: Bool) {
        isQuiet = on
        guard on else { return }
        hellos = [:]
        for index in friends.indices { friends[index].incoming = nil }
    }

    public var walkBuddies: [Friend] { friends.filter { $0.isWalkBuddy && $0.key != nil } }
    /// Exactly who would see a walk started right now.
    public var audience: [Friend] { isQuiet || !isAdult ? [] : walkBuddies }

    public func atThePark(_ now: Date) -> [Friend] {
        audience.filter { $0.incoming?.park != nil && $0.incoming?.isLive(now) == true && $0.incoming?.hasStarted(now) == true }
    }

    public func onTheirWay(_ now: Date) -> [Friend] {
        audience.filter { $0.incoming?.park != nil && $0.incoming?.isLive(now) == true && $0.incoming?.hasStarted(now) == false }
    }

    /// Gone from the pack. They are not told, and nothing changes on their side except that
    /// your walks stop appearing.
    public mutating func forget(_ id: UUID) {
        friends.removeAll { $0.id == id }
        hellos[id] = nil
        for index in walks.indices { walks[index].friends.removeAll { $0 == id } }
    }

    /// Gone, and kept out: the same phone cannot be sniffed back in.
    public mutating func block(_ id: UUID) {
        if let key = friends.first(where: { $0.id == id })?.key { blocked.insert(key) }
        forget(id)
    }

    public mutating func unblockEveryone() { blocked = [] }

    // MARK: Walking

    public mutating func startWalk(_ note: WalkNote, now: Date) {
        guard note.isLive(now), let park = note.park else { return }
        myWalk = note
        let day = Self.dayOnly(note.starts ?? now)
        if !walks.contains(where: { $0.day == day && $0.park == park }) {
            walks.insert(Walk(id: UUID(), day: day, park: park, friends: []), at: 0)
        }
    }

    public mutating func endWalk() { myWalk = nil }

    /// Note who came along. For the diary.
    public mutating func toggle(_ friend: UUID, on walk: UUID) {
        guard let index = walks.firstIndex(where: { $0.id == walk }), friends.contains(where: { $0.id == friend }) else { return }
        if let at = walks[index].friends.firstIndex(of: friend) { walks[index].friends.remove(at: at) } else { walks[index].friends.append(friend) }
    }

    public mutating func deleteWalk(_ id: UUID) { walks.removeAll { $0.id == id } }

    public func walkCount(with friend: UUID) -> Int { walks.count { $0.friends.contains(friend) } }

    public mutating func say(_ hello: WalkNote.Hello, to id: UUID, now: Date) {
        guard audience.contains(where: { $0.id == id }) else { return }
        hellos[id] = .hello(hello, now: now)
    }

    /// Let go of everything that has run out. Called whenever the app looks at the clock.
    public mutating func expire(_ now: Date) {
        if let walk = myWalk, !walk.isLive(now) { myWalk = nil }
        hellos = hellos.filter { $0.value.isLive(now) }
        owed = owed.filter { $0.value > now }
        for index in friends.indices where friends[index].incoming?.isLive(now) == false { friends[index].incoming = nil }
    }

    // MARK: Sharing

    public mutating func owe(_ boxes: [String], now: Date) {
        for box in boxes { owed[box] = now.addingTimeInterval(16 * 3600) }
    }

    public mutating func willSend(_ anything: Bool) { if anything { isOut = true } }

    public mutating func sent(_ report: Postie.Report) {
        for box in report.emptied { owed[box] = nil }
        isOut = report.left > 0
    }

    /// You have asked not to be seen, but something may still be out there because the last try failed.
    public var mayStillBeSeen: Bool { !owed.isEmpty || (isOut && (isQuiet || myWalk == nil)) }

    /// What should be sitting in this friend's box. Nil means the box should be empty.
    public func note(for friend: Friend, now: Date) -> WalkNote? {
        guard audience.contains(where: { $0.id == friend.id }) else { return nil }
        let hello = hellos[friend.id].flatMap { $0.isLive(now) ? $0 : nil }
        guard var note = myWalk, note.isLive(now) else { return hello }
        note.hello = hello?.hello
        return note
    }

    /// What was found in this friend's box. An empty box clears whatever was there before.
    public mutating func receive(_ note: WalkNote?, from id: UUID) {
        guard audience.contains(where: { $0.id == id }), let index = friends.firstIndex(where: { $0.id == id }) else { return }
        friends[index].incoming = note
    }

    /// A new phone means a new key, so old pairings cannot work. Say so instead of failing quietly.
    /// Returns true if anybody needs sniffing again.
    @discardableResult
    public mutating func adopt(key: Data) -> Bool {
        defer { myKey = key }
        guard let myKey, myKey != key else { return false }
        var changed = false
        for index in friends.indices where friends[index].key != nil {
            friends[index].key = nil
            friends[index].isWalkBuddy = false
            friends[index].incoming = nil
            changed = true
        }
        return changed
    }

    /// Diary and meeting dates keep the day, never the time.
    static func dayOnly(_ date: Date) -> Date { Calendar.current.startOfDay(for: date) }
}
