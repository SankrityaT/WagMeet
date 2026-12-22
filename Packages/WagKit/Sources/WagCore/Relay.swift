import CryptoKit
import Foundation

/// The post room. It holds sealed envelopes for a few hours and cannot open them.
public protocol Relay: Sendable {
    func put(_ envelope: Data, in box: String, for seconds: Int) async throws
    func fetch(_ boxes: [String]) async throws -> [String: Data]
    func empty(_ boxes: [String]) async throws
}

public struct HTTPRelay: Relay {
    private let base: URL
    private let key: String
    private let session: URLSession

    public init(base: URL, key: String) {
        self.base = base
        self.key = key
        let settings = URLSessionConfiguration.ephemeral
        settings.httpCookieStorage = nil
        settings.urlCache = nil
        settings.timeoutIntervalForRequest = 12
        session = URLSession(configuration: settings)
    }

    public enum Trouble: Error, Sendable { case refused(Int) }

    private func call(_ name: String, _ body: some Encodable) async throws -> Data {
        var request = URLRequest(url: base.appending(path: "rest/v1/rpc/\(name)"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(key, forHTTPHeaderField: "apikey")
        // The default one names the app version and the phone's OS. The relay has no use for it.
        request.setValue("WagMeet", forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONEncoder().encode(body)
        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else { throw Trouble.refused(status) }
        return data
    }

    public func put(_ envelope: Data, in box: String, for seconds: Int) async throws {
        struct Body: Encodable { let p_box: String; let p_body: String; let p_seconds: Int }
        _ = try await call("drop_put", Body(p_box: box, p_body: envelope.base64EncodedString(), p_seconds: seconds))
    }

    public func fetch(_ boxes: [String]) async throws -> [String: Data] {
        struct Body: Encodable { let p_boxes: [String] }
        struct Row: Decodable { let box: String; let body: String }
        guard !boxes.isEmpty else { return [:] }
        let rows = try JSONDecoder().decode([Row].self, from: await call("drop_get", Body(p_boxes: boxes)))
        return Dictionary(rows.compactMap { row in Data(base64Encoded: row.body).map { (row.box, $0) } }, uniquingKeysWith: { a, _ in a })
    }

    public func empty(_ boxes: [String]) async throws {
        struct Body: Encodable { let p_boxes: [String] }
        guard !boxes.isEmpty else { return }
        _ = try await call("drop_empty", Body(p_boxes: boxes))
    }
}

/// Carries walks between phones. Works out what belongs in each box, seals it, and opens what came.
public struct Postie: Sendable {
    private let relay: any Relay
    private let mine: Curve25519.KeyAgreement.PrivateKey

    public init(relay: any Relay, mine: Curve25519.KeyAgreement.PrivateKey) {
        self.relay = relay
        self.mine = mine
    }

    public struct Report: Equatable, Sendable {
        public var left = 0
        public var emptied: [String] = []
    }

    /// Every box of mine this dog could still have something in.
    public func boxes(for friend: Friend, now: Date) -> [String] {
        guard let key = friend.key, let channel = try? Channel(mine: mine, theirs: key) else { return [] }
        let today = Channel.day(now)
        return [channel.outbox(day: today), channel.outbox(day: today - 1)]
    }

    /// Take back first, then leave: if the connection drops halfway, the mistake is showing too little.
    public func send(_ wag: Wag, now: Date) async throws -> Report {
        let today = Channel.day(now)
        var report = Report(emptied: Array(wag.owed.keys))
        var letters: [(box: String, envelope: Data, seconds: Int)] = []
        for friend in wag.friends {
            guard let key = friend.key, let channel = try? Channel(mine: mine, theirs: key) else { continue }
            report.emptied.append(channel.outbox(day: today - 1))
            if let note = wag.note(for: friend, now: now) {
                let seconds = Int(min(note.ends.timeIntervalSince(now), 16 * 3600))
                letters.append((channel.outbox(day: today), try channel.seal(note, day: today), max(seconds, 60)))
            } else {
                report.emptied.append(channel.outbox(day: today))
            }
        }
        for start in stride(from: 0, to: report.emptied.count, by: 200) {
            try await relay.empty(Array(report.emptied[start..<min(start + 200, report.emptied.count)]))
        }
        for letter in letters {
            try Task.checkCancellation()
            try await relay.put(letter.envelope, in: letter.box, for: letter.seconds)
            report.left += 1
        }
        return report
    }

    /// Look in the boxes of walk buddies only. An envelope that does not open is treated as empty.
    public func collect(_ wag: Wag, now: Date) async throws -> [UUID: WalkNote] {
        let today = Channel.day(now)
        var boxes: [(box: String, friend: UUID, channel: Channel, day: Int)] = []
        for friend in wag.audience {
            guard let key = friend.key, let channel = try? Channel(mine: mine, theirs: key) else { continue }
            // Yesterday for a walk that crosses midnight, tomorrow for a clock that runs fast.
            for day in [today + 1, today, today - 1] { boxes.append((channel.inbox(day: day), friend.id, channel, day)) }
        }
        var found: [String: Data] = [:]
        for start in stride(from: 0, to: boxes.count, by: 200) {
            found.merge(try await relay.fetch(boxes[start..<min(start + 200, boxes.count)].map(\.box))) { a, _ in a }
        }
        var notes: [UUID: WalkNote] = [:]
        for item in boxes where notes[item.friend] == nil {
            guard let envelope = found[item.box] else { continue }
            notes[item.friend] = try? item.channel.open(envelope, day: item.day, now: now)
        }
        return notes
    }
}
