//
//  MotionService.swift
//  IMANO
//
//  Created by 川岸遥奈 on 2026/11/02.
//

import CoreMotion

final class MotionService {
    
    // MARK: - Properties
    /// 移動状態と、その状態が始まった時刻を知らせる
    var onActivityUpdate: ((MovementState, Date) -> Void)?
    static var isAvailable: Bool {
        CMMotionActivityManager.isActivityAvailable()
    }
    private let activityManager = CMMotionActivityManager()
    
    // MARK: - Methods
    func startMonitoring() {
        guard Self.isAvailable else {
            return
        }
        activityManager.startActivityUpdates(to: .main) { [weak self] activity in
            guard let activity else {
                return
            }
            let state = MovementState(activity: activity)
            self?.onActivityUpdate?(state, activity.startDate)
        }
    }
    
    func stopMonitoring() {
        activityManager.stopActivityUpdates()
    }
}
