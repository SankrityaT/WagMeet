import CryptoKit
import DogKit
import Observation
import SwiftUI

/// Holds the one `Wag`, saves it, and carries walks to and from friends.
@Observable
final class AppModel {
    enum Sharing: Equatable { case notSetUp, ready, trouble }

    private(set) var wag: Wag
    private(set) var now: Date
    private(set) var sharing: Sharing
    /// Set when a new phone means everyone needs sniffing again.
    var needsNewSniffs = false
    /// The file could not be read. We stop rather than write over it.
    private(set) var isLocked = false

    @ObservationIgnored private let vault: Vault?
    @ObservationIgnored private var key: Curve25519.KeyAgreement.PrivateKey
    @ObservationIgnored private var postie: Postie?
    @ObservationIgnored private var relay: (any Relay)?
    @ObservationIgnored private var sync: Task<Void, Never>?

    init(vault: Vault? = .standard(), relay: (any Relay)? = AppModel.configuredRelay(), now: Date = .now) {
        self.vault = vault
        self.now = now
        self.relay = relay
        wag = Wag()
        key = .init()
        sharing = relay == nil ? .notSetUp : .ready
        load()
    }

    #if DEBUG
    init(demo: Wag, key: Curve25519.KeyAgreement.PrivateKey, now: Date) {
        vault = nil
        relay = nil
        wag = demo
        self.key = key
        self.now = now
        sharing = .ready
    }
    #endif

    static func configuredRelay() -> (any Relay)? {
        guard let host = Bundle.main.wagSetting("WagRelayHost"), let key = Bundle.main.wagSetting("WagRelayKey"),
              let url = URL(string: "https://\(host)") else { return nil }
        return HTTPRelay(base: url, key: key)
    }

    private func load() {
        do {
            key = try Identity.key()
            if let saved = try vault?.load() { wag = saved }
            isLocked = false
            needsNewSniffs = wag.adopt(key: publicKey)
            postie = relay.map { Postie(relay: $0, mine: key) }
            wag.expire(now)
        } catch {
            // Most often the phone is still locked. Try again when the app comes forward.
            isLocked = true
        }
    }

    var publicKey: Data { key.publicKey.rawRepresentation }
    var dogName: String { wag.dog?.name ?? "Your dog" }

    func mySniff() -> Sniff? { wag.dog.map { Sniff(tag: $0, key: publicKey) } }

    // MARK: Changing things

    /// Every change goes through here, so every change is saved, and sent if friends should know.
    @discardableResult
    func change<Result>(_ edit: (inout Wag) -> Result) -> Result {
        let before = wag
        let result = edit(&wag)
        guard wag != before else { return result }
        save()
        showCard()
        if before.myWalk != wag.myWalk || before.isQuiet != wag.isQuiet || before.audience.map(\.id) != wag.audience.map(\.id) { refresh() }
        return result
    }

    private func save() {
        guard !isLocked, let vault else { return }
        do { try vault.save(wag) } catch { sharing = sharing == .notSetUp ? .notSetUp : .trouble }
    }

    private func showCard() {
        guard vault != nil else { return }
        WalkCardKeeper.update(wag)
    }

    func remove(_ friend: Friend, blocking: Bool) {
        // Their key is about to be forgotten, so write down which boxes to empty first.
        let boxes = postie?.boxes(for: friend, now: now) ?? []
        change {
            $0.owe(boxes, now: now)
            blocking ? $0.block(friend.id) : $0.forget(friend.id)
        }
        refresh()
    }

    func say(_ hello: WalkNote.Hello, to friend: Friend) {
        change { $0.say(hello, to: friend.id, now: now) }
        refresh()
    }

    /// Everything, everywhere: this phone's file, its key, and any envelopes still waiting.
    func eraseEverything() async {
        sync?.cancel()
        if let postie {
            var leaving = wag
            leaving.setQuiet(true)
            _ = try? await postie.send(leaving, now: now)
        }
        try? vault?.erase()
        Identity.erase()
        wag = Wag()
        WalkCardKeeper.end()
        load()
    }

    // MARK: Keeping up

    func cameForward() {
        // A demo keeps its own time.
        guard vault != nil else { return }
        if isLocked { load() }
        EndWalkIntent.end = { [weak self] in await self?.endFromLockScreen() }
        tick(.now)
        if !isLocked { showCard() }
        refresh()
    }

    /// From the lock screen there may only be a few seconds, so wait for friends to be told.
    private func endFromLockScreen() async {
        change { $0.endWalk() }
        await sync?.value
    }

    func tick(_ time: Date) {
        now = time
        let before = wag
        wag.expire(time)
        if wag != before { save() }
    }

    /// Send mine, then look for theirs. Runs one at a time.
    func refresh() {
        guard let postie, !isLocked else { return }
        sync?.cancel()
        sync = Task {
            do {
                change { wag in wag.willSend(wag.walkBuddies.contains { wag.note(for: $0, now: now) != nil }) }
                let report = try await postie.send(wag, now: now)
                guard !Task.isCancelled else { return }
                wag.sent(report)
                let audience = wag.audience
                let notes = try await postie.collect(wag, now: now)
                guard !Task.isCancelled else { return }
                for friend in audience { wag.receive(notes[friend.id], from: friend.id) }
                save()
                sharing = .ready
            } catch is CancellationError {
            } catch let error as URLError where error.code == .cancelled {
            } catch {
                sharing = .trouble
            }
        }
    }

    /// While the app is open, look every minute. Nothing runs when it is closed.
    func keepUp() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(60))
            guard !Task.isCancelled, vault != nil else { return }
            tick(.now)
            refresh()
        }
    }
}

extension Bundle {
    func wagSetting(_ name: String) -> String? {
        guard let value = object(forInfoDictionaryKey: name) as? String else { return nil }
        let text = value.trimmingCharacters(in: .whitespaces)
        return text.isEmpty ? nil : text
    }
}
