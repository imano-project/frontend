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

    // MARK: - Properties
    @Published private(set) var currentUser: User?
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private let authAPI = AuthAPI()
    private let keychain = KeychainService()

    // MARK: - Initialize
    func initialize() async {

        guard !isLoading, currentUser == nil else {
            return
        }

        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            // 保存済みトークンを確認
            if let token = try keychain.load() {

                // 既存ユーザー情報を復元
                // 現段階ではID・作成日時は未保存なので
                // トークンだけを保持する
                print("既存トークンを確認しました")

                return
            }

            // 初回ユーザー登録
            let user = try await authAPI.register()

            // トークン保存
            try keychain.save(token: user.token)

            // ユーザー情報を保持
            currentUser = user

            print("ユーザー登録完了: \(user.id)")

        } catch {

            errorMessage = error.localizedDescription
            print("認証エラー: \(error)")
        }
    }
}
