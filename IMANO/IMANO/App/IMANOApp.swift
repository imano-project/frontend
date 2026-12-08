//
//  IMANOApp.swift
//  IMANO
//
//  Created by 川岸遥奈 on 2026/10/23.
//

import SwiftUI

// MARK: - IMANO App
@main
struct IMANOApp: App {

    // MARK: - Properties
    @StateObject private var authService = AuthService()

    // MARK: - Body
    var body: some Scene {
        WindowGroup {
            RootView(authService: authService)
                .task {
                    await authService.initialize()
                }
        }
    }
}
