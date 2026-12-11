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
        let rules: [UserRule] = try readFile(at: directory.appendingPathComponent(rulesFile))
        return WidgetData(schedules: schedules, rules: rules)
    }

    func loadWeather() -> WidgetWeather? {
        guard let directory else { return nil }
        let url = directory.appendingPathComponent("widget-weather.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WidgetWeather.self, from: data)
    }

    @discardableResult
    func saveWeather(_ weather: WidgetWeather) throws -> Bool {
        guard let directory else { throw CocoaError(.fileWriteNoPermission) }
        let url = directory.appendingPathComponent("widget-weather.json")
        guard weather != loadWeather() else { return false }
        try JSONEncoder().encode(weather).write(to: url, options: .atomic)
        return true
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

    @discardableResult
    func saveSchedule(_ schedule: ScheduleDisplayItem) throws -> Bool {
        try upsert(schedule, in: schedulesFile)
    }

    @discardableResult
    func saveRule(_ rule: UserRule) throws -> Bool {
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

    private func upsert<Item: Codable & Equatable & Identifiable>(_ item: Item, in name: String) throws -> Bool {
        guard let directory else { throw CocoaError(.fileWriteNoPermission) }
        let url = directory.appendingPathComponent(name)
        var items: [Item] = try readFile(at: url)

        if let index = items.firstIndex(where: { $0.id == item.id }) {
            guard items[index] != item else { return false }
            items[index] = item
        } else {
            items.insert(item, at: 0)
        }

        try JSONEncoder().encode(items).write(to: url, options: .atomic)
        return true
    }
}
