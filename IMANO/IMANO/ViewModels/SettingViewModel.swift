//
//  SettingViewModel.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/08.
//

import SwiftUI
import Combine

@MainActor
final class SettingViewModel: ObservableObject {

    // MARK: - Properties
    @Published private(set) var isSendingActivityHistory = false
    @Published private(set) var sendResultMessage: String?
    @Published private(set) var sendErrorMessage: String?

    private let activityHistoryAPI = ActivityHistoryAPI()

    // MARK: - Send Activity History
    /// テスト用の行動履歴を backend（今は mock）に送る。送信中は二重に送らない
    func sendActivityHistory() {
        guard !isSendingActivityHistory else { return }
        sendResultMessage = nil
        sendErrorMessage = nil
        guard let history = ActivityHistorySampleData.create() else {
            sendErrorMessage = "テスト用データを読み込めませんでした"
            return
        }
        isSendingActivityHistory = true
        Task { [weak self] in
            guard let self else { return }
            do {
                try await activityHistoryAPI.send(history)
                sendResultMessage = "送信しました"
            } catch {
                sendErrorMessage = error.localizedDescription
            }
            isSendingActivityHistory = false
        }
    }
}
