//
//  APIClient.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/08.
//

import Foundation

// MARK: - API Client
/// backend（今は mock）に JSON を送る。
/// 認証のヘッダーと、エラーの読み取りをここにまとめる
struct APIClient {

    // MARK: - Properties
    private let configuration: APIConfiguration
    private let session: URLSession

    // MARK: - Initializer
    init(
        configuration: APIConfiguration = .load(),
        session: URLSession = .shared
    ) {
        self.configuration = configuration
        self.session = session
    }

    // MARK: - Post
    /// 2xx なら成功。本文は読まない（mock は本文なしで返す）
    func post(path: String, body: Data) async throws {
        var request = URLRequest(
            url: configuration.baseURL.appending(path: path)
        )
        request.httpMethod = "POST"
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(
            "Bearer \(APIConfiguration.accessToken)",
            forHTTPHeaderField: "Authorization"
        )
        if let clientId = configuration.accessClientId,
           let clientSecret = configuration.accessClientSecret {
            request.setValue(clientId, forHTTPHeaderField: "CF-Access-Client-Id")
            request.setValue(clientSecret, forHTTPHeaderField: "CF-Access-Client-Secret")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError.network(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let errorResponse = try? JSONDecoder().decode(
                APIErrorResponse.self,
                from: data
            )
            throw APIError.server(
                statusCode: httpResponse.statusCode,
                response: errorResponse
            )
        }
    }
}
