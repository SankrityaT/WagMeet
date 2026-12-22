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
    /// What the dog's person is called, because everybody forgets. A first name you typed for
    /// yourself: it is never sent, and they never see it.
    public internal(set) var human: String?

    public var hasSniffed: Bool { key != nil }
    public static let maxHuman = 24
}

/// One line in the walk diary. It lives on this phone and nowhere else.
public struct Walk: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public let day: Date
    public let park: String
    public var friends: [UUID]
    /// Two walks in one day to the same park share a line.
    public internal(set) var times: Int
    /// What came home.
    public internal(set) var finds: [String]

    init(id: UUID = UUID(), day: Date, park: String, friends: [UUID] = [], times: Int = 1, finds: [String] = []) {
        self.id = id
        self.day = day
        self.park = park
        self.friends = friends
        self.times = times
        self.finds = finds
    }

    private enum CodingKeys: String, CodingKey { case id, day, park, friends, times, finds }

    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decode(UUID.self, forKey: .id)
        day = try box.decode(Date.self, forKey: .day)
        park = try box.decode(String.self, forKey: .park)
        friends = try box.decode([UUID].self, forKey: .friends)
        times = try box.decodeIfPresent(Int.self, forKey: .times) ?? 1
        finds = try box.decodeIfPresent([String].self, forKey: .finds) ?? []
    }
}

/// How often something has come home, and where it first turned up.
public struct Found: Codable, Hashable, Sendable {
    public internal(set) var count: Int
    public let firstOn: Date
    public let firstAt: String
}

/// When your phone should nudge you. It does this by itself: nobody else ever knows.
public struct Reminders: Codable, Hashable, Sendable {
    /// Minutes after midnight, or nil when off.
    public var morning: Int?
    public var evening: Int?
    /// 1 is Sunday, the way the calendar counts.
    public var days: Set<Int>
    /// A nudge at the start of the month your dog's shots run out.
    public var shots: Bool

    public init(morning: Int? = nil, evening: Int? = nil, days: Set<Int> = Set(1...7), shots: Bool = false) {
        self.morning = morning
        self.evening = evening
        self.days = days
        self.shots = shots
    }

    private enum CodingKeys: String, CodingKey { case morning, evening, days, shots }

    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        morning = try box.decodeIfPresent(Int.self, forKey: .morning)
        evening = try box.decodeIfPresent(Int.self, forKey: .evening)
        days = try box.decodeIfPresent(Set<Int>.self, forKey: .days) ?? Set(1...7)
        shots = try box.decodeIfPresent(Bool.self, forKey: .shots) ?? false
    }

    public var isOn: Bool { !days.isEmpty && (morning != nil || evening != nil) }
    public var slots: [(day: Int, minute: Int)] {
        days.sorted().flatMap { day in [morning, evening].compactMap(\.self).map { (day: day, minute: $0) } }
    }
}

