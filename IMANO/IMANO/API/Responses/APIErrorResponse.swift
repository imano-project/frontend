//
//  APIErrorResponse.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/08.
//

import Foundation

// MARK: - API Error Response
/// エラーのときの本文。例: {"error": "UNAUTHORIZED", "message": "認証に失敗しました"}
nonisolated struct APIErrorResponse: Decodable {
    let error: String
    let message: String
}
