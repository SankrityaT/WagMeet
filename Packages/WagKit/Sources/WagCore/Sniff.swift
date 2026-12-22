import CryptoKit
import Foundation

/// What a sniff carries: the tag, and a public key that lets the two phones talk privately later.
/// It goes from one screen to the other phone's camera. No server is involved.
public struct Sniff: Equatable, Sendable {
    public var tag: DogTag
    public var key: Data

    public init(tag: DogTag, key: Data) {
        self.tag = tag
        self.key = key
    }

    public enum Trouble: Error, Equatable, Sendable { case notWagMeet, newerVersion, unreadable, yourself }

    private struct Wire: Codable { var t: DogTag; var k: Data }

    static let prefix = "WAGMEET:1:"
    /// Bigger than any honest tag, far smaller than anything that could hurt a parser.
    static let maxLength = 1200

    public func code() throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return Self.prefix + (try encoder.encode(Wire(t: tag, k: key))).base64EncodedString()
    }

    public static func read(_ code: String, me: Data) throws -> Sniff {
        guard code.hasPrefix("WAGMEET:") else { throw Trouble.notWagMeet }
        guard code.hasPrefix(prefix) else { throw Trouble.newerVersion }
        guard code.count <= maxLength,
              let data = Data(base64Encoded: String(code.dropFirst(prefix.count))),
              let wire = try? JSONDecoder().decode(Wire.self, from: data),
              wire.k.count == 32,
              (try? Curve25519.KeyAgreement.PublicKey(rawRepresentation: wire.k)) != nil,
              let tag = wire.t.cleaned()
        else { throw Trouble.unreadable }
        guard wire.k != me else { throw Trouble.yourself }
        return Sniff(tag: tag, key: wire.k)
    }
}
