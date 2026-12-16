//
//  ActivityTracker.swift
//  IMANO
//
//  Created by ShrimpFuffy0831 on 2026/12/16.
//

import CoreLocation

// MARK: - Activity Tracker
/// 位置と移動状態から、滞在と移動を見分けて並べる。
/// OS には触らず、渡された値と時刻だけで結果が決まる
nonisolated struct ActivityTracker: Codable {

    // MARK: - Settings
    /// 滞在地点からこれ以上離れたら移動とみなす（m）
    static let departureDistance: CLLocationDistance = 30
    /// 止まっている判定のときに、測位のずれとみなさない距離（m）
    static let certainDepartureDistance: CLLocationDistance = 100
    /// 同じ場所にこれだけいたら滞在とみなす（秒）
    static let stayDuration: TimeInterval = 10 * 60
    /// 誤差がこれより大きい測位は使わない（m）
    static let maximumAccuracy: CLLocationAccuracy = 100
    /// 移動中に記録がこれだけ途切れたら、その間は補わない（秒）
    static let maximumGap: TimeInterval = 30 * 60

    // MARK: - Types
    /// 1回の測位
    struct LocationSample {
        let coordinate: Coordinate
        let accuracy: CLLocationAccuracy
        let timestamp: Date
    }

    fileprivate enum Phase: Codable {
        case idle
        case stay(startAt: Date, place: Coordinate)
        case move(OngoingMove)
    }

    fileprivate struct OngoingMove: Codable {
        var startAt: Date
        var from: Coordinate
        var durations: [TransportMode: TimeInterval]
        var stop: StopCandidate
    }

    /// 移動中に止まったかもしれない場所。ここに stayDuration いたら到着とみなす
    fileprivate struct StopCandidate: Codable {
        let place: Coordinate
        let since: Date
        /// ここに来てからの移動手段ごとの時間。到着と決まったら移動には数えない
        var durations: [TransportMode: TimeInterval] = [:]
    }

    // MARK: - Properties
    private var phase: Phase = .idle
    private var activities: [Activity] = []
    private var period: ActivityHistoryPeriod?
    private var movementState: MovementState = .unknown
    private var movingSince: Date?
    private var lastPlace: Coordinate?
    private var lastEventAt: Date?
    /// 区切りの時刻を過ぎて最初に測った場所。移動を区切りで分けるときに使う
    private var placeAtPeriodEnd: Coordinate?

    var isMoving: Bool {
        if case .move = phase { return true }
        return false
    }

    /// 滞在している場所。移動中と、まだ何も記録していないときは nil
    var stayPlace: Coordinate? {
        if case .stay(_, let place) = phase { return place }
        return nil
    }
}

// MARK: - Events
nonisolated extension ActivityTracker {
    /// アプリを起動し直したとき、前の移動状態は古いので捨てる
    mutating func resume() {
        movementState = .unknown
        movingSince = nil
    }

    mutating func update(with sample: LocationSample) {
        guard sample.accuracy >= 0,
              sample.accuracy <= Self.maximumAccuracy else { return }
        if let lastEventAt, sample.timestamp < lastEventAt.addingTimeInterval(-60) {
            return
        }
        let time = max(sample.timestamp, lastEventAt ?? sample.timestamp)
        advance(to: time)
        if period == nil {
            period = ActivityHistoryPeriod(containing: time)
        }
        if let period, time >= period.endAt, placeAtPeriodEnd == nil {
            placeAtPeriodEnd = sample.coordinate
        }

        switch phase {
        case .idle:
            phase = .stay(startAt: time, place: sample.coordinate)
        case .stay(let startAt, let place):
            guard hasLeft(place, sample: sample) else { break }
            let departedAt = min(max(movingSince ?? time, startAt), time)
            append(.stay(makeStay(from: startAt, to: departedAt, place: place)))
            phase = .move(OngoingMove(
                startAt: departedAt,
                from: place,
                durations: [:],
                stop: StopCandidate(place: sample.coordinate, since: time)
            ))
        case .move(var move):
            if hasLeft(move.stop.place, sample: sample) {
                move.durations.merge(move.stop.durations, uniquingKeysWith: +)
                move.stop = StopCandidate(place: sample.coordinate, since: time)
                phase = .move(move)
            } else if time.timeIntervalSince(move.stop.since) >= Self.stayDuration {
                arrive(move)
            }
        }
        lastPlace = sample.coordinate
    }

    /// since は、その移動状態が始まった時刻
    mutating func update(
        movementState newState: MovementState,
        since: Date,
        now: Date
    ) {
        advance(to: now)
        if newState.isMoving, !movementState.isMoving {
            movingSince = since
            correctDeparture(to: since, mode: newState.transportMode)
        } else if newState == .stationary {
            movingSince = nil
        }
        movementState = newState
    }

    /// 測位が届かなくても時間を進める
    mutating func tick(now: Date) {
        advance(to: now)
        // トンネルの中など、測位が無いまま動いている間は到着とみなさない
        guard case .move(let move) = phase,
              !movementState.isMoving,
              now.timeIntervalSince(move.stop.since) >= Self.stayDuration else { return }
        arrive(move)
    }
}

