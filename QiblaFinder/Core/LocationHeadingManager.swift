import Foundation
import CoreLocation
import Combine

/// Manages Apple CoreLocation GPS coordinates, reverse-geocoded place names,
/// and magnetometer compass heading updates.
@MainActor
final class LocationHeadingManager: NSObject, ObservableObject {
    @Published private(set) var authorizationStatus: CLAuthorizationStatus
    @Published private(set) var currentLocation: CLLocation?
    @Published private(set) var locationName: String = "Locating..."
    @Published private(set) var currentHeading: Double = 0.0
    @Published private(set) var headingAccuracy: Double = -1.0
    @Published private(set) var isHeadingAvailable: Bool = CLLocationManager.headingAvailable()
    @Published private(set) var needsCalibration: Bool = false

    /// Optional manual heading override for Simulator or demo testing.
    @Published var isDemoMode: Bool = false {
        didSet {
            if isDemoMode {
                currentHeading = demoHeading
            }
        }
    }
    @Published var demoHeading: Double = 0.0 {
        didSet {
            if isDemoMode {
                currentHeading = QiblaCalculator.normalizedDegrees(demoHeading)
            }
        }
    }

    private let locationManager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var lastGeocodedLocation: CLLocation?
    private var hasReceivedInitialHeading = false

    var activeCoordinate: CLLocationCoordinate2D {
        currentLocation?.coordinate ?? CLLocationCoordinate2D(latitude: 41.0082, longitude: 28.9784) // Default fallback: Istanbul until GPS locks
    }

    var qiblaBearing: Double {
        QiblaCalculator.qiblaBearing(from: activeCoordinate)
    }

    var distanceToKaabaKm: Double {
        QiblaCalculator.distanceToKaabaKm(from: activeCoordinate)
    }

    var signedAngleToQibla: Double {
        QiblaCalculator.signedAngleDifference(from: currentHeading, to: qiblaBearing)
    }

    func turnGuidance(toleranceDegrees: Double) -> TurnGuidance {
        QiblaCalculator.turnGuidance(signedDifference: signedAngleToQibla, toleranceDegrees: toleranceDegrees)
    }

    override init() {
        self.authorizationStatus = locationManager.authorizationStatus
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 25
        locationManager.headingFilter = 0.5
        locationManager.headingOrientation = .portrait
    }

    func start() {
        let status = locationManager.authorizationStatus
        authorizationStatus = status

        if status == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        } else if status == .authorizedWhenInUse || status == .authorizedAlways {
            locationManager.startUpdatingLocation()
        }

        if CLLocationManager.headingAvailable() {
            locationManager.startUpdatingHeading()
        } else {
            isHeadingAvailable = false
        }
    }

    func stop() {
        locationManager.stopUpdatingLocation()
        locationManager.stopUpdatingHeading()
    }

    func dismissCalibrationWarning() {
        needsCalibration = false
        locationManager.dismissHeadingCalibrationDisplay()
    }

    private func reverseGeocodeIfNeeded(_ location: CLLocation) {
        if let last = lastGeocodedLocation, location.distance(from: last) < 1000 {
            return
        }
        lastGeocodedLocation = location

        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, _ in
            guard let self, let placemark = placemarks?.first else { return }
            let city = placemark.locality ?? placemark.administrativeArea
            let country = placemark.country
            let formatted = [city, country].compactMap { $0 }.joined(separator: ", ")
            if !formatted.isEmpty {
                Task { @MainActor in
                    self.locationName = formatted
                }
            }
        }
    }
}

extension LocationHeadingManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorizationStatus = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                manager.startUpdatingLocation()
                if CLLocationManager.headingAvailable() {
                    manager.startUpdatingHeading()
                }
            } else if status == .denied || status == .restricted {
                self.locationName = "Location Permission Needed"
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        Task { @MainActor in
            self.currentLocation = latest
            self.reverseGeocodeIfNeeded(latest)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let rawHeading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        let accuracy = newHeading.headingAccuracy

        Task { @MainActor in
            guard !self.isDemoMode else { return }
            self.headingAccuracy = accuracy
            self.needsCalibration = accuracy < 0 || accuracy > 25

            if !self.hasReceivedInitialHeading {
                self.currentHeading = QiblaCalculator.normalizedDegrees(rawHeading)
                self.hasReceivedInitialHeading = true
            } else {
                self.currentHeading = QiblaCalculator.smoothedAngle(
                    current: self.currentHeading,
                    target: rawHeading,
                    factor: 0.25
                )
            }
        }
    }

    nonisolated func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool {
        Task { @MainActor in
            self.needsCalibration = true
        }
        return true
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Keep last known location; UI handles permission/accuracy states gracefully.
    }
}
