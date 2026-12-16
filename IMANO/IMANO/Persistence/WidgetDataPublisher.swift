import Foundation
import OSLog
import WidgetKit

@MainActor
enum WidgetDataPublisher {
    private static let logger = Logger(subsystem: "com.kokomeow.IMANO", category: "WidgetData")

    static func saveSchedule(_ schedule: ScheduleDisplayItem) {
        save { try WidgetDataStore().saveSchedule(schedule) }
    }

    static func saveRule(_ rule: UserRule) {
        save { try WidgetDataStore().saveRule(rule) }
    }

    static func saveWeather(_ weather: WeatherInfo) {
        let snapshot = WidgetWeather(
            temperature: weather.temperature,
            symbolName: weather.symbolName,
            updatedAt: weather.updatedAt,
            city: weather.city
        )
        save { try WidgetDataStore().saveWeather(snapshot) }
    }

    private static func save(_ write: () throws -> Bool) {
        do {
            guard try write() else { return }
            WidgetCenter.shared.reloadTimelines(ofKind: WidgetDataStore.widgetKind)
        } catch {
            logger.error("Widget data could not be saved: \(error.localizedDescription, privacy: .private)")
        }
    }
}
