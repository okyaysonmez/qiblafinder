import SwiftUI

struct SettingsView: View {
    @ObservedObject var locationManager: LocationHeadingManager
    @ObservedObject var feedbackManager: QiblaFeedbackManager
    @ObservedObject var settings: AppSettings

    var body: some View {
        NavigationStack {
            Form {
                Section("Alignment Feedback (0° Qibla)") {
                    Toggle("Play \"Allahu Ekber\" Sound", isOn: $settings.soundEnabled)
                    Toggle("Vibrate on Alignment", isOn: $settings.hapticsEnabled)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Alignment Tolerance")
                            Spacer()
                            Text("±\(Int(settings.alignmentTolerance))°")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        Slider(value: $settings.alignmentTolerance, in: 1...4, step: 1)
                    }

                    HStack {
                        Button("Test Sound") {
                            feedbackManager.playAllahuAkbar()
                        }
                        Spacer()
                        Button("Test Vibration") {
                            feedbackManager.triggerAlignmentHaptic()
                        }
                    }
                }

                Section("Testing / Simulator") {
                    Toggle("Manual Heading Mode", isOn: $locationManager.isDemoMode)
                    if locationManager.isDemoMode {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Simulated Heading")
                                Spacer()
                                Text("\(Int(locationManager.demoHeading.rounded()))°")
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }
                            Slider(value: $locationManager.demoHeading, in: 0...359, step: 1)
                        }
                    }
                }

                Section("About QiblaFinder") {
                    LabeledContent("Price", value: "100% Free")
                    LabeledContent("Ads", value: "None")
                    LabeledContent("Location Services", value: "Apple CoreLocation & MapKit")
                    Text("Built for Muslims worldwide to find the exact Qibla direction anywhere on Earth without ads, tracking, or subscriptions.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .safeAreaInset(edge: .bottom) {
                Color.clear.frame(height: 76)
            }
        }
    }
}
