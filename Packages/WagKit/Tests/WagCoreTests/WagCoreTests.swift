import CryptoKit
import Foundation
import Testing
@testable import WagCore

private let now = Date(timeIntervalSince1970: 1_798_000_000)
private func look() -> DogLook { Breed.named("shiba").look }
private func tag(_ name: String) -> DogTag { DogTag(name: name, breed: "shiba", look: look(), plays: [.chase], space: .slowHello) }

/// A post room that keeps everything it is handed, so tests can read over its shoulder.
private actor NosyRelay: Relay {
    var boxes: [String: Data] = [:]
    var asked: [String] = []
    func put(_ envelope: Data, in box: String, for seconds: Int) { boxes[box] = envelope }
    func fetch(_ wanted: [String]) -> [String: Data] { asked += wanted; return boxes.filter { wanted.contains($0.key) } }
    func empty(_ gone: [String]) throws {
        if isDown { throw URLError(.notConnectedToInternet) }
        gone.forEach { boxes[$0] = nil }
    }
    var isDown = false
    func set(down: Bool) { isDown = down }
}

private struct Phone {
    let key = Curve25519.KeyAgreement.PrivateKey()
    var wag = Wag()
    init(_ name: String) { wag.isAdult = true; wag.dog = tag(name) }
    var sniff: Sniff { Sniff(tag: wag.dog!, key: key.publicKey.rawRepresentation) }
    func postie(_ relay: NosyRelay) -> Postie { Postie(relay: relay, mine: key) }
    mutating func send(_ relay: NosyRelay) async throws {
        wag.willSend(wag.walkBuddies.contains { wag.note(for: $0, now: now) != nil })
        wag.sent(try await postie(relay).send(wag, now: now))
    }
    mutating func meet(_ other: Phone, buddy: Bool) {
        if case let .new(id) = wag.meet(other.sniff, at: "Willow Park", on: now) { wag.setWalkBuddy(id, buddy) }
    }
    mutating func collect(_ relay: NosyRelay, _ time: Date = now) async throws {
        let notes = try await postie(relay).collect(wag, now: time)
        for friend in wag.audience { wag.receive(notes[friend.id], from: friend.id) }
    }
}

@Suite("Who can see a walk")
struct Sharing {
    @Test func buddiesSeeEachOther() async throws {
        let relay = NosyRelay()
        var luna = Phone("Luna"), bean = Phone("Bean")
        luna.meet(bean, buddy: true); bean.meet(luna, buddy: true)
        luna.wag.startWalk(.walk(park: "Willow Park", starts: now), now: now)
        try await luna.send(relay)
        try await bean.collect(relay)
        #expect(bean.wag.atThePark(now.addingTimeInterval(900)).map(\.tag.name) == ["Luna"])
    }

    @Test func meetingAloneSharesNothing() async throws {
        let relay = NosyRelay()
        var luna = Phone("Luna"), bean = Phone("Bean")
        luna.meet(bean, buddy: false); bean.meet(luna, buddy: true)
        luna.wag.startWalk(.walk(park: "Willow Park", starts: now), now: now)
        try await luna.send(relay)
        #expect(await relay.boxes.isEmpty)
        try await bean.collect(relay)
        #expect(bean.wag.atThePark(now).isEmpty)
    }

    @Test func aPhotographedTagIsNoUse() async throws {
        // Someone snaps Luna's code over a shoulder. Luna never sniffed them back.
        let relay = NosyRelay()
        var luna = Phone("Luna"), bean = Phone("Bean"), stranger = Phone("Shadow")
        luna.meet(bean, buddy: true)
        stranger.meet(luna, buddy: true)
        luna.wag.startWalk(.walk(park: "Willow Park", starts: now), now: now)
        try await luna.send(relay)
        try await stranger.collect(relay)
        #expect(stranger.wag.atThePark(now.addingTimeInterval(900)).isEmpty)
        #expect(await relay.boxes.count == 1)
    }

