//
//  ActivityRecordingService.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/16.
//

import BackgroundTasks
import CoreLocation
import OSLog
import UIKit

// MARK: - Activity Recording Service
/// 位置と移動状態を受け取って行動履歴を記録し、6時間の区切りが終わったら送る。
/// 止まっている間は位置の取得を止め、滞在地点のまわりを出たら iOS に起こしてもらう
@MainActor
final class ActivityRecordingService {

    // MARK: - Properties
    static let shared = ActivityRecordingService()
    private let refreshTaskIdentifier = "com.kokomeow.IMANO.activity-history-refresh"

    private let exitRadius: CLLocationDistance = 100
    private let departureCheckDuration: TimeInterval = 2 * 60
    private let tickInterval: TimeInterval = 30
    private let resendInterval: TimeInterval = 15 * 60

    private let logger = Logger(subsystem: "com.kokomeow.IMANO", category: "ActivityRecording")
    private let repository = ActivityHistoryRepository()
    private let motionService = MotionService()
    private let locationService = LocationService(
        desiredAccuracy: kCLLocationAccuracyNearestTenMeters,
        distanceFilter: kCLDistanceFilterNone
    )

    private var tracker = ActivityTracker()
    private var movementState: MovementState = .unknown
    private var isAuthorized = false
    private var isStarted = false
    private var isUpdatingLocation = false
    private var isSending = false
    private var departureCheckStartedAt: Date?
    private var monitoredPlace: Coordinate?
    private var lastSavedAt: Date?
    private var lastSendAttemptAt: Date?
    private var timer: Timer?

    // MARK: - Initializer
    private init() {}

    // MARK: - Start
    /// アプリの起動時に1回呼ぶ。iOS に裏で起こされたときもここから始まる
    func start() {
        guard !isStarted else { return }
        isStarted = true
        // 予約より先に登録しないと、予約したときにアプリが落ちる
        registerBackgroundRefresh()
        if let savedTracker = repository.loadTracker() {
            tracker = savedTracker
            tracker.resume()
        }
        // 起こされた理由が「まわりを出た」かもしれないので、最初は位置を確かめる
        departureCheckStartedAt = Date()
        setupMotionService()
        setupLocationService()
        timer = Timer.scheduledTimer(
            withTimeInterval: tickInterval,
            repeats: true
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.tick()
            }
        }
        scheduleBackgroundRefresh()
        tick()
    }

    // MARK: - Send Now
    /// 送っていない行動履歴と、いまの区切りのここまでの分を送る。
    /// いまの区切りは記録が続いているので、区切りが終わったら同じ historyId でもう一度送る
    func sendNow() async throws -> ActivityHistory? {
        tracker.tick(now: Date())
        saveFinishedHistories()
        try await repository.sendUnsent()
        guard let history = tracker.makeCurrentHistory(now: Date()) else {
            return nil
        }
        try await repository.sendCurrent(history)
        return history
    }
}

// MARK: - Private Methods
private extension ActivityRecordingService {
    func setupMotionService() {
        motionService.onActivityUpdate = { [weak self] state, startedAt in
            DispatchQueue.main.async {
                guard let self else { return }
                self.movementState = state
                self.tracker.update(movementState: state, since: startedAt, now: Date())
                self.handleTrackerChange()
            }
        }
    }

    func setupLocationService() {
        locationService.onLocationUpdate = { [weak self] location in
            DispatchQueue.main.async {
                guard let self else { return }
                // 位置の取得を止めている間に届くのは、大きく動いたときの通知
                if !self.isUpdatingLocation, self.isOutsideStay(location) {
                    self.departureCheckStartedAt = Date()
                }
                self.tracker.update(with: ActivityTracker.LocationSample(
                    coordinate: Coordinate(
                        latitude: location.coordinate.latitude,
                        longitude: location.coordinate.longitude
                    ),
                    accuracy: location.horizontalAccuracy,
                    timestamp: location.timestamp
                ))
                self.finishDepartureCheckIfPossible(with: location)
                self.handleTrackerChange()
            }
        }
        locationService.onAuthorizationChange = { [weak self] status in
            DispatchQueue.main.async {
                self?.handleAuthorizationChange(status)
            }
        }
        locationService.onRegionExit = { [weak self] in
            DispatchQueue.main.async {
                guard let self else { return }
                self.departureCheckStartedAt = Date()
                self.updateMonitoring()
            }
        }
        locationService.enableBackgroundUpdates()
    }

    func isOutsideStay(_ location: CLLocation) -> Bool {
        guard let place = tracker.stayPlace else { return false }
        return location.distance(from: CLLocation(
            latitude: place.latitude,
            longitude: place.longitude
        )) >= exitRadius
    }

    func handleAuthorizationChange(_ status: CLAuthorizationStatus) {
        isAuthorized = status == .authorizedWhenInUse || status == .authorizedAlways
        // 「使用中のみ」の許可をホーム画面でもらったあとに、「常に」を頼む
        if status == .authorizedWhenInUse {
            locationService.requestAlwaysPermission()
        }
        if isAuthorized {
            motionService.startMonitoring()
            locationService.startMonitoringSignificantChanges()
        } else {
            motionService.stopMonitoring()
        }
        updateMonitoring()
    }

