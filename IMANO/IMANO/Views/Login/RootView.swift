//
//  RootView.swift
//  IMANO
//
//  Created by 川岸遥奈 on 2026/11/12.
//

import SwiftUI

// MARK: - Root View
struct RootView: View {

    // MARK: - Screen
    private enum Screen {
        case login
        case permission
        case address
        case calendar
        case widget
        case main
    }

    // MARK: - Properties
    @ObservedObject var authService: AuthService

    @State private var currentScreen: Screen = .login
    @State private var homeAddress = ""
    @State private var additionalAddresses: [AddressFormItem] = []

    // MARK: - Body
    var body: some View {
        Group {
            if authService.isLoading {
                AuthLoadingView()
            } else if let error = authService.errorMessage {
                VStack(spacing: 16) {
                    Text("接続できませんでした")
                        .font(.headline)
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("再試行") {
                        Task {
                            await authService.initialize()
                        }
                    }
                }
                .padding()
            } else if authService.currentUser != nil {
                screenContent
            } else {
                AuthLoadingView()
            }
        }
    }

    // MARK: - Screen Content
    @ViewBuilder
    private var screenContent: some View {
        switch currentScreen {
        case .login:
            LoginView {
                currentScreen = .main
            }
        case .permission:
            SetupView(
                onNext: {
                    currentScreen = .address
                }
            )
        case .address:
            AddressSetupView(
                onNext: { home, addresses in
                    homeAddress = home
                    additionalAddresses = addresses
                    currentScreen = .calendar
                },
                onSkip: {
                    currentScreen = .calendar
                }
            )
        case .calendar:
            CalendarSetupView(
                onNext: {
                    currentScreen = .widget
                },
                onSkip: {
                    currentScreen = .widget
                },
                onGoogleConnect: {
                    // Google連携処理は後で実装
                }
            )
        case .widget:
            WidgetSetupView(
                onNext: {
                    currentScreen = .main
                },
                onSkip: {
                    currentScreen = .main
                }
            )
        case .main:
            MainTabView()
        }
    }
}
