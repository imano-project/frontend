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

    private let activityRecordingService = ActivityRecordingService.shared

    // MARK: - Send Activity History
    /// 記録中の行動履歴を、6時間の区切りを待たずに backend（今は mock）に送る。
    /// 送信中は二重に送らない
    func sendActivityHistory() {
        guard !isSendingActivityHistory else { return }
        sendResultMessage = nil
        sendErrorMessage = nil
        isSendingActivityHistory = true
        Task { [weak self] in
            guard let self else { return }
            do {
                if let history = try await activityRecordingService.sendNow() {
                    sendResultMessage = "送信しました（滞在と移動 \(history.activities.count)件）"
                } else {
                    sendErrorMessage = "まだ記録がありません。位置情報の許可を確認してください"
                }
            } catch {
                sendErrorMessage = error.localizedDescription
            }
            isSendingActivityHistory = false
        }
    }
}
