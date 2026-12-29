import SwiftUI

enum AppTab: String, CaseIterable {
    case compass = "Compass"
    case map = "Map"
    case settings = "Settings"

    var icon: String {
        switch self {
        case .compass: return "safari"
        case .map: return "map.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct ContentView: View {
    @StateObject private var locationManager = LocationHeadingManager()
    @StateObject private var feedbackManager = QiblaFeedbackManager()
    @StateObject private var settings = AppSettings()

    @State private var selectedTab: AppTab = .compass

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .compass:
                    CompassView(locationManager: locationManager, settings: settings)
                case .map:
                    QiblaMapView(locationManager: locationManager, settings: settings)
                case .settings:
                    SettingsView(
                        locationManager: locationManager,
                        feedbackManager: feedbackManager,
                        settings: settings
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Floating dark pill tab bar inspired by Screenshots 3 & 4
            HStack(spacing: 8) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    let isSelected = selectedTab == tab
                    Button {
                        selectedTab = tab
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 18, weight: .semibold))
                            Text(tab.rawValue)
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundStyle(isSelected ? .white : .white.opacity(0.6))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(isSelected ? Color(red: 0.22, green: 0.68, blue: 0.42) : Color.clear)
                        )
                    }
                }
            }
            .padding(6)
            .background(
                Capsule()
                    .fill(Color(red: 0.12, green: 0.12, blue: 0.13).opacity(0.94))
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 28)
            .padding(.bottom, 12)
            .shadow(color: .black.opacity(0.45), radius: 14, y: 6)
        }
        .onAppear {
            locationManager.start()
        }
        .onChange(of: locationManager.currentHeading) { _, _ in
            evaluateAlignment()
        }
        .onChange(of: locationManager.currentLocation) { _, _ in
            evaluateAlignment()
        }
    }

    private func evaluateAlignment() {
        let guidance = locationManager.turnGuidance(toleranceDegrees: settings.alignmentTolerance)
        feedbackManager.handleAlignmentState(
            isAligned: guidance.isAligned,
            soundEnabled: settings.soundEnabled,
            hapticsEnabled: settings.hapticsEnabled
        )
    }
}
