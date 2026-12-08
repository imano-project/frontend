import Foundation

nonisolated struct WidgetWeather: Codable {
    let temperature: Double
    let symbolName: String
    let updatedAt: Date

    var expiresAt: Date { updatedAt.addingTimeInterval(3_600) }
}
