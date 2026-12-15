import Foundation

/// タイムラインの各時刻に表示する予定と行動ヒントを選ぶ。
struct WidgetScheduleContent: Equatable {
    let todayTitles: [String]
    var todayCount: Int { todayTitles.count }
    let schedule: ScheduleDisplayItem?
    let isOngoing: Bool
    let action: Action?

    struct Action: Equatable {
        let label: String
        let date: Date
        let isDeparture: Bool
    }

    init(data: WidgetData, at date: Date, calendar: Calendar = .current) {
        let today = calendar.dateInterval(of: .day, for: date)
        let schedules = data.schedules.sorted { $0.startDate < $1.startDate }

        // 日付をまたぐ予定も、今日と重なる時間があれば件数に含める。
        todayTitles = schedules.filter { item in
            guard let today else { return false }
            return item.startDate < today.end && item.endDate > today.start
        }.map(\.title)

        // 次の予定を優先し、見つからなければ進行中の予定を表示する。
        let next = schedules.first { $0.startDate > date }
        let current = schedules.last { $0.startDate <= date && date < $0.endDate }
        schedule = next ?? current
        isOngoing = next == nil && current != nil
        action = next.flatMap { Self.action(for: $0, rules: data.rules, at: date) }
    }

    private static func action(for schedule: ScheduleDisplayItem, rules: [UserRule], at date: Date) -> Action? {
        // ルールの場所IDを、予定に保存されている場所名と照合する。
        let placeNames = ["pl_home": "自宅", "pl_school": "学校", "pl_work": "職場"]
        return rules.compactMap { rule -> Action? in
            guard rule.enabled else { return nil }
            if let placeID = rule.condition.placeId {
                guard let name = placeNames[placeID],
                      schedule.place.trimmingCharacters(in: .whitespacesAndNewlines) == name
                else { return nil }
            }
            if let keywords = rule.condition.keywords, !keywords.isEmpty {
                guard keywords.contains(where: {
                    !$0.isEmpty && schedule.title.localizedStandardContains($0)
                }) else { return nil }
            }

            let label: String
            let minutes: Int?
            switch rule.type {
            case "departure_notification":
                label = "出発通知"
                minutes = rule.action.minutesBefore
            case "arrival_buffer":
                label = "到着目安"
                minutes = rule.action.minutes
            default:
                return nil
            }

            guard let minutes, minutes >= 0 else { return nil }
            // 開始時刻から指定分数を引き、これから実行できるヒントだけを残す。
            let actionDate = schedule.startDate.addingTimeInterval(-Double(minutes) * 60)
            guard actionDate > date else { return nil }
            return Action(label: label, date: actionDate, isDeparture: rule.type == "departure_notification")
        }.min { $0.date < $1.date } // 条件に合うヒントのうち、時刻が最も近いものを表示する。
    }
}