// MARK: - Histories
nonisolated extension ActivityTracker {
    /// 終わった区切りの行動履歴を取り出す。続いている滞在と移動は区切りの時刻で2つに分ける
    mutating func takeFinishedHistories(now: Date) -> [ActivityHistory] {
        var histories: [ActivityHistory] = []
        while let period, period.endAt < now {
            // 区切りの前に止まっていて、到着かどうかがまだ決まらないときは待つ
            if case .move(let move) = phase,
               move.stop.since < period.endAt,
               now.timeIntervalSince(period.endAt) < Self.stayDuration {
                break
            }
            // 区切りの前から同じ場所にいるなら、そこを区切りの時刻の場所とする
            if case .move(let move) = phase, move.stop.since <= period.endAt {
                placeAtPeriodEnd = move.stop.place
            }
            if let history = makeHistory(period: period, now: now) {
                histories.append(history)
            }
            startNextPeriod(after: period, now: now)
        }
        return histories
    }

    /// いまの区切りの、ここまでの行動履歴。記録は続ける
    func makeCurrentHistory(now: Date) -> ActivityHistory? {
        guard let period else { return nil }
        return makeHistory(period: period, now: now)
    }
}

// MARK: - Private Methods
nonisolated private extension ActivityTracker {
    mutating func advance(to time: Date) {
        defer { lastEventAt = max(lastEventAt ?? time, time) }
        guard case .move(var move) = phase, let lastEventAt else { return }
        let elapsed = time.timeIntervalSince(lastEventAt)
        guard elapsed > 0 else { return }
        if elapsed > Self.maximumGap {
            append(.move(makeMove(move, endAt: lastEventAt)))
            phase = .idle
        } else if let mode = movementState.transportMode {
            move.stop.durations[mode, default: 0] += elapsed
            phase = .move(move)
        }
    }

    mutating func arrive(_ move: OngoingMove) {
        let arrivedAt = max(move.stop.since, move.startAt)
        let durations = move.durations.isEmpty ? move.stop.durations : move.durations
        append(.move(Activity.Move(
            startAt: move.startAt,
            endAt: arrivedAt,
            from: move.from,
            to: move.stop.place,
            transportMode: longestMode(in: durations)
        )))
        phase = .stay(startAt: arrivedAt, place: move.stop.place)
    }

    /// 離れたと気づいたあとに、もっと前から動いていたと分かったら、出発の時刻をさかのぼって直す。
    /// 裏で起こされたときは、移動状態が位置より遅れて届くことがある
    mutating func correctDeparture(to movedAt: Date, mode: TransportMode?) {
        guard case .move(var move) = phase,
              movedAt < move.startAt,
              case .stay(let stay) = activities.last,
              stay.endAt == move.startAt else { return }
        let departedAt = max(movedAt, stay.startAt)
        if let mode {
            move.durations[mode, default: 0] += move.startAt.timeIntervalSince(departedAt)
        }
        activities.removeLast()
        append(.stay(makeStay(
            from: stay.startAt,
            to: departedAt,
            place: move.from
        )))
        move.startAt = departedAt
        phase = .move(move)
    }

    func hasLeft(_ place: Coordinate, sample: LocationSample) -> Bool {
        let distance = CLLocation(
            latitude: place.latitude,
            longitude: place.longitude
        ).distance(from: CLLocation(
            latitude: sample.coordinate.latitude,
            longitude: sample.coordinate.longitude
        ))
        guard distance >= max(Self.departureDistance, sample.accuracy) else {
            return false
        }
        // 止まっている判定なのに場所が動いたときは、はっきり離れた場合だけ認める
        return movementState != .stationary ||
        distance >= Self.certainDepartureDistance
    }

    mutating func append(_ activity: Activity) {
        guard activity.startAt < activity.endAt else { return }
        activities.append(activity)
    }

    func makeStay(from startAt: Date, to endAt: Date, place: Coordinate) -> Activity.Stay {
        Activity.Stay(
            label: nil,
            startAt: startAt,
            endAt: endAt,
            latitude: place.latitude,
            longitude: place.longitude
        )
    }

    func makeMove(_ move: OngoingMove, endAt: Date) -> Activity.Move {
        Activity.Move(
            startAt: move.startAt,
            endAt: endAt,
            from: move.from,
            to: lastPlace ?? move.stop.place,
            transportMode: longestMode(
                in: move.durations.merging(move.stop.durations, uniquingKeysWith: +)
            )
        )
    }

    func longestMode(in durations: [TransportMode: TimeInterval]) -> TransportMode {
        durations.max { $0.value < $1.value }?.key ?? .unknown
    }

    func ongoingActivity(now: Date) -> Activity? {
        switch phase {
        case .idle:
            return nil
        case .stay(let startAt, let place):
            return .stay(makeStay(from: startAt, to: now, place: place))
        case .move(let move):
            return .move(makeMove(move, endAt: now))
        }
    }

    func makeHistory(period: ActivityHistoryPeriod, now: Date) -> ActivityHistory? {
        let all = activities + [ongoingActivity(now: now)].compactMap { $0 }
        let inPeriod = all.compactMap {
            $0.clipped(
                from: period.startAt,
                to: period.endAt,
                boundaryPlace: placeAtPeriodEnd
            )
        }
        guard !inPeriod.isEmpty else { return nil }
        return ActivityHistory(
            historyId: period.historyId,
            userId: ActivityHistory.temporaryUserId,
            startAt: period.startAt,
            endAt: period.endAt,
            activities: inPeriod
        )
    }

    mutating func startNextPeriod(after ended: ActivityHistoryPeriod, now: Date) {
        activities = activities.compactMap {
            $0.clipped(
                from: ended.endAt,
                to: .distantFuture,
                boundaryPlace: placeAtPeriodEnd
            )
        }
        switch phase {
        case .idle:
            break
        case .stay(let startAt, let place):
            phase = .stay(startAt: max(startAt, ended.endAt), place: place)
        case .move(var move):
            if move.startAt < ended.endAt {
                move.startAt = ended.endAt
                move.from = placeAtPeriodEnd ?? lastPlace ?? move.from
                phase = .move(move)
            }
        }
        placeAtPeriodEnd = nil
        let hasRecord = !activities.isEmpty || ongoingActivity(now: now) != nil
        period = hasRecord ? ended.next : nil
    }
}

