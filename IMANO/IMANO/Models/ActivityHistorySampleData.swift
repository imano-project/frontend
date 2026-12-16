//
//  ActivityHistorySampleData.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/08.
//

import Foundation

// MARK: - Activity History Sample Data
/// 送信を試すためのテスト用データ。
/// Notion「テストデータ取得」の 2回目（06:00〜12:00）と同じ内容
enum ActivityHistorySampleData {

    // MARK: - Create
    static func create() -> ActivityHistory? {
        let json = """
        {
          "historyId": "history_20261120_002",
          "userId": "user_001",
          "startAt": "2026-11-20T06:00:00+09:00",
          "endAt": "2026-11-20T12:00:00+09:00",
          "activities": [
            {
              "type": "stay",
              "label": "自宅",
              "startAt": "2026-11-20T06:00:00+09:00",
              "endAt": "2026-11-20T08:30:00+09:00",
              "latitude": 34.7001,
              "longitude": 135.5001
            },
            {
              "type": "move",
              "startAt": "2026-11-20T08:30:00+09:00",
              "endAt": "2026-11-20T09:00:00+09:00",
              "from": {
                "latitude": 34.7001,
                "longitude": 135.5001
              },
              "to": {
                "latitude": 34.705,
                "longitude": 135.51
              },
              "transportMode": "automotive"
            },
            {
              "type": "stay",
              "label": "自宅",
              "startAt": "2026-11-20T09:00:00+09:00",
              "endAt": "2026-11-20T12:00:00+09:00",
              "latitude": 34.705,
              "longitude": 135.51
            }
          ]
        }
        """

        guard let data = json.data(using: .utf8) else {
            return nil
        }
        return try? ActivityHistory.makeDecoder().decode(
            ActivityHistory.self,
            from: data
        )
    }
}