    @Test func theRelayLearnsNothing() async throws {
        let relay = NosyRelay()
        var luna = Phone("Luna"), bean = Phone("Bean"), mochi = Phone("Mochi")
        luna.meet(bean, buddy: true); luna.meet(mochi, buddy: true)
        luna.wag.startWalk(.walk(park: "Willow Park", starts: now), now: now)
        try await luna.send(relay)
        let boxes = await relay.boxes
        #expect(boxes.count == 2)
        #expect(Set(boxes.values.map(\.count)) == [Channel.envelopeSize])
        for (box, envelope) in boxes {
            #expect(box.count == 64)
            for secret in ["Willow", "Luna", "park"] { #expect(envelope.range(of: Data(secret.utf8)) == nil) }
            #expect(envelope.range(of: luna.key.publicKey.rawRepresentation) == nil)
        }
        let channel = try Channel(mine: luna.key, theirs: bean.key.publicKey.rawRepresentation)
        #expect(channel.outbox(day: 1) != channel.outbox(day: 2))
        #expect(channel.outbox(day: 1) != channel.inbox(day: 1))
    }

    @Test func blockingTakesTheWalkBack() async throws {
        let relay = NosyRelay()
        var luna = Phone("Luna"), bean = Phone("Bean")
        luna.meet(bean, buddy: true); bean.meet(luna, buddy: true)
        luna.wag.startWalk(.walk(park: "Willow Park", starts: now), now: now)
        try await luna.send(relay)
        let friend = try #require(luna.wag.friends.first)
        // No signal at the moment of blocking.
        await relay.set(down: true)
        luna.wag.owe(luna.postie(relay).boxes(for: friend, now: now), now: now)
        luna.wag.block(friend.id)
        await #expect(throws: (any Error).self) { try await luna.postie(relay).send(luna.wag, now: now) }
        #expect(luna.wag.mayStillBeSeen, "says so instead of pretending")
        await relay.set(down: false)
        try await luna.send(relay)
        #expect(!luna.wag.mayStillBeSeen)
        #expect(await relay.boxes.isEmpty)
        try await bean.collect(relay)
        #expect(bean.wag.atThePark(now).isEmpty)
        let again = luna.wag.meet(bean.sniff, at: nil, on: now)
        #expect(again == .blocked)
        #expect(luna.wag.friends.isEmpty)
    }

    @Test func quietWorksBothWays() async throws {
        let relay = NosyRelay()
        var luna = Phone("Luna"), bean = Phone("Bean")
        luna.meet(bean, buddy: true); bean.meet(luna, buddy: true)
        for phone in [luna, bean] {
            var copy = phone
            copy.wag.startWalk(.walk(park: "Willow Park", starts: now), now: now)
            try await copy.send(relay)
        }
        luna.wag.startWalk(.walk(park: "Willow Park", starts: now), now: now)
        luna.wag.setQuiet(true)
        luna.wag.willSend(true)
        #expect(luna.wag.mayStillBeSeen)
        try await luna.send(relay)
        #expect(!luna.wag.mayStillBeSeen)
        try await luna.collect(relay); try await bean.collect(relay)
        #expect(luna.wag.audience.isEmpty && luna.wag.atThePark(now.addingTimeInterval(900)).isEmpty)
        #expect(bean.wag.atThePark(now.addingTimeInterval(900)).isEmpty)
    }

    @Test func endingAWalkClearsItForFriends() async throws {
        let relay = NosyRelay()
        var luna = Phone("Luna"), bean = Phone("Bean")
        luna.meet(bean, buddy: true); bean.meet(luna, buddy: true)
        luna.wag.startWalk(.walk(park: "Willow Park", starts: now), now: now)
        try await luna.send(relay); try await bean.collect(relay)
        luna.wag.endWalk(now: now)
        try await luna.send(relay); try await bean.collect(relay)
        #expect(bean.wag.friends.first?.incoming == nil)
    }

    @Test func notAnAdultMeansNoSharing() {
        var luna = Phone("Luna")
        luna.wag.isAdult = false
        luna.meet(Phone("Bean"), buddy: true)
        #expect(luna.wag.walkBuddies.isEmpty && luna.wag.audience.isEmpty)
    }

    @Test func rememberedDogsNeverLeaveThePhone() async throws {
        let relay = NosyRelay()
        var luna = Phone("Luna")
        let added = luna.wag.remember(tag("Ziggy"), at: "Willow Park", on: now)
        let id = try #require(added)
        luna.wag.setWalkBuddy(id, true)
        luna.wag.startWalk(.walk(park: "Willow Park", starts: now), now: now)
        try await luna.send(relay)
        #expect(luna.wag.walkBuddies.isEmpty)
        #expect(await relay.boxes.isEmpty)
    }

    @Test func aTamperedEnvelopeIsIgnored() async throws {
        let relay = NosyRelay()
        var luna = Phone("Luna"), bean = Phone("Bean")
        luna.meet(bean, buddy: true); bean.meet(luna, buddy: true)
        luna.wag.startWalk(.walk(park: "Willow Park", starts: now), now: now)
        try await luna.send(relay)
        for (box, envelope) in await relay.boxes {
            var bad = envelope; bad[40] ^= 1
            await relay.put(bad, in: box, for: 60)
        }
        try await bean.collect(relay)
        #expect(bean.wag.friends.first?.incoming == nil)
    }
}

@Suite("Time")
struct Clock {
    @Test func walksRoundAndEnd() {
        let note = WalkNote.walk(park: "Willow Park", starts: now.addingTimeInterval(417), lasting: 90 * 3600)
        #expect(Int(note.starts!.timeIntervalSince1970) % 900 == 0)
        #expect(note.ends.timeIntervalSince(note.starts!) == WalkNote.longest)
        var wag = Wag(); wag.startWalk(note, now: now); wag.expire(note.ends)
        #expect(wag.myWalk == nil)
    }

