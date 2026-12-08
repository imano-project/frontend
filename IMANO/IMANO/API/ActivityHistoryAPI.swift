//
//  ActivityHistoryAPI.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/08.
//

import Foundation

// MARK: - Activity History API
/// POST /app/activities/history に行動履歴を送る
struct ActivityHistoryAPI {

    // MARK: - Properties
    private let client: APIClient
    private let path = "/app/activities/history"

    // MARK: - Initializer
    init(client: APIClient = APIClient()) {
        self.client = client
    }

    // MARK: - Send
    func send(_ history: ActivityHistory) async throws {
        let body = try ActivityHistory.makeEncoder().encode(history)
        try await client.post(path: path, body: body)
    }
}
