//
//  User.swift
//  IMANO
//
//  Created by 川岸遥奈 on 2026/12/08.
//

import Foundation

// MARK: - User
struct User: Codable, Identifiable {

    // MARK: - Properties
    let id: String
    let token: String
    let createdAt: Date
}