    @Test func leavingNowHasAlwaysLeft() {
        for minute in 0..<60 {
            let time = now.addingTimeInterval(Double(minute) * 60 + 7)
            let note = WalkNote.walk(park: "Willow Park", starts: time, leavingNow: true)
            #expect(note.hasStarted(time) && note.ends.timeIntervalSince(time) > 74 * 60)
        }
    }

    @Test func aNoteCannotOverstay() throws {
        let a = Curve25519.KeyAgreement.PrivateKey(), b = Curve25519.KeyAgreement.PrivateKey()
        let ab = try Channel(mine: a, theirs: b.publicKey.rawRepresentation), ba = try Channel(mine: b, theirs: a.publicKey.rawRepresentation)
        let forever = WalkNote(park: "Willow Park", starts: now, ends: now.addingTimeInterval(9_000_000), hello: nil)
        #expect(throws: (any Error).self) { try ba.open(ab.seal(forever, day: 1), day: 1, now: now) }
        let rude = WalkNote(park: "fuck off", starts: now, ends: now.addingTimeInterval(900), hello: nil)
        #expect(throws: (any Error).self) { try ba.open(ab.seal(rude, day: 1), day: 1, now: now) }
        let fine = WalkNote.walk(park: "Willow Park", starts: now)
        #expect(try ba.open(ab.seal(fine, day: 1), day: 1, now: now) == fine)
        #expect(throws: (any Error).self) { try ba.open(ab.seal(fine, day: 1), day: 2, now: now) }
    }

    @Test func diaryKeepsTheDayOnly() {
        var wag = Wag(); wag.startWalk(.walk(park: "Willow Park", starts: now, leavingNow: true), now: now)
        #expect(wag.walks.isEmpty && wag.outSince == now)
        wag.endWalk(now: now.addingTimeInterval(60))
        #expect(wag.walks.first?.day == Calendar.current.startOfDay(for: now))
        #expect(wag.outSince == nil, "the time is forgotten")
    }

    @Test func aWalkThatNeverHappenedIsNotWrittenDown() {
        var wag = Wag(); wag.startWalk(.walk(park: "Willow Park", starts: now.addingTimeInterval(7200)), now: now)
        let find = wag.endWalk(now: now.addingTimeInterval(600))
        #expect(find == nil && wag.walks.isEmpty && wag.myWalk == nil)
    }
}

@Suite("Sniffing")
struct Sniffing {
    @Test func roundTripForEveryBreed() throws {
        let me = Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation
        for breed in Breed.all {
            let sniff = Sniff(tag: DogTag(name: "Zoë Møller 犬", breed: breed.id, look: breed.look, plays: Set(DogTag.Play.allCases.prefix(3))),
                              key: Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation)
            let code = try sniff.code()
            #expect(code.count <= Sniff.maxLength)
            #expect(try Sniff.read(code, me: me) == sniff)
        }
    }

