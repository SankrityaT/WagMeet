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
        luna.wag.endWalk()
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
        var wag = Wag(); wag.startWalk(.walk(park: "Willow Park", starts: now), now: now)
        #expect(wag.walks.first?.day == Calendar.current.startOfDay(for: now))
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
