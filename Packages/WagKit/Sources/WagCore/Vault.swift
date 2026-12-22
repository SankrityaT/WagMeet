import Foundation

/// The one file. Encrypted by the phone whenever it is locked.
public struct Vault: Sendable {
    public let url: URL

    public init(url: URL) { self.url = url }

    public static func standard() -> Vault {
        Vault(url: URL.applicationSupportDirectory.appending(path: "wag.json"))
    }

    public func load() throws -> Wag? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode(Wag.self, from: Data(contentsOf: url))
    }

    public func save(_ wag: Wag) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        #if os(iOS)
        try JSONEncoder().encode(wag).write(to: url, options: [.atomic, .completeFileProtection])
        #else
        try JSONEncoder().encode(wag).write(to: url, options: .atomic)
        #endif
    }

    public func erase() throws {
        if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
    }
}
