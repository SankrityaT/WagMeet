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

    /// Put my walk where my walk buddies can find it, and take it back from everyone else.
    public func send(_ wag: Wag, now: Date) async throws {
        let today = Channel.day(now)
        var stale: [String] = []
        for friend in wag.friends {
            guard let key = friend.key, let channel = try? Channel(mine: mine, theirs: key) else { continue }
            if let note = wag.note(for: friend, now: now) {
                let seconds = Int(min(note.ends.timeIntervalSince(now), 16 * 3600))
                try await relay.put(channel.seal(note, day: today), in: channel.outbox(day: today), for: max(seconds, 60))
            } else {
                stale.append(channel.outbox(day: today))
            }
            stale.append(channel.outbox(day: today - 1))
        }
        try await relay.empty(stale)
    }

    /// Take back anything left for a dog who is about to leave the pack.
    public func withdraw(from friend: Friend, now: Date) async throws {
        guard let key = friend.key else { return }
        let channel = try Channel(mine: mine, theirs: key), today = Channel.day(now)
        try await relay.empty([channel.outbox(day: today), channel.outbox(day: today - 1)])
    }

    /// Look in the boxes of walk buddies only. An envelope that does not open is treated as empty.
    public func collect(_ wag: Wag, now: Date) async throws -> [UUID: WalkNote] {
        let today = Channel.day(now)
        var boxes: [(box: String, friend: UUID, channel: Channel, day: Int)] = []
        for friend in wag.audience {
            guard let key = friend.key, let channel = try? Channel(mine: mine, theirs: key) else { continue }
            // Yesterday too, for a walk that crosses midnight.
            for day in [today, today - 1] { boxes.append((channel.inbox(day: day), friend.id, channel, day)) }
        }
        let found = try await relay.fetch(boxes.map(\.box))
        var notes: [UUID: WalkNote] = [:]
        for item in boxes where notes[item.friend] == nil {
            guard let envelope = found[item.box] else { continue }
            notes[item.friend] = try? item.channel.open(envelope, day: item.day, now: now)
        }
        return notes
    }
}