    /// 確かめ始めてから時間がたち、使える測位も届いたら、確かめ終わったことにする
    func finishDepartureCheckIfPossible(with location: CLLocation) {
        guard let departureCheckStartedAt,
              location.horizontalAccuracy >= 0,
              location.horizontalAccuracy <= ActivityTracker.maximumAccuracy,
              location.timestamp.timeIntervalSince(departureCheckStartedAt)
                >= departureCheckDuration else { return }
        self.departureCheckStartedAt = nil
    }

    func tick() {
        tracker.tick(now: Date())
        handleTrackerChange()
    }

    func handleTrackerChange() {
        saveFinishedHistories()
        saveTrackerIfNeeded()
        updateMonitoring()
        sendUnsentHistoriesIfNeeded()
    }

    /// 移動しているか確かめている間だけ位置を取り、止まっている間はまわりを出たかだけを見張る
    func updateMonitoring() {
        let needsLocation = isAuthorized && (
            tracker.stayPlace == nil ||
            movementState.isMoving ||
            departureCheckStartedAt != nil ||
            !MotionService.isAvailable
        )
        if needsLocation != isUpdatingLocation {
            isUpdatingLocation = needsLocation
            if needsLocation {
                locationService.startUpdatingLocation()
            } else {
                locationService.stopUpdatingLocation()
            }
        }

        let place = isAuthorized ? tracker.stayPlace : nil
        guard place != monitoredPlace else { return }
        monitoredPlace = place
        if let place {
            locationService.startMonitoringExit(
                from: CLLocationCoordinate2D(
                    latitude: place.latitude,
                    longitude: place.longitude
                ),
                radius: exitRadius
            )
        } else {
            locationService.stopMonitoringExit()
        }
    }

    func saveFinishedHistories() {
        let previousTracker = tracker
        let histories = tracker.takeFinishedHistories(now: Date())
        guard !histories.isEmpty else { return }
        do {
            for history in histories {
                try repository.saveUnsent(history)
            }
            try repository.saveTracker(tracker)
            lastSendAttemptAt = nil
            scheduleBackgroundRefresh()
        } catch {
            // 保存できなかった分を失わないよう、取り出す前に戻して次の機会にやり直す
            tracker = previousTracker
            logger.error("Activity history could not be saved: \(error.localizedDescription, privacy: .private)")
        }
    }

    /// 移動中は測位のたびに呼ばれるので、書き込みは間隔をあける。滞在と移動が切り替わったらすぐ書く
    func saveTrackerIfNeeded() {
        let now = Date()
        let isSwitched = tracker.stayPlace != monitoredPlace
        if !isSwitched, let lastSavedAt,
           now.timeIntervalSince(lastSavedAt) < tickInterval {
            return
        }
        do {
            try repository.saveTracker(tracker)
            lastSavedAt = now
        } catch {
            logger.error("Tracker could not be saved: \(error.localizedDescription, privacy: .private)")
        }
    }

    func sendUnsentHistoriesIfNeeded() {
        if let lastSendAttemptAt,
           Date().timeIntervalSince(lastSendAttemptAt) < resendInterval {
            return
        }
        lastSendAttemptAt = Date()
        guard repository.hasUnsent else { return }
        // 送り終わる前に止められないよう、iOS に少し待ってもらう
        var taskIdentifier = UIBackgroundTaskIdentifier.invalid
        taskIdentifier = UIApplication.shared.beginBackgroundTask {
            UIApplication.shared.endBackgroundTask(taskIdentifier)
            taskIdentifier = .invalid
        }
        Task {
            await sendUnsentHistories()
            if taskIdentifier != .invalid {
                UIApplication.shared.endBackgroundTask(taskIdentifier)
                taskIdentifier = .invalid
            }
        }
    }

    func sendUnsentHistories() async {
        guard !isSending else { return }
        isSending = true
        defer { isSending = false }
        do {
            try await repository.sendUnsent()
        } catch {
            // 送れなかった分は端末に残っているので、次の機会に送る
            logger.error("Activity history could not be sent: \(error.localizedDescription, privacy: .private)")
        }
    }

    func registerBackgroundRefresh() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: refreshTaskIdentifier,
            using: .main
        ) { [weak self] task in
            MainActor.assumeIsolated {
                self?.refreshInBackground(task)
            }
        }
    }

    /// 滞在が続いて位置の通知が来ないときも、区切りを過ぎたら送る
    func refreshInBackground(_ task: BGTask) {
        tracker.tick(now: Date())
        saveFinishedHistories()
        scheduleBackgroundRefresh()
        let sending = Task {
            await sendUnsentHistories()
            task.setTaskCompleted(success: !repository.hasUnsent)
        }
        task.expirationHandler = {
            sending.cancel()
        }
    }

    func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: refreshTaskIdentifier)
        // 区切りの直前に止まったときは、到着が決まるまで待ってから送る
        request.earliestBeginDate = ActivityHistoryPeriod(containing: Date())
            .endAt.addingTimeInterval(ActivityTracker.stayDuration)
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            logger.error("Background refresh could not be scheduled: \(error.localizedDescription, privacy: .private)")
        }
    }
}
