//
//  AuthService.swift
//  IMANO
//
//  Created by 川岸遥奈 on 2026/12/08.
//

import Foundation
import Combine

// MARK: - Auth Service
@MainActor
final class AuthService: ObservableObject {

    // MARK: - Published Properties
    @Published private(set) var currentUser: User?
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    // MARK: - Services
    private let authAPI = AuthAPI()
    private let keychain = KeychainService()

    // MARK: - Initialize
    func initialize() async {
        // すでに処理中、またはユーザー情報がある場合は終了
        guard !isLoading, currentUser == nil else {
            return
        }
        isLoading = true
        errorMessage = nil
        defer {
            isLoading = false
        }
        do {
            // MARK: - Restore Existing User
            if let user = try keychain.loadUser() {
                currentUser = user
                print("既存ユーザーを確認しました: \(user.id)")
                return
            }

            // MARK: - Register Anonymous User
            let user = try await authAPI.register()

            // MARK: - Save User
            try keychain.saveUser(user)
            currentUser = user
            print("ユーザー登録完了: \(user.id)")
        } catch {
            errorMessage = error.localizedDescription
            print("認証エラー: \(error)")
        }
    }
}