    /// The picture we send Apple's reviewer has to open in the app they are reviewing.
    @Test func theReviewersTagOpens() throws {
        let file = URL(filePath: #filePath).appending(path: "../../../../../AppStore/Review/tag.txt").standardized
        let code = try String(contentsOf: file, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
        let sniff = try Sniff.read(code, me: Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation)
        #expect(sniff.tag.name == "Biscuit" && sniff.tag.breed == "corgi" && sniff.tag.wearing == [.bandana])
        #expect(sniff.tag.shots?.areGood(.now) == true, "Time to draw the reviewer a new one")
    }

    @Test func badCodesAreRefused() throws {
        let key = Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation
        #expect(throws: Sniff.Trouble.notWagMeet) { try Sniff.read("https://example.com", me: key) }
        #expect(throws: Sniff.Trouble.newerVersion) { try Sniff.read("WAGMEET:9:abc", me: key) }
        #expect(throws: Sniff.Trouble.unreadable) { try Sniff.read("WAGMEET:1:!!!!", me: key) }
        #expect(throws: Sniff.Trouble.unreadable) { try Sniff.read("WAGMEET:1:" + String(repeating: "A", count: 9000), me: key) }
        let rude = Sniff(tag: DogTag(name: "Shit", look: look()), key: Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation)
        #expect(throws: Sniff.Trouble.unreadable) { try Sniff.read(rude.code(), me: key) }
        #expect(throws: Sniff.Trouble.yourself) { try Sniff.read(Sniff(tag: tag("Luna"), key: key).code(), me: key) }
    }

    @Test func rememberedDogBecomesReal() throws {
        var luna = Phone("Luna"); let bean = Phone("Bean")
        let added = luna.wag.remember(tag("bean"), at: nil, on: now)
        let id = try #require(added)
        #expect(luna.wag.remembered(like: bean.wag.dog!).map(\.id) == [id])
        let met = luna.wag.meet(bean.sniff, at: nil, on: now, insteadOf: id)
        #expect(met == .new(id))
        #expect(luna.wag.friends.count == 1 && luna.wag.friends[0].hasSniffed && !luna.wag.friends[0].isWalkBuddy)
    }

    @Test func newPhoneAsksToSniffAgain() {
        var luna = Phone("Luna"); luna.meet(Phone("Bean"), buddy: true)
        let first = luna.wag.adopt(key: Data([1])), same = luna.wag.adopt(key: Data([1])), moved = luna.wag.adopt(key: Data([2]))
        #expect(!first && !same && moved && luna.wag.walkBuddies.isEmpty && luna.wag.friends.count == 1)
    }
}

@Suite("Shots")
struct ShotsRunOut {
    @Test func goodUntilTheMonthIsOver() throws {
        let march = try #require(Shots(year: 2027, month: 3))
        #expect(march.areGood(date("2027-03-31 23:00")) && !march.areGood(date("2027-04-01 00:30")))
        #expect(Shots(until: date("2027-03-17 12:00")) == march && Shots(year: 2027, month: 13) == nil)
        let choices = Shots.choices(date("2026-12-22 14:00"))
        #expect(choices.first == Shots(year: 2026, month: 12) && choices.last == Shots(year: 2029, month: 12) && choices.count == 37)
    }

    @Test func theyTravelOnTheTagButNonsenseDoesNot() throws {
        let me = Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation, key = Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation
        var bean = tag("Bean")
        bean.shots = Shots(until: .now.addingTimeInterval(200 * 86_400))
        #expect(try Sniff.read(Sniff(tag: bean, key: key).code(), me: me).tag.shots == bean.shots)
        var silly = bean
        silly.shots = Shots(year: 2199, month: 1)
        #expect(try Sniff.read(Sniff(tag: silly, key: key).code(), me: me).tag.shots == nil)

        // A tag from an older phone has none, and a broken one is ignored, not refused.
        var loose = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(bean)) as? [String: Any])
        for odd in [202_713, -5, "soon", nil] as [Any?] {
            loose["shots"] = odd
            let read = try JSONDecoder().decode(DogTag.self, from: JSONSerialization.data(withJSONObject: loose))
            #expect(read.shots == nil && read.name == "Bean")
        }
    }

