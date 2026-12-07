import Foundation

nonisolated struct UserRule: Codable, Identifiable {
    let id: String
    let name: String
    let memo: String?
    let type: String
    let enabled: Bool
    let condition: RuleCondition
    let action: RuleAction
}

nonisolated struct RuleCondition: Codable {
    let placeId: String?
    let keywords: [String]?
}

nonisolated struct RuleAction: Codable {
    let minutes: Int?
    let minutesBefore: Int?
}
