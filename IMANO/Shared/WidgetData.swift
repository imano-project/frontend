nonisolated struct WidgetData {
    let schedules: [ScheduleDisplayItem]
    let rules: [UserRule]

    static let empty = WidgetData(schedules: [], rules: [])
}