    @Test func anOldReminderFileStillOpens() throws {
        let old = try JSONDecoder().decode(Reminders.self, from: Data(#"{"morning":480,"days":[2,3]}"#.utf8))
        #expect(old.morning == 480 && old.evening == nil && old.days == [2, 3] && !old.shots)
    }
}

@Suite("Names")
struct Names {
    @Test(arguments: ["Luna", "Mr. Biscuit", "Bassett", "Shiitake", "Scunthorpe", "Dickens", "Cockapoo", "M1lo", "R2D2", "Zoë", "犬太郎", "Princess Peach", "Hello"])
    func ordinaryNamesPass(_ name: String) { #expect(NameFilter.check(name) == .ok) }

    @Test(arguments: ["fuck", "f u c k", "sh1t", "n1gger", "FÜCK", "call 4805551234", "me@mail.com", "bit.ly/x"])
    func theseDoNot(_ name: String) { #expect(NameFilter.check(name) == .blocked) }

    @Test func tidying() {
        #expect(NameFilter.tidy("  Lu\u{202E}na \n Bell\u{200B}e ") == "Luna Belle")
        #expect(NameFilter.check("   ") == .empty)
        #expect(NameFilter.check(String(repeating: "a", count: 40)) == .tooLong)
    }
}

@Suite("Storage")
struct Storage {
    @Test func savesLoadsAndErases() throws {
        let vault = Vault(url: URL.temporaryDirectory.appending(path: "wag-\(UUID()).json"))
        #expect(try vault.load() == nil)
        var luna = Phone("Luna"); luna.meet(Phone("Bean"), buddy: true)
        luna.wag.startWalk(.walk(park: "Willow Park", starts: now), now: now)
        try vault.save(luna.wag)
        #expect(try vault.load() == luna.wag)
        try vault.erase(); try vault.erase()
        #expect(try vault.load() == nil)
    }
}

/// The same rolls every time.
private struct LoadedDice: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var x = state
        x = (x ^ (x >> 30)) &* 0xBF58_476D_1CE4_E5B9
        x = (x ^ (x >> 27)) &* 0x94D0_49BB_1331_11EB
        return x ^ (x >> 31)
    }
}

private func date(_ text: String) -> Date {
    let parts = text.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
    return Calendar.current.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: parts[3], minute: parts[4]))!
}

private extension Wag {
    /// A whole walk, out and back.
    @discardableResult
    mutating func goOut(_ start: Date, minutes: Double, park: String = "Willow Park", dice: inout LoadedDice, region: String = "US") -> Find? {
        startWalk(.walk(park: park, starts: start, leavingNow: true), now: start)
        return endWalk(now: start.addingTimeInterval(minutes * 60), using: &dice, region: region)
    }
}

@Suite("What a dog brings home")
struct Finding {
    @Test func theFirstOneIsOnTheHouse() throws {
        var wag = Wag(), dice = LoadedDice(state: 9)
        wag.welcome(on: date("2026-07-01 10:07"))
        wag.welcome(on: date("2026-07-01 10:08"))
        #expect(wag.atTheDoor == ["stick"] && wag.found["stick"]?.count == 1 && wag.found["stick"]?.firstAt == "home")
        #expect(wag.walks.isEmpty && wag.walkTotal == 0 && wag.closet == [.bandana], "It isn't a walk, and it earns nothing")
        // It doesn't use up one of the day's three either.
        for _ in 0..<3 { let find = wag.goOut(date("2026-07-01 12:00"), minutes: 12, dice: &dice); #expect(find != nil) }
    }

    @Test func tenMinutesIsLongEnough() throws {
        var wag = Wag(), dice = LoadedDice(state: 1)
        let short = wag.goOut(date("2026-07-01 10:07"), minutes: 9, dice: &dice)
        #expect(short == nil && wag.found.isEmpty && wag.walks.count == 1)
        let result = wag.goOut(date("2026-07-02 10:07"), minutes: 10, dice: &dice)
        let long = try #require(result)
        #expect(wag.found.count == 1 && wag.atTheDoor == [long.id])
        #expect(wag.walks[0].finds == [long.id])
        wag.pickUp(long.id)
        #expect(wag.atTheDoor.isEmpty && wag.found.count == 1)
    }

    @Test func threeADayIsPlenty() {
        var wag = Wag(), dice = LoadedDice(state: 2)
        for hour in 8...13 { wag.goOut(date("2026-07-01 \(hour):00"), minutes: 20, dice: &dice) }
        #expect(wag.atTheDoor.count == 3)
        #expect(wag.walks.count == 1 && wag.walks[0].times == 6 && wag.walkTotal == 6)
        wag.startWalk(.walk(park: "Willow Park", starts: date("2026-07-01 15:00"), leavingNow: true), now: date("2026-07-01 15:00"))
        #expect(wag.scent(date("2026-07-01 15:05")) == nil, "nothing to promise")
        wag.endWalk(now: date("2026-07-01 15:01"))
        wag.goOut(date("2026-07-02 09:00"), minutes: 20, dice: &dice)
        #expect(wag.atTheDoor.count == 4)
    }

    @Test func someThingsOnlyTurnUpInTheirOwnTime() {
        var noon = Wag(), night = Wag(), winter = Wag(), dice = LoadedDice(state: 3)
        for day in 1...28 {
            noon.goOut(date("2026-07-\(day) 12:00"), minutes: 20, dice: &dice)
            night.goOut(date("2026-07-\(day) 21:00"), minutes: 20, dice: &dice)
            winter.goOut(date("2027-01-\(day) 12:00"), minutes: 20, dice: &dice)
        }
        func sets(_ wag: Wag) -> Set<String> { Set(wag.found.keys.compactMap { Finds.set(of: $0)?.id }) }
        #expect(!sets(noon).contains("dark") && !sets(noon).contains("cold"))
        #expect(sets(night).contains("dark") && !sets(night).contains("cold"))
        #expect(sets(winter).contains("cold") && !sets(winter).contains("dark"))
    }

    @Test(arguments: Array(UInt64(1)...20)) func everythingCanBeFoundInTheEnd(_ seed: UInt64) {
        var wag = Wag(), dice = LoadedDice(state: seed)
        var day = date("2026-01-01 18:00"), walks = 0
        while wag.found.count < Finds.all.count, walks < 700 {
            wag.goOut(day, minutes: 30, dice: &dice)
            day = Calendar.current.date(byAdding: .day, value: 1, to: day)!
            walks += 1
        }
        #expect(wag.found.count == 36, "\(wag.found.count) after \(walks) walks")
        #expect(Wear.allCases.filter { !wag.closet.contains($0) }.allSatisfy { [.partyHat, .heartSpecs].contains($0) }, "the rest take friends")
    }

    @Test func rareThingsStayRareButNotForever() {
        var dice = LoadedDice(state: 9), rare = 0
        for _ in 0..<4000 {
            let find = Finds.pick(have: [], evening: false, winter: false, sinceRare: 0, using: &dice)
            if find.isRare { rare += 1 }
        }
        #expect((200...380).contains(rare))
        let overdue = Finds.pick(have: [], evening: false, winter: false, sinceRare: 9, using: &dice)
        #expect(overdue.isRare)
    }

    @Test func aWalkThatRanOutStillCounts() {
        var wag = Wag()
        let start = date("2026-07-01 23:30")
        wag.startWalk(.walk(park: "Willow Park", starts: start, leavingNow: true), now: start)
        wag.expire(date("2026-07-04 08:00"))
        #expect(wag.myWalk == nil && wag.walks.map(\.day) == [Calendar.current.startOfDay(for: start)] && wag.atTheDoor.count == 1)
    }

    @Test func scentGrowsOverTenMinutes() {
        var wag = Wag()
        #expect(wag.scent(now) == nil)
        let start = date("2026-07-01 10:14")
        wag.startWalk(.walk(park: "Willow Park", starts: start, leavingNow: true), now: start)
        #expect(wag.scent(start) == 0 && wag.scent(start.addingTimeInterval(300)) == 0.5 && wag.scent(start.addingTimeInterval(3000)) == 1)
    }

    @Test func theCatalogueIsInOrder() {
        #expect(Finds.sets.count == 6 && Finds.sets.allSatisfy { $0.finds.count == 6 && $0.finds.count(where: \.isRare) == 1 })
        #expect(Set(Finds.all.map(\.id)).count == 36 && Set(Finds.all.map(\.name)).count == 36)
    }
}

@Suite("Dressing up")
struct Closet {
    @Test func clothesAreEarnedAndStayEarned() {
        var wag = Wag(), dice = LoadedDice(state: 4)
        wag.dog = tag("Luna")
        #expect(wag.closet == [.bandana])
        wag.wear([.beanie, .bandana])
        #expect(wag.dog?.wearing == [.bandana], "not earned yet")
        for day in 1...10 { wag.goOut(date("2026-07-\(day) 12:00"), minutes: 3, dice: &dice) }
        #expect(wag.closet.isSuperset(of: [.bowTie, .flowerCrown, .beanie]) && !wag.closet.contains(.shades))
        #expect(wag.newInCloset.contains(.beanie))
        wag.openCloset()
        #expect(wag.newInCloset.isEmpty)
        for walk in wag.walks { wag.deleteWalk(walk.id) }
        wag.wear([.beanie, .flowerCrown, .bowTie])
        #expect(wag.dog?.wearing == [.beanie, .bowTie], "one thing in each place")
    }

