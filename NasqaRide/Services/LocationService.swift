import CoreLocation
import SwiftUI

@Observable
class LocationService: NSObject, CLLocationManagerDelegate {
    // MARK: - Published State

    var currentLocation: CLLocation?
    var currentHeading: CLHeading?
    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    var locationError: Error?

    // MARK: - Computed Properties

    var isAuthorized: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }

    var hasAlwaysPermission: Bool {
        authorizationStatus == .authorizedAlways
    }

    var isDenied: Bool {
        authorizationStatus == .denied
    }

    // MARK: - Private

    private let manager = CLLocationManager()

    // MARK: - Initialization

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.activityType = .automotiveNavigation
        manager.distanceFilter = 10 // meters -- battery efficient per research
    }

    // MARK: - Permission Requests

    func requestWhenInUsePermission() {
        manager.requestWhenInUseAuthorization()
    }

    func requestAlwaysPermission() {
        manager.requestAlwaysAuthorization()
    }

    // MARK: - Location Tracking

    func startTracking() {
        guard isAuthorized else { return }
        manager.startUpdatingLocation()
        manager.startUpdatingHeading()
    }

    func stopTracking() {
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
    }

    // MARK: - Navigation Mode

    /// Switches to high-accuracy navigation mode with background updates.
    /// Used during active turn-by-turn navigation for precise off-route detection.
    func startNavigationMode() {
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = 5
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.pausesLocationUpdatesAutomatically = false
        manager.activityType = .automotiveNavigation
    }

    /// Reverts to battery-efficient mode when navigation ends.
    func stopNavigationMode() {
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 10
        manager.allowsBackgroundLocationUpdates = false
        manager.showsBackgroundLocationIndicator = false
        manager.pausesLocationUpdatesAutomatically = true
    }

    // MARK: - Recording Mode

    /// Switches to recording mode for breadcrumb collection.
    /// Unlike enableBackgroundUpdates(), this sets pausesLocationUpdatesAutomatically = false
    /// to prevent gaps in breadcrumb trails during long rides.
    /// Note: If navigation is active AND recording starts, navigation mode takes priority
    /// (higher accuracy). When navigation stops, if recording is still active, the UI layer
    /// should call startRecordingMode() to switch back.
    func startRecordingMode() {
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 10
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.pausesLocationUpdatesAutomatically = false // CRITICAL for recording
        manager.activityType = .automotiveNavigation
    }

    /// Reverts to battery-efficient mode when recording ends.
    func stopRecordingMode() {
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 10
        manager.allowsBackgroundLocationUpdates = false
        manager.showsBackgroundLocationIndicator = false
        manager.pausesLocationUpdatesAutomatically = true
    }

    // MARK: - Background Updates (Phase 3 -- prepared but NOT called in Phase 1)

    func enableBackgroundUpdates() {
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.pausesLocationUpdatesAutomatically = true
    }

    func disableBackgroundUpdates() {
        manager.allowsBackgroundLocationUpdates = false
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if isAuthorized {
            startTracking()
        }
    }

    func locationManager(_ manager: CLLocationManager,
                         didUpdateLocations locations: [CLLocation]) {
        currentLocation = locations.last
    }

    func locationManager(_ manager: CLLocationManager,
                         didUpdateHeading newHeading: CLHeading) {
        currentHeading = newHeading
    }

    func locationManager(_ manager: CLLocationManager,
                         didFailWithError error: Error) {
        locationError = error
    }
}
