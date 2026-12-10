import Foundation
import Security

/// Abstraction for future Keychain-backed VC Auth API token storage.
/// Production credentials and tokens must NEVER be stored in `UserDefaults`.
public protocol SecureTokenStore: Sendable {
    func save(data: Data, forAccount account: String) throws
    func load(forAccount account: String) throws -> Data?
    func delete(forAccount account: String) throws
}

public enum SecureStorageError: Error, Equatable {
    case unexpectedStatus(OSStatus)
}

public final class KeychainSecureStorage: SecureTokenStore, @unchecked Sendable {
    private let service: String

    public init(service: String = "gov.venturacounty.healthwellness.auth") {
        self.service = service
    }

    public func save(data: Data, forAccount account: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData as String: data
        ]
        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw SecureStorageError.unexpectedStatus(status)
        }
    }

    public func load(forAccount account: String) throws -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess else {
            throw SecureStorageError.unexpectedStatus(status)
        }
        return item as? Data
    }

    public func delete(forAccount account: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw SecureStorageError.unexpectedStatus(status)
        }
    }
}
