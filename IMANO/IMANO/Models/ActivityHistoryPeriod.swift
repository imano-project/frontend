//
//  ActivityHistoryPeriod.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/16.
//

import Foundation

// MARK: - Activity History Period
/// 行動履歴を送る時間の区切り（0時・6時・12時・18時から6時間ずつ）
nonisolated struct ActivityHistoryPeriod: Codable, Equatable {

    // MARK: - Properties
    static let hours = 6

    let historyId: String
    let startAt: Date
    let endAt: Date

    // MARK: - Initializer
    /// date が入る区切りを作る
    init(containing date: Date) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let day = calendar.dateComponents([.year, .month, .day, .hour], from: date)
        let index = (day.hour ?? 0) / Self.hours
        let startOfDay = calendar.startOfDay(for: date)
        startAt = calendar.date(
            byAdding: .hour,
            value: index * Self.hours,
            to: startOfDay
        ) ?? startOfDay
        endAt = calendar.date(
            byAdding: .hour,
            value: Self.hours,
            to: startAt
        ) ?? startAt.addingTimeInterval(TimeInterval(Self.hours * 3600))
        historyId = String(
            format: "history_%04d%02d%02d_%03d",
            day.year ?? 0,
            day.month ?? 0,
            day.day ?? 0,
            index + 1
        )
    }

    // MARK: - Next
    var next: ActivityHistoryPeriod {
        ActivityHistoryPeriod(containing: endAt)
    }
}
