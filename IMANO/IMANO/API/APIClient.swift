//
//  APIClient.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/08.
//

import Foundation

// MARK: - API Client
/// backend（今は mock）に JSON を送る。
/// 認証のヘッダーと、エラーの読み取りをここにまとめる。
struct APIClient {

    // MARK: - Properties
    private let configuration: APIConfiguration
    private let session: URLSession
    private let accessToken: String?

    // MARK: - Initializer
    init(
        configuration: APIConfiguration = .load(),
        session: URLSession = .shared,
        accessToken: String? = nil
    ) {
        self.configuration = configuration
        self.session = session
        self.accessToken = accessToken
    }


    // MARK: - Post
    /// 2xx なら成功。レスポンス本文は使用しない。
    func post(path: String, body: Data) async throws {
        _ = try await performRequest(
            path: path,
            method: "POST",
            body: body
        )
    }

    // MARK: - Post For Data
    /// 2xx なら成功。レスポンス本文の Data を返す。
    func postForData(
        path: String,
        body: Data,
        requiresAuth: Bool = true
    ) async throws -> Data {
        return try await performRequest(
            path: path,
            method: "POST",
            body: body,
            requiresAuth: requiresAuth
        )
    }

    // MARK: - Perform Request
    /// 共通の通信・認証・エラー処理
    private func performRequest(
        path: String,
        method: String,
        body: Data,
        requiresAuth: Bool = true
    ) async throws -> Data {
        var request = URLRequest(
            url: configuration.baseURL.appending(path: path)
        )
        request.httpMethod = method
        request.httpBody = body
        if !body.isEmpty {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if requiresAuth, let accessToken {
            request.setValue(
                "Bearer \(accessToken)",
                forHTTPHeaderField: "Authorization"
            )
        }
        if let clientId = configuration.accessClientId,
           let clientSecret = configuration.accessClientSecret {
            request.setValue(clientId, forHTTPHeaderField: "CF-Access-Client-Id")
            request.setValue(clientSecret, forHTTPHeaderField: "CF-Access-Client-Secret")
        }

        // MARK: - API Request
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError.network(error)
        }

        // MARK: - Response Check
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            print("HTTP Status:", httpResponse.statusCode)
            print("Response Body:", String(data: data, encoding: .utf8) ?? "読み取り不可")
            let errorResponse = try? JSONDecoder().decode(APIErrorResponse.self, from: data)
            throw APIError.server(
                statusCode: httpResponse.statusCode,
                response: errorResponse
            )
        }
        return data
    }
}
