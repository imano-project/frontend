//
//  AuthAPI.swift
//  IMANO
//
//  Created by 川岸遥奈 on 2026/12/08.
//

import Foundation

// MARK: - Auth API
final class AuthAPI {
    // MARK: - Properties
    private let baseURL = " https://imano-mock-api.yohhhhhh.com/healthz"
    // MARK: - Register User
    func register() async throws -> User {
        guard let url = URL(
            string: "\(baseURL)/app/user/register"
        ) else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        // MARK: - API Request
        let (data, response) = try await URLSession.shared.data(
            for: request
        )
        
        // MARK: - Response Check
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard httpResponse.statusCode == 201 else {
            throw NSError(
                domain: "AuthAPI",
                code: httpResponse.statusCode,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "ユーザー登録に失敗しました"
                ]
            )
        }

        // MARK: - Decode Response
        let decoder = JSONDecoder()
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let dateString = try container.decode(String.self)
            let standardFormatter = ISO8601DateFormatter()
            standardFormatter.formatOptions = [
                .withInternetDateTime
            ]
            if let date = standardFormatter.date(
                from: dateString
            ) {
                return date
            }
            if let date = formatter.date(
                from: dateString
            ) {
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