    @Test func friendsSeeTheOutfit() throws {
        let me = Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation, them = Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation
        var dressed = tag("Luna")
        dressed.wearing = [.beanie, .shades, .scarf]
        let code = try Sniff(tag: dressed, key: them).code()
        #expect(code.count <= Sniff.maxLength)
        #expect(try Sniff.read(code, me: me).tag.wearing == [.beanie, .shades, .scarf])
    }

    @Test func clothesFromTheFutureAreLeftOut() throws {
        let json = try JSONEncoder().encode(tag("Luna"))
        var loose = try #require(JSONSerialization.jsonObject(with: json) as? [String: Any])
        loose["wearing"] = ["jetpack", "scarf", "scarf", "bandana"]
        #expect(try JSONDecoder().decode(DogTag.self, from: JSONSerialization.data(withJSONObject: loose)).wearing == [.scarf])
        loose["wearing"] = nil
        #expect(try JSONDecoder().decode(DogTag.self, from: JSONSerialization.data(withJSONObject: loose)).wearing.isEmpty)
    }
}

@Suite("Looking back")
struct LookingBack {
    @Test func weekMonthAndFavourites() throws {
        var luna = Phone("Luna"), dice = LoadedDice(state: 5)
        luna.meet(Phone("Bean"), buddy: true); luna.meet(Phone("Mochi"), buddy: true)
        for day in [3, 5, 9] { luna.wag.goOut(date("2026-07-\(day) 12:00"), minutes: 3, dice: &dice) }
        luna.wag.goOut(date("2026-06-30 12:00"), minutes: 3, park: "The canal", dice: &dice)
        #expect(luna.wag.walks.map(\.day) == luna.wag.walks.map(\.day).sorted(by: >), "newest first")
        #expect(luna.wag.favouritePark == "Willow Park" && luna.wag.walks(inMonthOf: date("2026-07-20 12:00")).count == 3)
        let mochi = try #require(luna.wag.friends.last)
        for walk in luna.wag.walks.prefix(2) { luna.wag.toggle(mochi.id, on: walk.id) }
        luna.wag.toggle(luna.wag.friends[0].id, on: luna.wag.walks[0].id)
        #expect(luna.wag.bestBuddy?.tag.name == "Mochi")
        let week = luna.wag.week(date("2026-07-09 13:00"))
        #expect(week.count == 7 && week.contains { $0.walked })
    }

