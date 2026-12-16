//
//  AuthLoadingView.swift
//  IMANO
//
//  Created by 川岸遥奈 on 2026/12/08.
//

import SwiftUI

// MARK: - Auth Loading View
struct AuthLoadingView: View {

    // MARK: - Body
    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.3)
            Text("準備しています...")
                .font(AppFonts.body)
                .foregroundStyle(Color(.text))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Color(.background)
                .ignoresSafeArea()
        }
    }
}
