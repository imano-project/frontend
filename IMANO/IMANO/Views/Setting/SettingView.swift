//
//  SettingView.swift
//  IMANO
//
//  Created by 川岸遥奈 on 2026/10/28.
//

import SwiftUI
import UIKit

struct SettingView: View {
    // MARK: - Properties
    @StateObject private var settingViewModel = SettingViewModel()
    private let backgroundColor = Color(red: 0.98, green: 1.00, blue: 0.99)
    private let settingItems = [
        "通知",
        "登録している住所の確認・編集",
        "空き時間の判断基準",
        "カレンダー連携",
        "アカウント連携"
    ]

    // MARK: - Body
    var body: some View {
        VStack(spacing: 0) {
            headerView
            VStack(spacing: 0) {
                ForEach(settingItems, id: \.self) { item in
                    settingRow(title: item)
                }
                activityHistorySendView
                deviceInformationView
                dataDescriptionView
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(backgroundColor)
    }

    // MARK: - Header View
    private var headerView: some View {
        VStack(spacing: 0) {
            SettingHeaderView()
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

    // MARK: - Setting Row
    private func settingRow(title: String) -> some View {
        HStack {
            Text(title)
                .font(AppFonts.body)
                .foregroundStyle(.text)
            Spacer()
            Text(">")
                .font(AppFonts.body)
                .foregroundStyle(.text)
        }
        .frame(height: 64)
        .contentShape(Rectangle())
    }

    // MARK: - Activity History Send
    /// テスト用の行動履歴を backend（今は mock）に送る
    private var activityHistorySendView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button {
                settingViewModel.sendActivityHistory()
            } label: {
                HStack {
                    Text("行動履歴を送信（テスト）")
                        .font(AppFonts.body)
                        .foregroundStyle(.text)
                    Spacer()
                    if settingViewModel.isSendingActivityHistory {
                        ProgressView()
                    } else {
                        Text(">")
                            .font(AppFonts.body)
                            .foregroundStyle(.text)
                    }
                }
                .frame(height: 64)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(settingViewModel.isSendingActivityHistory)

            if let message = settingViewModel.sendResultMessage {
                Text(message)
                    .font(AppFonts.annotation)
                    .foregroundStyle(.text)
            }
            if let message = settingViewModel.sendErrorMessage {
                Text(message)
                    .font(AppFonts.annotation)
                    .foregroundStyle(.red)
            }
        }
    }

    // MARK: - Device Information
    private var deviceInformationView: some View {
        HStack {
            Text("端末情報")
                .font(AppFonts.body)
                .foregroundStyle(.text)
            Spacer()
            Text("\(UIDevice.current.model) / iOS \(UIDevice.current.systemVersion)")
                .font(AppFonts.body)
                .foregroundStyle(.text)
        }
        .frame(height: 64)
    }

    // MARK: - Data Description
    private var dataDescriptionView: some View {
        Text(
            """
            サーバーへの送信が不要なデータは、SwiftDataを使用して端末内に保存しています。
            これらのデータがサーバーに送信されたり、外部に公開されたりすることはありません。
            """
        )
        .font(AppFonts.annotation)
        .foregroundStyle(.text)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }
}

#Preview {
    SettingView()
}
