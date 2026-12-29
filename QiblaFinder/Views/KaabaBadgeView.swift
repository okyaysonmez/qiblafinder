import SwiftUI

/// Crisp vector Kaaba icon inspired by the attached Qibla apps.
struct KaabaBadgeView: View {
    var size: CGFloat = 34
    var showCircularFrame: Bool = true

    var body: some View {
        ZStack {
            if showCircularFrame {
                Circle()
                    .fill(Color.white)
                    .frame(width: size, height: size)
                    .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
            }

            let inner = size * (showCircularFrame ? 0.68 : 1.0)
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: inner * 0.14)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.18, green: 0.18, blue: 0.2), Color.black],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: inner, height: inner)

                // Golden Kiswah band
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.95, green: 0.80, blue: 0.30),
                                Color(red: 0.80, green: 0.60, blue: 0.15)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: inner, height: inner * 0.16)
                    .offset(y: inner * 0.24)

                // Golden door detail
                RoundedRectangle(cornerRadius: inner * 0.04)
                    .fill(Color(red: 0.88, green: 0.70, blue: 0.22))
                    .frame(width: inner * 0.20, height: inner * 0.26)
                    .offset(y: inner * 0.56)
            }
            .overlay(
                RoundedRectangle(cornerRadius: inner * 0.14)
                    .stroke(Color(red: 0.85, green: 0.72, blue: 0.35).opacity(0.6), lineWidth: 0.8)
            )
        }
    }
}

/// Compact floating pill showing "Turn left X°", "Turn right X°", or "Qibla direction found!".
struct TurnGuidancePill: View {
    let guidance: TurnGuidance
    let settings: AppSettings

    var body: some View {
        HStack(spacing: 8) {
            switch guidance {
            case .aligned:
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 16, weight: .semibold))
                Text(settings.qiblaFoundText)
                    .font(.system(size: 15, weight: .semibold))
            case .turnLeft(let degrees):
                Image(systemName: "rotate.left")
                    .font(.system(size: 15, weight: .semibold))
                Text(settings.turnLeftText(degrees: degrees))
                    .font(.system(size: 15, weight: .semibold))
                    .monospacedDigit()
            case .turnRight(let degrees):
                Text(settings.turnRightText(degrees: degrees))
                    .font(.system(size: 15, weight: .semibold))
                    .monospacedDigit()
                Image(systemName: "rotate.right")
                    .font(.system(size: 15, weight: .semibold))
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .background(
            Capsule()
                .fill(guidance.isAligned ? Color(red: 0.18, green: 0.65, blue: 0.40) : Color.black.opacity(0.68))
                .overlay(
                    Capsule()
                        .stroke(
                            guidance.isAligned ? Color.white.opacity(0.45) : Color.white.opacity(0.18),
                            lineWidth: 1
                        )
                )
        )
        .shadow(color: .black.opacity(0.35), radius: 8, y: 3)
        .animation(.easeInOut(duration: 0.2), value: guidance)
    }
}