    @Test func forgettingCanBeUndone() throws {
        var luna = Phone("Luna"), dice = LoadedDice(state: 6)
        luna.meet(Phone("Bean"), buddy: true); luna.meet(Phone("Mochi"), buddy: false)
        luna.wag.goOut(date("2026-07-01 12:00"), minutes: 3, dice: &dice)
        let bean = luna.wag.friends[0].id, walk = luna.wag.walks[0].id
        luna.wag.toggle(bean, on: walk)
        luna.wag.setHuman("  Priya  ", of: bean)
        #expect(luna.wag.friends[0].human == "Priya")
        let before = luna.wag
        let forgotten = luna.wag.forget(bean)
        let gone = try #require(forgotten)
        #expect(luna.wag.friends.count == 1 && luna.wag.walks[0].friends.isEmpty)
        luna.wag.putBack(gone)
        #expect(luna.wag == before)
        let torn = luna.wag.deleteWalk(walk)
        let page = try #require(torn)
        #expect(luna.wag.walks.isEmpty)
        luna.wag.putBack(page)
        #expect(luna.wag == before)
    }

    @Test func aPersonsNameNeverTravels() async throws {
        let relay = NosyRelay()
        var luna = Phone("Luna"), bean = Phone("Bean")
        luna.meet(bean, buddy: true); bean.meet(luna, buddy: true)
        luna.wag.setHuman("Priya", of: luna.wag.friends[0].id)
        luna.wag.startWalk(.walk(park: "Willow Park", starts: now), now: now)
        let note = try JSONEncoder().encode(luna.wag.note(for: luna.wag.friends[0], now: now)), tag = try JSONEncoder().encode(luna.sniff.tag)
        #expect(note.range(of: Data("Priya".utf8)) == nil && tag.range(of: Data("Priya".utf8)) == nil)
        try await luna.send(relay); try await bean.collect(relay)
        #expect(bean.wag.friends[0].human == nil)
    }