// MARK: - Activity Clipping
nonisolated private extension Activity {
    var startAt: Date {
        switch self {
        case .stay(let stay): return stay.startAt
        case .move(let move): return move.startAt
        }
    }

    var endAt: Date {
        switch self {
        case .stay(let stay): return stay.endAt
        case .move(let move): return move.endAt
        }
    }

    /// start から end までの部分だけを取り出す。重ならなければ nil。
    /// 移動を途中で切ったときは、切った所の場所に boundaryPlace を使う
    func clipped(from start: Date, to end: Date, boundaryPlace: Coordinate?) -> Activity? {
        let clippedStart = max(startAt, start)
        let clippedEnd = min(endAt, end)
        guard clippedStart < clippedEnd else { return nil }
        switch self {
        case .stay(let stay):
            return .stay(Stay(
                label: stay.label,
                startAt: clippedStart,
                endAt: clippedEnd,
                latitude: stay.latitude,
                longitude: stay.longitude
            ))
        case .move(let move):
            return .move(Move(
                startAt: clippedStart,
                endAt: clippedEnd,
                from: startAt < start ? boundaryPlace ?? move.to : move.from,
                to: endAt > end ? boundaryPlace ?? move.to : move.to,
                transportMode: move.transportMode
            ))
        }
    }
}
