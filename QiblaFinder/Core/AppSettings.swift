import SwiftUI

final class AppSettings: ObservableObject {
    @AppStorage("soundEnabled") var soundEnabled: Bool = true
    @AppStorage("hapticsEnabled") var hapticsEnabled: Bool = true
    @AppStorage("alignmentTolerance") var alignmentTolerance: Double = 2.0

    func turnLeftText(degrees: Int) -> String {
        "Turn left \(degrees)°"
    }

    func turnRightText(degrees: Int) -> String {
        "Turn right \(degrees)°"
    }

    var qiblaFoundText: String {
        "Qibla direction found!"
    }

    var compassTitle: String {
        "Qibla Compass"
    }

    /// Replace with your exact App Store URL (e.g. https://apps.apple.com/app/id1234567890) once live.
    static let appStoreURL = URL(string: "https://apps.apple.com/search?term=QiblaFinder")!

    var promotionalShareText: String {
        """
        Find the exact Qibla direction anywhere in the world — 100% free and ad-free!
        Download QiblaFinder for iPhone: \(Self.appStoreURL.absoluteString)
        """
    }
}
