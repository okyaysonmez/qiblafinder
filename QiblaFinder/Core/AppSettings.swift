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
}
