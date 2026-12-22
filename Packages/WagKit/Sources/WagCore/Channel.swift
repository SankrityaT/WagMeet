import CryptoKit
import Foundation

/// A private line between two phones that have sniffed each other.
///
/// Each phone mixes its own secret with the other's public key and both arrive at the same
/// answer, which nobody else can. From that come the message key and the address of the box a
/// message is left in. So the relay holds a sealed envelope at a random-looking address: it
/// cannot read the park, the dog or the time, and the address changes every day, so it cannot
/// follow a pair from one day to the next either.
///
/// What the relay can still see, and we should say so: that some envelope was left and picked
/// up, when, and the network address of the phone that did it.
public struct Channel: Sendable {
    private let root: SymmetricKey
    private let me: Data
    private let them: Data

    public init(mine: Curve25519.KeyAgreement.PrivateKey, theirs: Data) throws {
        let key = try Curve25519.KeyAgreement.PublicKey(rawRepresentation: theirs)
        me = mine.publicKey.rawRepresentation
        them = theirs
        let ordered = [me, them].sorted { $0.lexicographicallyPrecedes($1) }
        root = try mine.sharedSecretFromKeyAgreement(with: key).hkdfDerivedSymmetricKey(
            using: SHA256.self, salt: Data("wagmeet/pair/v1".utf8), sharedInfo: ordered[0] + ordered[1], outputByteCount: 32)
    }

    public static func day(_ date: Date) -> Int { Int((date.timeIntervalSince1970 / 86_400).rounded(.down)) }

    /// Where I leave things for them.
    public func outbox(day: Int) -> String { box(from: me, day: day) }
    /// Where they leave things for me.
    public func inbox(day: Int) -> String { box(from: them, day: day) }

    private func box(from sender: Data, day: Int) -> String {
        derive("box/\(day)/", sender).withUnsafeBytes { $0.map { String(format: "%02x", $0) }.joined() }
    }

    private func derive(_ label: String, _ sender: Data) -> SymmetricKey {
        HKDF<SHA256>.deriveKey(inputKeyMaterial: root, info: Data(label.utf8) + sender, outputByteCount: 32)
    }

    /// Every envelope is the same size, so its length says nothing.
    static let paddedSize = 256
    public static let envelopeSize = paddedSize + 28

    public func seal(_ note: WalkNote, day: Int) throws -> Data {
        let body = try JSONEncoder().encode(note)
        guard body.count <= Self.paddedSize - 2 else { throw Trouble.tooBig }
        var plain = Data([UInt8(body.count >> 8), UInt8(body.count & 0xFF)]) + body
        plain.append(Data(count: Self.paddedSize - plain.count))
        return try ChaChaPoly.seal(plain, using: derive("key/", me), authenticating: Data(outbox(day: day).utf8)).combined
    }

    public func open(_ envelope: Data, day: Int, now: Date) throws -> WalkNote {
        let plain = try ChaChaPoly.open(ChaChaPoly.SealedBox(combined: envelope), using: derive("key/", them),
                                        authenticating: Data(inbox(day: day).utf8))
        guard plain.count == Self.paddedSize else { throw Trouble.malformed }
        let bytes = [UInt8](plain)
        let length = Int(bytes[0]) << 8 | Int(bytes[1])
        guard length <= Self.paddedSize - 2 else { throw Trouble.malformed }
        let note = try JSONDecoder().decode(WalkNote.self, from: Data(bytes[2..<(2 + length)]))
        guard let clean = note.cleaned(now: now) else { throw Trouble.malformed }
        return clean
    }

    public enum Trouble: Error, Equatable, Sendable { case tooBig, malformed }
}
