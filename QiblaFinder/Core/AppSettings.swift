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

    /// Direct App Store link for Qibla Finder — Ad Free
    static let appStoreURL = URL(string: "https://apps.apple.com/app/id6853841516")!

    var promotionalShareText: String {
        """
        Find the exact Qibla direction anywhere in the world — 100% free and ad-free!
        Download Qibla Finder - Ad Free for iPhone: \(Self.appStoreURL.absoluteString)
        """
    }
}
