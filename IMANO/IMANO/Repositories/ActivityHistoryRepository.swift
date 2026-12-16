//
//  ActivityHistoryRepository.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/16.
//

import Foundation

// MARK: - Activity History Repository
/// 行動履歴を端末に保存し、backend（今は mock）に送る。送れたものは端末から消す
struct ActivityHistoryRepository {

    // MARK: - Properties
    private let store: ActivityHistoryStore
    private let api: ActivityHistoryAPI

    var hasUnsent: Bool {
        !store.loadUnsent().isEmpty
    }

    // MARK: - Initializer
    init(
        store: ActivityHistoryStore = ActivityHistoryStore(),
        api: ActivityHistoryAPI = ActivityHistoryAPI()
    ) {
        self.store = store
        self.api = api
    }

    // MARK: - Tracker
    func loadTracker() -> ActivityTracker? {
        store.loadTracker()
    }

    func saveTracker(_ tracker: ActivityTracker) throws {
        try store.saveTracker(tracker)
    }

    // MARK: - Histories
    func saveUnsent(_ history: ActivityHistory) throws {
        try store.saveUnsent(history)
    }

    /// まだ送っていない行動履歴を古い順に送り、送れたものから消す。
    /// 1件が失敗しても残りは送り、最後に最初のエラーを投げる
    @discardableResult
    func sendUnsent() async throws -> Int {
        var sentCount = 0
        var firstError: Error?
        for history in store.loadUnsent() {
            do {
                try await api.send(history)
                try store.deleteUnsent(history)
                sentCount += 1
            } catch {
                firstError = firstError ?? error
            }
        }
        if let firstError {
            throw firstError
        }
        return sentCount
    }

    /// まだ記録が続いている行動履歴を送る。保存したものは消さない
    func sendCurrent(_ history: ActivityHistory) async throws {
        try await api.send(history)
    }
}
