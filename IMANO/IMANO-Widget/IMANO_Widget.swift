import SwiftUI
import WidgetKit

/// App Group の共有データから WidgetKit のタイムラインを組み立てる。
struct WidgetScheduleProvider: TimelineProvider {
    func placeholder(in context: Context) -> WidgetScheduleEntry {
        .example
    }

    func getSnapshot(in context: Context, completion: @escaping (WidgetScheduleEntry) -> Void) {
        completion(context.isPreview ? .example : load().entry(at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WidgetScheduleEntry>) -> Void) {
        completion(load().timeline(from: .now))
    }

    private func load() -> WidgetSnapshot {
        let store = WidgetDataStore()
        return WidgetSnapshot(data: try? store.loadForDisplay(), weather: store.loadWeather())
    }
}

/// 一度読み取った共有データを使い、時刻ごとの表示内容を作る。
struct WidgetSnapshot {
    let data: WidgetData?
    let weather: WidgetWeather?

    func timeline(from now: Date, calendar: Calendar = .current) -> Timeline<WidgetScheduleEntry> {
        let current = entry(at: now, calendar: calendar)
        // データの読み取り失敗時はエラー表示で再試行を待つ。
        guard let data else {
            return Timeline(entries: [current], policy: .after(now.addingTimeInterval(15 * 60)))
        }

        let midnight = calendar.dateInterval(of: .day, for: now)?.end ?? now.addingTimeInterval(86_400)
        let nextMidnight = calendar.dateInterval(of: .day, for: midnight)?.end
            ?? midnight.addingTimeInterval(86_400)
        func upcoming(_ date: Date) -> Bool { date > now && date < nextMidnight }

        // 日付変更時に再取得を要求し、遅れた場合に備えて翌日分も渡しておく。
        var dates = Set(data.schedules.flatMap { [$0.startDate, $0.endDate] }.filter(upcoming))
        dates.insert(now)
        dates.insert(midnight)
        if let expiry = weather?.expiresAt, upcoming(expiry) {
            dates.insert(expiry)
        }

        // ヒントの時刻が過ぎたら、次に表示できるヒントを評価する。
        for date in dates.sorted() {
            var hintDate = entry(at: date, calendar: calendar).content?.action?.date
            while let date = hintDate, upcoming(date), dates.insert(date).inserted {
                hintDate = entry(at: date, calendar: calendar).content?.action?.date
            }
        }

        // 表示内容に変化がない予定の開始・終了では更新しない。
        var entries = [current]
        for date in dates.sorted().dropFirst() {
            let candidate = entry(at: date, calendar: calendar)
            guard let previous = entries.last else { continue }
            if !calendar.isDate(previous.date, inSameDayAs: date)
                || previous.content != candidate.content
                || previous.weather != candidate.weather {
                entries.append(candidate)
            }
        }
        return Timeline(entries: entries, policy: .after(midnight))
    }

    func entry(at date: Date, calendar: Calendar = .current) -> WidgetScheduleEntry {
        WidgetScheduleEntry(
            date: date,
            content: data.map { WidgetScheduleContent(data: $0, at: date, calendar: calendar) },
            weather: weather.flatMap { date < $0.expiresAt ? $0 : nil }
        )
    }
}

struct WidgetScheduleEntry: TimelineEntry {
    let date: Date
    let content: WidgetScheduleContent?
    let weather: WidgetWeather?

    // プレースホルダーとプレビューで使用する表示例。
    static var example: Self {
        let date = Date.now
        let schedule = ScheduleDisplayItem(
            id: "preview", title: "お昼ごはん", startDate: date.addingTimeInterval(3600),
            endDate: date.addingTimeInterval(7200), place: "〇〇モール",
            type: "登録予定", memo: "予算1000円", size: .small
        )
        let rule = UserRule(
            id: "preview", name: "移動の準備", memo: nil, type: "departure_notification",
            enabled: true, condition: RuleCondition(placeId: nil, keywords: nil),
            action: RuleAction(minutes: nil, minutesBefore: 30)
        )
        return WidgetSnapshot(
            data: WidgetData(schedules: [schedule], rules: [rule]),
            weather: WidgetWeather(temperature: 13, symbolName: "cloud.sun", updatedAt: date, city: "大阪府大阪市")
        ).entry(at: date)
    }
}

private struct WidgetScheduleRootView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: WidgetScheduleEntry

    var body: some View {
        WidgetScheduleView(entry: entry, family: family)
            .containerBackground(for: .widget) {
                if colorScheme == .dark {
                    Color(uiColor: .systemBackground)
                } else {
                    Color(red: 0.97, green: 0.99, blue: 0.98)
                }
            }
    }
}

struct IMANO_Widget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetDataStore.widgetKind, provider: WidgetScheduleProvider()) { entry in
            WidgetScheduleRootView(entry: entry)
        }
        .configurationDisplayName("IMANO の予定")
        .description("今日の予定と、次の予定や行動のヒントを確認できます。")
        .supportedFamilies([.systemSmall, .systemMedium])
        // 色付きの領域を端まで広げるため、余白はビュー側で管理する。
        .contentMarginsDisabled()
    }
}

#Preview(as: .systemSmall) {
    IMANO_Widget()
} timeline: {
    WidgetScheduleEntry.example
}

#Preview(as: .systemMedium) {
    IMANO_Widget()
} timeline: {
    WidgetScheduleEntry.example
    WidgetSnapshot(data: .empty, weather: nil).entry(at: .now)
    WidgetSnapshot(data: nil, weather: nil).entry(at: .now)
}
