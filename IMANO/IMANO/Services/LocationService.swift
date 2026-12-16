//
//  LocationService.swift
//  IMANO
//
//  Created by 川岸遥奈 on 2026/10/30.
//

import CoreLocation

final class LocationService: NSObject {
    
    // MARK: - Properties
    var onLocationUpdate: ((CLLocation) -> Void)?
    var onAuthorizationChange: ((CLAuthorizationStatus) -> Void)?
    var onLocationError: ((Error) -> Void)?
    /// startMonitoringExit で見張っている場所のまわりを出たら知らせる
    var onRegionExit: (() -> Void)?
    private let locationManager = CLLocationManager()
    private let exitRegionIdentifier = "stay-exit"
    
    // MARK: - Initializer
    init(
        desiredAccuracy: CLLocationAccuracy = kCLLocationAccuracyHundredMeters,
        distanceFilter: CLLocationDistance = 100
    ) {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = desiredAccuracy
        locationManager.distanceFilter = distanceFilter
    }
}

extension LocationService {
    func requestPermission() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    func requestAlwaysPermission() {
        locationManager.requestAlwaysAuthorization()
    }
    
    func requestLocation() {
        locationManager.requestLocation()
    }
    
    func startUpdatingLocation() {
        locationManager.startUpdatingLocation()
    }
    
    func stopUpdatingLocation() {
        locationManager.stopUpdatingLocation()
    }
    
    /// アプリを閉じている間も位置の更新を受け取る。Info.plist の UIBackgroundModes に location が要る
    func enableBackgroundUpdates() {
        locationManager.allowsBackgroundLocationUpdates = true
        locationManager.pausesLocationUpdatesAutomatically = false
    }
    
    /// 大きく動いたとき（約500m）に知らせる。iOS に止められたアプリも起こしてもらえる
    func startMonitoringSignificantChanges() {
        guard CLLocationManager.significantLocationChangeMonitoringAvailable() else { return }
        locationManager.startMonitoringSignificantLocationChanges()
    }
    
    func startMonitoringExit(
        from center: CLLocationCoordinate2D,
        radius: CLLocationDistance
    ) {
        let region = CLCircularRegion(
            center: center,
            radius: radius,
            identifier: exitRegionIdentifier
        )
        region.notifyOnEntry = false
        region.notifyOnExit = true
        locationManager.startMonitoring(for: region)
    }
    
    func stopMonitoringExit() {
        for region in locationManager.monitoredRegions
        where region.identifier == exitRegionIdentifier {
            locationManager.stopMonitoring(for: region)
        }
    }
}
// MARK: - CLLocationManagerDelegate
extension LocationService: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(
        _ manager: CLLocationManager
    ) {
        onAuthorizationChange?(manager.authorizationStatus)
    }
    
    func locationManager(
        _ manager: CLLocationManager,
        didUpdateLocations locations: [CLLocation]
    ) {
        guard let location = locations.last else { return }
        onLocationUpdate?(location)
    }
    
    func locationManager(
        _ manager: CLLocationManager,
        didFailWithError error: Error
    ) {
        onLocationError?(error)
    }
    
    func locationManager(
        _ manager: CLLocationManager,
        didExitRegion region: CLRegion
    ) {
        guard region.identifier == exitRegionIdentifier else { return }
        onRegionExit?()
    }
}
