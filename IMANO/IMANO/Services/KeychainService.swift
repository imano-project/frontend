//
//  KeychainService.swift
//  IMANO
//
//  Created by 川岸遥奈 on 2026/12/08.
//

import Foundation
import Security

// MARK: - Keychain Service

final class KeychainService {

    // MARK: - Properties

    private let service = "com.imano.auth"
    private let account = "authUser"

    // MARK: - Save User

    func saveUser(_ user: User) throws {

        let encoder = JSONEncoder()
        let data = try encoder.encode(user)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String:
                kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        // 既存データを削除
        SecItemDelete(query as CFDictionary)

        let status = SecItemAdd(
            query as CFDictionary,
            nil
        )

        guard status == errSecSuccess else {
            throw NSError(
                domain: "KeychainService",
                code: Int(status),
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "ユーザー情報の保存に失敗しました"
                ]
            )
        }
    }

    // MARK: - Load User

    func loadUser() throws -> User? {

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: CFTypeRef?

        let status = SecItemCopyMatching(
            query as CFDictionary,
            &result
        )

        if status == errSecItemNotFound {
            return nil
        }

        guard status == errSecSuccess,
              let data = result as? Data else {
            throw NSError(
                domain: "KeychainService",
                code: Int(status),
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "ユーザー情報の取得に失敗しました"
                ]
            )
        }

        return try JSONDecoder().decode(User.self, from: data)
    }
}