    @Test func asksForARatingOnceAndNotTooSoon() {
        var wag = Wag()
        for day in 1...4 { takeAWalk(&wag, day) }
        let afterFour = wag.askToRate()
        #expect(!afterFour, "Four walks is too soon")
        takeAWalk(&wag, 5)
        let withAFindWaiting = wag.askToRate()
        #expect(!withAFindWaiting, "Not while something is waiting by the door")
        for find in wag.atTheDoor { wag.pickUp(find) }
        // Two finds the same would leave fewer than five different ones.
        for day in 6...30 where wag.found.count < 5 { takeAWalk(&wag, day); for find in wag.atTheDoor { wag.pickUp(find) } }
        let first = wag.askToRate(), second = wag.askToRate()
        #expect(first)
        #expect(!second, "Once is enough")
    }

    private func takeAWalk(_ wag: inout Wag, _ day: Int) {
        let start = date("2026-06-01 09:00").addingTimeInterval(Double(day) * 86_400)
        wag.startWalk(.walk(park: "Willow Park", starts: start, leavingNow: true), now: start)
        wag.endWalk(now: start.addingTimeInterval(1500))
    }

    @Test func anOldFileStillOpens() throws {
        var luna = Phone("Luna"); luna.meet(Phone("Bean"), buddy: true)
        let json = try JSONEncoder().encode(luna.wag)
        var loose = try #require(JSONSerialization.jsonObject(with: json) as? [String: Any])
        for key in ["hasSeasons", "reminders", "outSince", "found", "atTheDoor", "closet", "newInCloset", "sinceRare", "lastFindDay", "findsThatDay"] { loose[key] = nil }
        let page: [String: Any] = ["id": UUID().uuidString, "day": 1000, "park": "Willow Park", "friends": [String]()]
        loose["walks"] = [page]
        let old = try JSONDecoder().decode(Wag.self, from: JSONSerialization.data(withJSONObject: loose))
        #expect(old.friends == luna.wag.friends && old.walks.first?.times == 1 && old.closet == [.bandana] && old.hasSeasons)
    }

    @Test func theDiaryOpensAsASpreadsheet() throws {
        var luna = Phone("Luna"), dice = LoadedDice(state: 7)
        luna.meet(Phone("=SUM(A1)"), buddy: true)
        luna.wag.goOut(date("2026-07-01 12:00"), minutes: 12, park: "The \"big\" one", dice: &dice)
        luna.wag.toggle(luna.wag.friends[0].id, on: luna.wag.walks[0].id)
        let lines = luna.wag.spreadsheet().components(separatedBy: "\r\n")
        let found = try #require(luna.wag.walks[0].finds.first.flatMap(Finds.named))
        #expect(lines == ["Day,Park,Walks,With,Found", "\"2026-07-01\",\"The \"\"big\"\" one\",\"1\",\"'=SUM(A1)\",\"\(found.name)\""])
    }

    @Test func remindersKnowTheirDays() {
        #expect(!Reminders().isOn)
        let some = Reminders(morning: 480, evening: 1080, days: [2, 7])
        #expect(some.isOn && some.slots.map(\.day) == [2, 2, 7, 7] && some.slots.map(\.minute) == [480, 1080, 480, 1080])
    }

    @Test func seasonsKnowWhichWayUpTheyAre() {
        #expect(Season(date("2026-12-22 12:00"), region: "US") == .winter && Season(date("2026-12-22 12:00"), region: "AU") == .summer)
        #expect(Season(date("2026-04-02 12:00"), region: "IN") == .spring && Season(date("2026-10-02 12:00"), region: nil) == .autumn)
    }
}
