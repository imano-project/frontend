//
//  SettingHeaderView.swift
//  IMANO
//
//  Created by 川岸遥奈 on 2026/12/01.
//

import SwiftUI

struct SettingHeaderView: View {
    // MARK: - Body
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 0) {
                Text("設定")
                    .font(AppFonts.heading)
                    .foregroundStyle(.text)
                Spacer()
            }
        }
        .frame(height: 80)
        .foregroundStyle(.black)
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color(.main))
                .frame(height: 1)
        }
    }
}
