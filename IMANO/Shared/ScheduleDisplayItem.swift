import Foundation

nonisolated struct ScheduleDisplayItem: Codable, Equatable, Identifiable {

    // MARK: - Properties
    let id: String
    var title: String
    var startDate: Date
    var endDate: Date
    var place: String
    var type: String
    var memo: String
    var size: ScheduleCardSize
}

nonisolated enum ScheduleCardSize: String, Codable {
    case large
    case medium
    case small
}
