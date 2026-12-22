import CryptoKit
import Foundation
import Security

/// This phone's own key. It never leaves: not to a server, not to iCloud, not to a new phone.
enum Identity {
    private static let query: [CFString: Any] = [
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: "wagmeet.identity",
        kSecAttrAccount: "v1",
    ]

    enum Trouble: Error { case keychain(OSStatus) }

    static func key() throws -> Curve25519.KeyAgreement.PrivateKey {
        var found: CFTypeRef?
        let status = SecItemCopyMatching(query.merging([kSecReturnData: true]) { $1 } as CFDictionary, &found)
        if status == errSecSuccess, let data = found as? Data { return try .init(rawRepresentation: data) }
        guard status == errSecItemNotFound else { throw Trouble.keychain(status) }

        let fresh = Curve25519.KeyAgreement.PrivateKey()
        let added = SecItemAdd(query.merging([
            kSecValueData: fresh.rawRepresentation,
            kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]) { $1 } as CFDictionary, nil)
        guard added == errSecSuccess else { throw Trouble.keychain(added) }
        return fresh
    }

    static func erase() { SecItemDelete(query as CFDictionary) }
}
