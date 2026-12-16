//
//  ActivityHistory.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/08.
//

import Foundation

// MARK: - Activity History
/// 6時間ごとに区切った行動履歴。backend に送る JSON の形と同じ
nonisolated struct ActivityHistory: Codable, Equatable {
    /// ログインがまだ無いので、固定の ID を使う
    static let temporaryUserId = "user_001"

    let historyId: String
    let userId: String
    let startAt: Date
    let endAt: Date
    let activities: [Activity]
}

// MARK: - Activity
/// 行動履歴の中の1件。JSON では "type" で滞在（stay）と移動（move）を見分ける
nonisolated enum Activity: Codable, Equatable {
    case stay(Stay)
    case move(Move)

    nonisolated struct Stay: Codable, Equatable {
        let label: String?
        let startAt: Date
        let endAt: Date
        let latitude: Double
        let longitude: Double
    }

    nonisolated struct Move: Codable, Equatable {
        let startAt: Date
        let endAt: Date
        let from: Coordinate
        let to: Coordinate
        let transportMode: TransportMode
    }

    private enum CodingKeys: String, CodingKey {
        case type
    }

    private enum ActivityType: String, Codable {
        case stay
        case move
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(ActivityType.self, forKey: .type) {
        case .stay:
            self = .stay(try Stay(from: decoder))
        case .move:
            self = .move(try Move(from: decoder))
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .stay(let stay):
            try container.encode(ActivityType.stay, forKey: .type)
            try stay.encode(to: encoder)
        case .move(let move):
            try container.encode(ActivityType.move, forKey: .type)
            try move.encode(to: encoder)
        }
    }
}

// MARK: - Coordinate
nonisolated struct Coordinate: Codable, Equatable {
    let latitude: Double
    let longitude: Double
}

// MARK: - Transport Mode
/// 移動手段。backend の transportMode と同じ値
nonisolated enum TransportMode: String, Codable {
    case walking
    case running
    case cycling
    case automotive
    case unknown
}

// MARK: - JSON
nonisolated extension ActivityHistory {
    /// 日時を端末のタイムゾーン付き（例: 2026-11-20T06:00:00+09:00）で書く。
    /// JSONEncoder の .iso8601 は UTC（末尾が Z）で書くので使わない
    static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(makeDateFormatter().string(from: date))
        }
        return encoder
    }

    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            guard let date = makeDateFormatter().date(from: text) else {
                throw DecodingError.dataCorruptedError(
                    in: container,
                    debugDescription: "日時の形が ISO 8601 ではありません: \(text)"
                )
            }
            return date
        }
        return decoder
    }

    private static func makeDateFormatter() -> ISO8601DateFormatter {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = .current
        return formatter
    }
}
