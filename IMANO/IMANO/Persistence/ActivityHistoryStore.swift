//
//  ActivityHistoryStore.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/16.
//

import Foundation

// MARK: - Activity History Store
/// 記録中の状態と、まだ送っていない行動履歴を、端末の中に JSON で保存する
struct ActivityHistoryStore {

    // MARK: - Properties
    private let directory: URL
    private let trackerFile = "tracker.json"
    private let historyPrefix = "history_"

    // MARK: - Initializer
    init(
        directory: URL = .applicationSupportDirectory
            .appending(path: "ActivityHistory")
    ) {
        self.directory = directory
    }

    // MARK: - Tracker
    func loadTracker() -> ActivityTracker? {
        guard let data = try? Data(
            contentsOf: directory.appending(path: trackerFile)
        ) else { return nil }
        return try? JSONDecoder().decode(ActivityTracker.self, from: data)
    }

    func saveTracker(_ tracker: ActivityTracker) throws {
        try write(JSONEncoder().encode(tracker), to: trackerFile)
    }

    // MARK: - Unsent Histories
    func saveUnsent(_ history: ActivityHistory) throws {
        try write(
            ActivityHistory.makeEncoder().encode(history),
            to: "\(history.historyId).json"
        )
    }

    /// 古い順に返す。読めないファイルは飛ばす
    func loadUnsent() -> [ActivityHistory] {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil
        )) ?? []
        return files
            .filter { $0.lastPathComponent.hasPrefix(historyPrefix) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap { file in
                guard let data = try? Data(contentsOf: file) else { return nil }
                return try? ActivityHistory.makeDecoder().decode(
                    ActivityHistory.self,
                    from: data
                )
            }
    }

    func deleteUnsent(_ history: ActivityHistory) throws {
        let file = directory.appending(path: "\(history.historyId).json")
        do {
            try FileManager.default.removeItem(at: file)
        } catch CocoaError.fileNoSuchFile {
            // すでに消えているなら、することはない
        }
    }

    // MARK: - Private Methods
    /// 画面をロックしている間も記録するので、再起動後に1度ロックを解除したら読み書きできる保護にする
    private func write(_ data: Data, to name: String) throws {
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        try data.write(
            to: directory.appending(path: name),
            options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
        )
    }
}
