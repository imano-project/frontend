import Foundation

nonisolated struct UserRule: Codable, Equatable, Identifiable {
    let id: String
    let name: String
    let memo: String?
    let type: String
    let enabled: Bool
    let condition: RuleCondition
    let action: RuleAction
}

nonisolated struct RuleCondition: Codable, Equatable {
    let placeId: String?
    let keywords: [String]?
}

nonisolated struct RuleAction: Codable, Equatable {
    let minutes: Int?
    let minutesBefore: Int?
}
