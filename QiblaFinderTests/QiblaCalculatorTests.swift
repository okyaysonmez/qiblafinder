import XCTest
import CoreLocation
@testable import QiblaFinder

final class QiblaCalculatorTests: XCTestCase {
    func testQiblaBearingFromIstanbul() {
        let istanbul = CLLocationCoordinate2D(latitude: 41.0082, longitude: 28.9784)
        let bearing = QiblaCalculator.qiblaBearing(from: istanbul)
        XCTAssertEqual(bearing, 151.6, accuracy: 0.5)
    }

    func testQiblaBearingFromWarwickEngland() {
        // Matches the location shown in the user's reference screenshot ("Warwick, England", ~118°)
        let warwick = CLLocationCoordinate2D(latitude: 52.2819, longitude: -1.5849)
        let bearing = QiblaCalculator.qiblaBearing(from: warwick)
        XCTAssertEqual(bearing, 118.0, accuracy: 1.0)
    }

    func testQiblaBearingFromNewYork() {
        let nyc = CLLocationCoordinate2D(latitude: 40.7128, longitude: -74.0060)
        let bearing = QiblaCalculator.qiblaBearing(from: nyc)
        XCTAssertEqual(bearing, 58.5, accuracy: 0.5)
    }

    func testQiblaBearingFromTokyo() {
        let tokyo = CLLocationCoordinate2D(latitude: 35.6762, longitude: 139.6503)
        let bearing = QiblaCalculator.qiblaBearing(from: tokyo)
        XCTAssertEqual(bearing, 293.0, accuracy: 0.5)
    }

    func testSignedAngleDifferenceWrapAround() {
        // Heading 350°, target 10° -> turn right +20°
        XCTAssertEqual(QiblaCalculator.signedAngleDifference(from: 350, to: 10), 20, accuracy: 0.001)
        // Heading 10°, target 350° -> turn left -20°
        XCTAssertEqual(QiblaCalculator.signedAngleDifference(from: 10, to: 350), -20, accuracy: 0.001)
        // Exact match -> 0°
        XCTAssertEqual(QiblaCalculator.signedAngleDifference(from: 118, to: 118), 0, accuracy: 0.001)
    }

    func testTurnGuidanceThreshold() {
        XCTAssertEqual(QiblaCalculator.turnGuidance(signedDifference: 1.5, toleranceDegrees: 2.0), .aligned)
        XCTAssertEqual(QiblaCalculator.turnGuidance(signedDifference: -1.9, toleranceDegrees: 2.0), .aligned)
        XCTAssertEqual(QiblaCalculator.turnGuidance(signedDifference: -20.0, toleranceDegrees: 2.0), .turnLeft(degrees: 20))
        XCTAssertEqual(QiblaCalculator.turnGuidance(signedDifference: 15.0, toleranceDegrees: 2.0), .turnRight(degrees: 15))
    }

    func testDistanceToKaabaFromIstanbul() {
        let istanbul = CLLocationCoordinate2D(latitude: 41.0082, longitude: 28.9784)
        let km = QiblaCalculator.distanceToKaabaKm(from: istanbul)
        XCTAssertEqual(km, 2395, accuracy: 30)
    }
}