/// Everything the app knows, and every rule about who may see what. The rules are here, away
/// from the screens, so each one can be tested.
public struct Wag: Codable, Hashable, Sendable {
    public var dog: DogTag?
    public var park: String?
    public var isAdult = false
    /// The park follows the calendar. Some people would rather it didn't snow.
    public var hasSeasons = true
    public var reminders = Reminders()
    public private(set) var isQuiet = false
    public private(set) var friends: [Friend] = []
    public private(set) var walks: [Walk] = []
    public private(set) var blocked: Set<Data> = []
    public private(set) var myWalk: WalkNote?
    /// When the walk really began. Forgotten when it ends.
    public private(set) var outSince: Date?
    public private(set) var found: [String: Found] = [:]
    /// Brought home, and not yet looked at.
    public private(set) var atTheDoor: [String] = []
    /// Everything your dog may wear. Once earned, it stays earned.
    public private(set) var closet: Set<Wear> = [.bandana]
    /// Earned since you last opened the closet.
    public private(set) var newInCloset: Set<Wear> = []
    /// Boxes that should be empty but might not be yet, with when they run out by themselves.
    /// Kept here so that blocking someone with no signal still takes the walk back later.
    public private(set) var owed: [String: Date] = [:]
    /// True from the moment something is left for a friend until we know it has been taken back.
    public private(set) var isOut = false
    private var hellos: [UUID: WalkNote] = [:]
    private var myKey: Data?
    private var sinceRare = 0
    private var lastFindDay: Date?
    private var findsThatDay = 0
    private var hasAskedToRate = false

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case dog, park, isAdult, hasSeasons, reminders, isQuiet, friends, walks, blocked, myWalk, outSince, found, atTheDoor
        case closet, newInCloset, owed, isOut, hellos, myKey, sinceRare, lastFindDay, findsThatDay, hasAskedToRate
    }

    /// Anything a file from an older version doesn't have starts out fresh, so an update never
    /// loses a pack.
    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        dog = try box.decodeIfPresent(DogTag.self, forKey: .dog)
        park = try box.decodeIfPresent(String.self, forKey: .park)
        isAdult = try box.decodeIfPresent(Bool.self, forKey: .isAdult) ?? false
        hasSeasons = try box.decodeIfPresent(Bool.self, forKey: .hasSeasons) ?? true
        reminders = try box.decodeIfPresent(Reminders.self, forKey: .reminders) ?? Reminders()
        isQuiet = try box.decodeIfPresent(Bool.self, forKey: .isQuiet) ?? false
        friends = try box.decodeIfPresent([Friend].self, forKey: .friends) ?? []
        walks = try box.decodeIfPresent([Walk].self, forKey: .walks) ?? []
        blocked = try box.decodeIfPresent(Set<Data>.self, forKey: .blocked) ?? []
        myWalk = try box.decodeIfPresent(WalkNote.self, forKey: .myWalk)
        outSince = try box.decodeIfPresent(Date.self, forKey: .outSince)
        found = try box.decodeIfPresent([String: Found].self, forKey: .found) ?? [:]
        atTheDoor = try box.decodeIfPresent([String].self, forKey: .atTheDoor) ?? []
        closet = try box.decodeIfPresent(Set<Wear>.self, forKey: .closet) ?? [.bandana]
        newInCloset = try box.decodeIfPresent(Set<Wear>.self, forKey: .newInCloset) ?? []
        owed = try box.decodeIfPresent([String: Date].self, forKey: .owed) ?? [:]
        isOut = try box.decodeIfPresent(Bool.self, forKey: .isOut) ?? false
        hellos = try box.decodeIfPresent([UUID: WalkNote].self, forKey: .hellos) ?? [:]
        myKey = try box.decodeIfPresent(Data.self, forKey: .myKey)
        sinceRare = try box.decodeIfPresent(Int.self, forKey: .sinceRare) ?? 0
        lastFindDay = try box.decodeIfPresent(Date.self, forKey: .lastFindDay)
        findsThatDay = try box.decodeIfPresent(Int.self, forKey: .findsThatDay) ?? 0
        hasAskedToRate = try box.decodeIfPresent(Bool.self, forKey: .hasAskedToRate) ?? false
    }

    // MARK: Meeting

    public enum Meeting: Equatable, Sendable { case new(UUID), again(UUID), blocked }

    /// Add a dog you sniffed. Walks stay private until you say otherwise.
    @discardableResult
    public mutating func meet(_ sniff: Sniff, at place: String?, on date: Date, insteadOf remembered: UUID? = nil) -> Meeting {
        if blocked.contains(sniff.key) { return .blocked }
        defer { fillCloset() }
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
        fillCloset()
        return friend.id
    }

    /// Remembered dogs this sniff might be, so Bean does not end up in the pack twice.
    public func remembered(like tag: DogTag) -> [Friend] {
        friends.filter { $0.key == nil && $0.tag.name.compare(tag.name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
    }

    public mutating func setHuman(_ name: String, of id: UUID) {
        guard let index = friends.firstIndex(where: { $0.id == id }) else { return }
        let clean = String(NameFilter.tidy(name).prefix(Friend.maxHuman))
        friends[index].human = clean.isEmpty ? nil : clean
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

    /// What went, so it can be put back if that was a slip of the thumb.
    public struct Gone: Sendable {
        let friend: Friend
        let place: Int
        let walks: [UUID]
    }

    /// Gone from the pack. They are not told, and nothing changes on their side except that
    /// your walks stop appearing.
    @discardableResult
    public mutating func forget(_ id: UUID) -> Gone? {
        guard let place = friends.firstIndex(where: { $0.id == id }) else { return nil }
        let gone = Gone(friend: friends[place], place: place, walks: walks.filter { $0.friends.contains(id) }.map(\.id))
        friends.remove(at: place)
        hellos[id] = nil
        for index in walks.indices { walks[index].friends.removeAll { $0 == id } }
        return gone
    }

    public mutating func putBack(_ gone: Gone) {
        guard !friends.contains(where: { $0.id == gone.friend.id }), !blocked.contains(gone.friend.key ?? Data()) else { return }
        friends.insert(gone.friend, at: min(gone.place, friends.count))
        for index in walks.indices where gone.walks.contains(walks[index].id) { walks[index].friends.append(gone.friend.id) }
    }

    /// Gone, and kept out: the same phone cannot be sniffed back in.
    public mutating func block(_ id: UUID) {
        if let key = friends.first(where: { $0.id == id })?.key { blocked.insert(key) }
        forget(id)
    }

    public mutating func unblockEveryone() { blocked = [] }

    // MARK: Walking

    /// Ten minutes is long enough to find something.
    public static let findAfter: TimeInterval = 10 * 60
    static let findsPerDay = 3

    public mutating func startWalk(_ note: WalkNote, now: Date) {
        guard note.isLive(now), note.park != nil else { return }
        myWalk = note
        outSince = max(note.starts ?? now, now)
    }

    /// Home again. A walk that got as far as starting goes in the diary, and if it lasted, your
    /// dog has something for you.
    @discardableResult
    public mutating func endWalk(now: Date) -> Find? {
        var dice = SystemRandomNumberGenerator()
        return endWalk(now: now, using: &dice)
    }

    @discardableResult
    mutating func endWalk(now: Date, using dice: inout some RandomNumberGenerator, region: String? = Locale.current.region?.identifier) -> Find? {
        guard let note = myWalk else { return nil }
        defer { myWalk = nil; outSince = nil }
        guard let park = note.park, let since = outSince ?? note.starts, since <= now else { return nil }
        let day = Self.dayOnly(since)
        if let index = walks.firstIndex(where: { $0.day == day && $0.park == park }) {
            walks[index].times += 1
        } else {
            // Newest first, even if an old walk is only now being noticed.
            walks.insert(Walk(day: day, park: park), at: walks.firstIndex { $0.day <= day } ?? walks.endIndex)
        }
        let find = lookAround(since: since, until: min(now, note.ends), day: day, park: park, using: &dice, region: region)
        fillCloset()
        return find
    }

    private mutating func lookAround(since: Date, until: Date, day: Date, park: String, using dice: inout some RandomNumberGenerator, region: String?) -> Find? {
        if lastFindDay != day { lastFindDay = day; findsThatDay = 0 }
        guard until.timeIntervalSince(since) >= Self.findAfter, findsThatDay < Self.findsPerDay else { return nil }
        let find = Finds.pick(have: Set(found.keys), evening: Calendar.current.isEvening(since), winter: Season(since, region: region) == .winter,
                              sinceRare: sinceRare, using: &dice)
        findsThatDay += 1
        sinceRare = find.isRare ? 0 : sinceRare + 1
        found[find.id, default: Found(count: 0, firstOn: day, firstAt: park)].count += 1
        atTheDoor.append(find.id)
        if let index = walks.firstIndex(where: { $0.day == day && $0.park == park }) { walks[index].finds.append(find.id) }
        return find
    }

    /// The first one is on the house, so nobody has to walk before they know what walks are for.
    public mutating func welcome(on date: Date) {
        guard found.isEmpty, walks.isEmpty, let stick = Finds.named("stick") else { return }
        found[stick.id] = Found(count: 1, firstOn: Self.dayOnly(date), firstAt: "home")
        atTheDoor.append(stick.id)
    }

    /// How close your dog is to finding something, 0 to 1. Nil when there is nothing to wait for.
    public func scent(_ now: Date) -> Double? {
        guard let since = outSince, myWalk != nil else { return nil }
        if lastFindDay == Self.dayOnly(since), findsThatDay >= Self.findsPerDay { return nil }
        return min(max(now.timeIntervalSince(since) / Self.findAfter, 0), 1)
    }

    public mutating func pickUp(_ find: String) {
        if let index = atTheDoor.firstIndex(of: find) { atTheDoor.remove(at: index) }
    }

    /// True once ever: when somebody has been coming back, and has just put a find away.
    public mutating func askToRate() -> Bool {
        guard !hasAskedToRate, walks.count >= 5, found.count >= 5, atTheDoor.isEmpty, myWalk == nil else { return false }
        hasAskedToRate = true
        return true
    }

    /// Note who came along. For the diary.
    public mutating func toggle(_ friend: UUID, on walk: UUID) {
        guard let index = walks.firstIndex(where: { $0.id == walk }), friends.contains(where: { $0.id == friend }) else { return }
        if let at = walks[index].friends.firstIndex(of: friend) { walks[index].friends.remove(at: at) } else { walks[index].friends.append(friend) }
        fillCloset()
    }

    /// Returns the line and where it was, so it can go back.
    @discardableResult
    public mutating func deleteWalk(_ id: UUID) -> Walk? {
        guard let index = walks.firstIndex(where: { $0.id == id }) else { return nil }
        return walks.remove(at: index)
    }

    public mutating func putBack(_ walk: Walk) {
        guard !walks.contains(where: { $0.id == walk.id }) else { return }
        walks.insert(walk, at: walks.firstIndex { $0.day <= walk.day } ?? walks.endIndex)
    }

    public func walkCount(with friend: UUID) -> Int { walks.count { $0.friends.contains(friend) } }

    public mutating func say(_ hello: WalkNote.Hello, to id: UUID, now: Date) {
        guard audience.contains(where: { $0.id == id }) else { return }
        hellos[id] = .hello(hello, now: now)
    }

    /// Let go of everything that has run out. Called whenever the app looks at the clock.
    public mutating func expire(_ now: Date) {
        if let walk = myWalk, !walk.isLive(now) { endWalk(now: now) }
        hellos = hellos.filter { $0.value.isLive(now) }
        owed = owed.filter { $0.value > now }
        for index in friends.indices where friends[index].incoming?.isLive(now) == false { friends[index].incoming = nil }
    }

    // MARK: Looking back

    public var walkTotal: Int { walks.reduce(0) { $0 + $1.times } }

    /// Seven days starting with the calendar's first, true where there was a walk.
    public func week(_ now: Date, calendar: Calendar = .current) -> [(day: Date, walked: Bool)] {
        guard let start = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return [] }
        let walked = daysWalked(now, calendar)
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }.map { (day: $0, walked: walked.contains($0)) }
    }

    /// Days with a walk on them, counting the one you are on.
    public func daysWalked(_ now: Date, _ calendar: Calendar = .current) -> Set<Date> {
        var days = Set(walks.map(\.day))
        if let since = outSince, since <= now { days.insert(calendar.startOfDay(for: since)) }
        return days
    }

    public func walks(inMonthOf date: Date, calendar: Calendar = .current) -> [Walk] {
        walks.filter { calendar.isDate($0.day, equalTo: date, toGranularity: .month) }
    }

    /// Whoever has come along most often.
    public var bestBuddy: Friend? {
        let counts = Dictionary(grouping: walks.flatMap(\.friends), by: \.self).mapValues(\.count)
        return friends.filter { counts[$0.id] != nil }.max { (counts[$0.id] ?? 0, $1.tag.name) < (counts[$1.id] ?? 0, $0.tag.name) }
    }

    public var favouritePark: String? {
        let counts = walks.reduce(into: [String: Int]()) { $0[$1.park, default: 0] += $1.times }
        return counts.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key
    }

    public func has(_ set: FindSet) -> Int { set.finds.count { found[$0.id] != nil } }

    /// The whole diary as a spreadsheet, for keeping. Dogs' names come from other people's phones,
    /// so one that looks like a formula is stopped from being one.
    public func spreadsheet(calendar: Calendar = .current) -> String {
        func cell(_ words: String) -> String {
            let isFormula = words.first.map { "=+-@".contains($0) } ?? false
            return "\"" + (isFormula ? "'" : "") + words.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        let names = Dictionary(friends.map { ($0.id, $0.tag.name) }) { first, _ in first }
        // This phone's own dates. Left alone, this style writes them as London would.
        var iso = Date.ISO8601FormatStyle.iso8601
        iso.timeZone = calendar.timeZone
        let day = iso.year().month().day()
        let lines = walks.map { walk in
            [walk.day.formatted(day), walk.park, "\(walk.times)", walk.friends.compactMap { names[$0] }.joined(separator: ", "),
             walk.finds.compactMap { Finds.named($0)?.name }.joined(separator: ", ")].map(cell).joined(separator: ",")
        }
        return (["Day,Park,Walks,With,Found"] + lines).joined(separator: "\r\n")
    }

    // MARK: Dressing up

    /// How far along a piece of clothing is: what you have, and what it takes.
    public func progress(_ wear: Wear) -> (have: Int, need: Int) {
        switch wear.rule {
        case .yours: return (have: 1, need: 1)
        case let .walks(need): return (have: min(walkTotal, need), need: need)
        case let .pack(need): return (have: min(friends.count, need), need: need)
        case let .company(need): return (have: min(Set(walks.flatMap(\.friends)).count, need), need: need)
        case let .set(id):
            guard let set = Finds.sets.first(where: { $0.id == id }) else { return (have: 0, need: 1) }
            return (have: has(set), need: set.finds.count)
        }
    }

    private mutating func fillCloset() {
        for wear in Wear.allCases where !closet.contains(wear) {
            let so = progress(wear)
            if so.have >= so.need { closet.insert(wear); newInCloset.insert(wear) }
        }
    }

    public mutating func openCloset() { newInCloset = [] }

    /// Only what has been earned goes on.
    public mutating func wear(_ items: [Wear]) { dog?.wearing = Wear.tidy(items.filter(closet.contains)) }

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
