
import Foundation
import Security

final class KeychainManager {

    static let shared = KeychainManager()

    private init() {}

    private let service = "com.shumail.iEvidence"

    // MARK: - Save Value

    func save(key: String, value: String) -> Bool {

        guard let data = value.data(using: .utf8) else {
            return false
        }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]

        let updatedAttributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String:
                kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        // First try to update an existing value.
        let updateStatus = SecItemUpdate(
            query as CFDictionary,
            updatedAttributes as CFDictionary
        )

        if updateStatus == errSecSuccess {
            return true
        }

        // If the item does not exist, create a new one.
        if updateStatus == errSecItemNotFound {

            var newItem = query
            newItem[kSecValueData as String] = data
            newItem[kSecAttrAccessible as String] =
                kSecAttrAccessibleWhenUnlockedThisDeviceOnly

            return SecItemAdd(
                newItem as CFDictionary,
                nil
            ) == errSecSuccess
        }

        return false
    }

    // MARK: - Get Value

    func get(key: String) -> String? {

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: CFTypeRef?

        let status = SecItemCopyMatching(
            query as CFDictionary,
            &result
        )

        guard status == errSecSuccess,
              let data = result as? Data else {
            return nil
        }

        return String(data: data, encoding: .utf8)
    }

    // MARK: - Delete Value

    func delete(key: String) -> Bool {

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]

        let status = SecItemDelete(query as CFDictionary)

        return status == errSecSuccess ||
               status == errSecItemNotFound
    }
}
