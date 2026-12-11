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
        let now = Date()
        let snapshot = load()
        // 読み込みに失敗した場合はエラーを表示し、15分後の再取得を要求する。
        if snapshot.data == nil {
            completion(Timeline(entries: [snapshot.entry(at: now)], policy: .after(now.addingTimeInterval(900))))
            return
        }

        let midnight = Calendar.current.dateInterval(of: .day, for: now)?.end
            ?? now.addingTimeInterval(86_400)
        func upcoming(_ date: Date) -> Bool { date > now && date < midnight }
        // 日付が変わるまでは、予定の開始・終了と天気の有効期限に表示を切り替える。
        let schedules = snapshot.data?.schedules ?? []
        var dates = Set(schedules.flatMap { [$0.startDate, $0.endDate] }.filter(upcoming))
        if let expiry = snapshot.weather?.expiresAt, upcoming(expiry) {
            dates.insert(expiry)
        }
        dates.insert(now)
        // 各ヒントの時刻に再評価し、次に表示できるヒントがあれば切り替える。
        for date in dates.sorted() {
            var next = snapshot.entry(at: date).content?.action?.date
            while let actionDate = next, upcoming(actionDate), dates.insert(actionDate).inserted {
                next = snapshot.entry(at: actionDate).content?.action?.date
            }
        }

        completion(Timeline(entries: dates.sorted().map(snapshot.entry(at:)), policy: .after(midnight)))
    }

    private func load() -> WidgetSnapshot {
        let store = WidgetDataStore()
        return WidgetSnapshot(data: try? store.loadForDisplay(), weather: store.loadWeather())
    }
}

/// 一度読み取った共有データを使い、時刻ごとの表示内容を作る。
private struct WidgetSnapshot {
    let data: WidgetData?
    let weather: WidgetWeather?

    func entry(at date: Date) -> WidgetScheduleEntry {
        WidgetScheduleEntry(
            date: date,
            content: data.map { WidgetScheduleContent(data: $0, at: date) },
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
    let entry: WidgetScheduleEntry

    var body: some View {
        WidgetScheduleView(entry: entry, family: family)
            .containerBackground(for: .widget) { Color(uiColor: .systemBackground) }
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
