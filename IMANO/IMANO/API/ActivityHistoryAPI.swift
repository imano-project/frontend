//
//  ActivityHistoryAPI.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/08.
//

import Foundation

// MARK: - Activity History API
/// 行動履歴を送る。今は、受け取った JSON を保存する mock の確認用の窓口（/app/requests）に送る。
/// 本来の送り先は /app/activities/history
struct ActivityHistoryAPI {

    // MARK: - Properties
    private let client: APIClient
    private let path = "/app/requests"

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
