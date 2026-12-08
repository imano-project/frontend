//
//  APIError.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/08.
//

import Foundation

// MARK: - API Error
enum APIError: LocalizedError {
    /// サーバーまで届かなかった（オフライン、URL の誤り、mock が止まっているなど）
    case network(Error)
    /// サーバーが 2xx 以外を返した。本文が {"error", "message"} の形なら response に入る
    case server(statusCode: Int, response: APIErrorResponse?)
    /// HTTP の応答として読めなかった
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .network(let error):
            return "サーバーに接続できませんでした: \(error.localizedDescription)"
        case .server(let statusCode, let response):
            if let response {
                return "サーバーエラー（\(statusCode) \(response.error)）: \(response.message)"
            }
            return "サーバーエラー（\(statusCode)）"
        case .invalidResponse:
            return "サーバーの応答を読み取れませんでした"
        }
    }
}
