import Foundation
import CoreLocation

/// Represents the user's rotational guidance toward the Qibla.
enum TurnGuidance: Equatable {
    case aligned
    case turnLeft(degrees: Int)
    case turnRight(degrees: Int)

    var isAligned: Bool {
        if case .aligned = self { return true }
        return false
    }
}

/// Pure mathematical utilities for calculating the Qibla bearing and distance to the Kaaba.
enum QiblaCalculator {
    /// Fixed coordinates of the Holy Kaaba in Mecca, Saudi Arabia.
    static let kaabaCoordinate = CLLocationCoordinate2D(
        latitude: 21.422487,
        longitude: 39.826206
    )

    static let kaabaLocation = CLLocation(
        latitude: kaabaCoordinate.latitude,
        longitude: kaabaCoordinate.longitude
    )

    /// Calculates the initial great-circle bearing (forward azimuth) from a given coordinate to the Kaaba,
    /// in degrees clockwise from True North [0, 360).
    static func qiblaBearing(from coordinate: CLLocationCoordinate2D) -> Double {
        let lat1 = coordinate.latitude.degreesToRadians
        let lon1 = coordinate.longitude.degreesToRadians
        let lat2 = kaabaCoordinate.latitude.degreesToRadians
        let lon2 = kaabaCoordinate.longitude.degreesToRadians

        let dLon = lon2 - lon1
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)

        let radiansBearing = atan2(y, x)
        let degrees = radiansBearing.radiansToDegrees
        return normalizedDegrees(degrees)
    }

    /// Calculates the great-circle distance from the given coordinate to the Kaaba in kilometers.
    static func distanceToKaabaKm(from coordinate: CLLocationCoordinate2D) -> Double {
        let userLocation = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return userLocation.distance(from: kaabaLocation) / 1000.0
    }

    /// Returns the shortest signed angular difference from `currentHeading` to `targetBearing`
    /// in the range (-180, 180].
    /// Positive means the user should turn right (clockwise); negative means turn left (counter-clockwise).
    static func signedAngleDifference(from currentHeading: Double, to targetBearing: Double) -> Double {
        var diff = normalizedDegrees(targetBearing) - normalizedDegrees(currentHeading)
        if diff > 180 {
            diff -= 360
        } else if diff <= -180 {
            diff += 360
        }
        return diff
    }

    /// Converts a signed angle difference into user-facing turn guidance given an alignment tolerance in degrees.
    static func turnGuidance(signedDifference: Double, toleranceDegrees: Double = 2.0) -> TurnGuidance {
        let absDiff = abs(signedDifference)
        if absDiff <= toleranceDegrees {
            return .aligned
        }
        let rounded = max(1, Int(absDiff.rounded()))
        if signedDifference > 0 {
            return .turnRight(degrees: rounded)
        } else {
            return .turnLeft(degrees: rounded)
        }
    }

    /// Normalizes any angle in degrees to [0, 360).
    static func normalizedDegrees(_ degrees: Double) -> Double {
        let mod = degrees.truncatingRemainder(dividingBy: 360.0)
        return mod < 0 ? mod + 360.0 : mod
    }

    /// Smooths an angular transition using a low-pass filter that respects 0/360 wrap-around.
    static func smoothedAngle(current: Double, target: Double, factor: Double = 0.25) -> Double {
        let diff = signedAngleDifference(from: current, to: target)
        return normalizedDegrees(current + diff * factor)
    }

    /// Computes a destination coordinate along a great-circle bearing for a given distance in meters.
    /// Useful for drawing a directional Qibla ray on MapKit.
    static func destinationCoordinate(
        from start: CLLocationCoordinate2D,
        bearingDegrees: Double,
        distanceMeters: Double
    ) -> CLLocationCoordinate2D {
        let earthRadiusMeters = 6_371_000.0
        let angularDistance = distanceMeters / earthRadiusMeters
        let bearing = bearingDegrees.degreesToRadians

        let lat1 = start.latitude.degreesToRadians
        let lon1 = start.longitude.degreesToRadians

        let lat2 = asin(
            sin(lat1) * cos(angularDistance) +
            cos(lat1) * sin(angularDistance) * cos(bearing)
        )
        let lon2 = lon1 + atan2(
            sin(bearing) * sin(angularDistance) * cos(lat1),
            cos(angularDistance) - sin(lat1) * sin(lat2)
        )

        return CLLocationCoordinate2D(
            latitude: lat2.radiansToDegrees,
            longitude: lon2.radiansToDegrees
        )
    }
}

private extension Double {
    var degreesToRadians: Double { self * .pi / 180.0 }
    var radiansToDegrees: Double { self * 180.0 / .pi }
}
