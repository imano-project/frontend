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
    private let account = "authToken"

    // MARK: - Save Token
    func save(token: String) throws {

        let data = Data(token.utf8)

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

        // 新しいトークンを保存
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
                        "トークンの保存に失敗しました"
                ]
            )
        }
    }

    // MARK: - Load Token
    func load() throws -> String? {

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
              let data = result as? Data,
              let token = String(data: data, encoding: .utf8) else {
            throw NSError(
                domain: "KeychainService",
                code: Int(status),
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "トークンの取得に失敗しました"
                ]
            )
        }

        return token
    }

    // MARK: - Delete Token
    func delete() throws {

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let status = SecItemDelete(query as CFDictionary)

        guard status == errSecSuccess ||
                status == errSecItemNotFound else {
            throw NSError(
                domain: "KeychainService",
                code: Int(status),
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "トークンの削除に失敗しました"
                ]
            )
        }
    }
}
