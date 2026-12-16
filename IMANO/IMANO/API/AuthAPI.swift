//
//  AuthAPI.swift
//  IMANO
//
//  Created by 川岸遥奈 on 2026/12/08.
//

import Foundation

// MARK: - Auth API
struct AuthAPI {

    // MARK: - Properties
    private let apiClient: APIClient

    // MARK: - Initializer
    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    // MARK: - Register User
    func register() async throws -> User {

        let data = try await apiClient.postForData(
            path: "/app/auth/register",
            body: Data(),
            requiresAuth: false
        )

        let decoder = JSONDecoder()

        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let dateString = try container.decode(String.self)

            let formatter = ISO8601DateFormatter()

            if let date = formatter.date(from: dateString) {
                return date
            }

            formatter.formatOptions = [
                .withInternetDateTime,
                .withFractionalSeconds
            ]

            if let date = formatter.date(from: dateString) {
                return date
            }

            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "日時の形式が不正です"
            )
        }

        return try decoder.decode(User.self, from: data)
    }
}
