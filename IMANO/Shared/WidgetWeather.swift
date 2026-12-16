import Foundation

nonisolated struct WidgetWeather: Codable, Equatable {
    let temperature: Double
    let symbolName: String
    let updatedAt: Date
    let city: String?

    var expiresAt: Date { updatedAt.addingTimeInterval(3_600) }
}
