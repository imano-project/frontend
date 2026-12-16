//
//  APIConfiguration.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/08.
//

import Foundation

// MARK: - API Configuration
/// 送り先と、Cloudflare Access を通るための情報。
/// 公開版の値は git に入らない Secrets.plist（アプリに同梱）から読む。
/// Secrets.plist が無い、または MockAPIBaseURL が空なら、ローカルの mock（localhost:4010）に送る
struct APIConfiguration {

    // MARK: - Properties
    let baseURL: URL
    let accessClientId: String?
    let accessClientSecret: String?

    static let localBaseURL = URL(string: "http://localhost:4010")!
    /// mock は中身を確かめないので、空でなければどんな文字列でもよい
    static let accessToken = "mock-token"

    // MARK: - Load
    static func load(from bundle: Bundle = .main) -> APIConfiguration {
        let secrets = loadSecrets(from: bundle)
        let baseURL = value(for: "MockAPIBaseURL", in: secrets)
            .flatMap { URL(string: $0) } ?? localBaseURL
        return APIConfiguration(
            baseURL: baseURL,
            accessClientId: value(for: "CFAccessClientId", in: secrets),
            accessClientSecret: value(for: "CFAccessClientSecret", in: secrets)
        )
    }

    private static func loadSecrets(from bundle: Bundle) -> [String: Any] {
        guard let url = bundle.url(forResource: "Secrets", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(
                from: data,
                format: nil
              ) as? [String: Any] else {
            return [:]
        }
        return plist
    }

    private static func value(for key: String, in secrets: [String: Any]) -> String? {
        guard let text = secrets[key] as? String else {
            return nil
        }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
