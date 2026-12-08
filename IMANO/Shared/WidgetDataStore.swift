import Foundation

nonisolated struct WidgetDataStore {
    static let appGroupID = "group.com.kokomeow.IMANO"
    static let widgetKind = "IMANO_Widget"

    private let directory: URL?
    private let schedulesFile = "widget-schedules.json"
    private let rulesFile = "widget-rules.json"

    init(directory: URL? = FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: WidgetDataStore.appGroupID
    )) {
        self.directory = directory
    }

    func loadForDisplay() throws -> WidgetData {
        guard let directory else { throw CocoaError(.fileReadNoPermission) }
        let schedules: [ScheduleDisplayItem] = try readFile(at: directory.appendingPathComponent(schedulesFile))
        return WidgetData(schedules: schedules, rules: loadRules())
    }

    func loadWeather() -> WidgetWeather? {
        guard let directory else { return nil }
        let url = directory.appendingPathComponent("widget-weather.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WidgetWeather.self, from: data)
    }

    func saveWeather(_ weather: WidgetWeather) throws {
        guard let directory else { throw CocoaError(.fileWriteNoPermission) }
        let url = directory.appendingPathComponent("widget-weather.json")
        try JSONEncoder().encode(weather).write(to: url, options: .atomic)
    }

    func load() -> WidgetData {
        WidgetData(schedules: loadSchedules(), rules: loadRules())
    }

    func loadSchedules() -> [ScheduleDisplayItem] {
        loadFile(schedulesFile)
    }

    func loadRules() -> [UserRule] {
        loadFile(rulesFile)
    }

    func saveSchedule(_ schedule: ScheduleDisplayItem) throws {
        try upsert(schedule, in: schedulesFile)
    }

    func saveRule(_ rule: UserRule) throws {
        try upsert(rule, in: rulesFile)
    }

    private func loadFile<Item: Decodable>(_ name: String) -> [Item] {
        guard let directory else { return [] }
        return (try? readFile(at: directory.appendingPathComponent(name))) ?? []
    }

    private func readFile<Item: Decodable>(at url: URL) throws -> [Item] {
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode([Item].self, from: data)
        } catch CocoaError.fileReadNoSuchFile {
            return []
        }
    }

    private func upsert<Item: Codable & Identifiable>(_ item: Item, in name: String) throws {
        guard let directory else { throw CocoaError(.fileWriteNoPermission) }
        let url = directory.appendingPathComponent(name)
        var items: [Item] = try readFile(at: url)

        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index] = item
        } else {
            items.insert(item, at: 0)
        }

        try JSONEncoder().encode(items).write(to: url, options: .atomic)
    }
}
